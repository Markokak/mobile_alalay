import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/brightness_boost.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../data/profile_repository.dart';
import 'widgets/bnpc_week_card.dart';
import 'widgets/card_qr_code.dart';
import 'widgets/digital_id_card.dart';
import 'widgets/discount_rules_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) => Future.wait([
    ref.read(profileProvider.notifier).refresh(),
    ref.read(bnpcUsageProvider.notifier).refresh(),
    ref.read(cardQrProvider.notifier).refresh(),
  ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final bnpc = ref.watch(bnpcUsageProvider);
    final qr = ref.watch(cardQrProvider);

    final Widget body;
    final cached = profile.value;
    if (cached == null) {
      body = profile.hasError
          ? ErrorView(
              error: profile.error!,
              onRetry: () => ref.invalidate(profileProvider),
            )
          : const LoadingView(label: 'Loading your card');
    } else {
      final p = cached.value;
      final week = bnpc.value?.value ?? p.bnpcWeek;
      body = RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            12,
            AppDimens.pagePadding,
            24,
          ),
          children: [
            if (cached.error != null) ...[
              StaleBanner(error: cached.error!, savedAt: cached.savedAt),
              const SizedBox(height: 12),
            ],
            DigitalIdCard(
              profile: p,
              qr: _QrArea(
                state: qr,
                onRetry: () => ref.invalidate(cardQrProvider),
              ),
              onShowFullScreen: qr.value == null
                  ? null
                  : () => context.push('/qr'),
            ),
            const SizedBox(height: 16),
            if (week != null)
              BnpcWeekCard(week: week, cardType: p.cardType)
            else if (bnpc.hasError)
              InfoCard(
                heading: 'BNPC discount this week',
                child: Text(
                  bnpc.error is ApiException
                      ? (bnpc.error! as ApiException).userMessage
                      : 'Could not load this week\'s balance.',
                  style: AppTextStyles.muted,
                ),
              )
            else
              const LoadingView(label: 'Loading this week\'s balance'),
            const SizedBox(height: 16),
            DiscountRulesCard(
              cardType: p.cardType,
              capCentavos: week?.capCentavos,
            ),
          ],
        ),
      );
    }

    return AppScaffold(
      title: 'My card',
      scrollable: false,
      body: BrightnessBoost(
        enabled: AppConfig.boostBrightnessOnHome && qr.value != null,
        child: body,
      ),
    );
  }
}

class _QrArea extends StatelessWidget {
  const _QrArea({required this.state, required this.onRetry});

  final AsyncValue<String?> state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final payload = state.value;
    if (payload != null) {
      return LayoutBuilder(
        builder: (context, constraints) => CardQrCode(
          payload: payload,
          size: math.min(constraints.maxWidth, 260),
        ),
      );
    }
    if (state.hasError) {
      final error = state.error;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            const Icon(
              Icons.qr_code_2,
              size: 48,
              color: AppColors.inactiveIcon,
            ),
            const SizedBox(height: 8),
            Text(
              error is ApiException && error.isConnectivity
                  ? 'Connect to the internet once to load your QR code. '
                        'After that it also works offline.'
                  : 'Your QR code could not be loaded.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 180,
              child: OutlinedAppButton(
                label: 'Try again',
                icon: Icons.refresh,
                onPressed: onRetry,
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox(
      height: 200,
      child: LoadingView(label: 'Loading your QR code'),
    );
  }
}
