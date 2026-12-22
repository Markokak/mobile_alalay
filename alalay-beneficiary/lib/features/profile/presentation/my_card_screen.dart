import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/brightness_boost.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../data/profile_repository.dart';
import '../domain/cardholder_profile.dart';
import 'widgets/card_qr_code.dart';
import 'widgets/digital_id_card.dart';
import 'widgets/discount_rules_card.dart';

/// My Card (FR-29): the digital card with the masked card number, expiry,
/// status, issuing office and the QR code for the cashier.
class MyCardScreen extends ConsumerWidget {
  const MyCardScreen({super.key});

  Future<void> _refresh(WidgetRef ref) => Future.wait([
    ref.read(profileProvider.notifier).refresh(),
    ref.read(cardQrProvider.notifier).refresh(),
  ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(profileProvider);
    final qr = ref.watch(cardQrProvider);
    final cached = profile.value;

    final Widget body;
    if (cached == null) {
      body = profile.hasError
          ? ErrorView(
              error: profile.error!,
              onRetry: () => ref.invalidate(profileProvider),
            )
          : LoadingView(label: l10n.homeLoadingCard);
    } else {
      final p = cached.value;
      final office = l10n.office(p.cardType);
      final week = ref.watch(bnpcUsageProvider).value?.value ?? p.bnpcWeek;
      body = RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            16,
            AppDimens.pagePadding,
            24,
          ),
          children: [
            if (cached.error != null) ...[
              StaleBanner(error: cached.error!, savedAt: cached.savedAt),
              const SizedBox(height: AppDimens.sectionGap),
            ],
            switch (p.state()) {
              CardState.expired => Padding(
                padding: const EdgeInsets.only(bottom: AppDimens.sectionGap),
                child: StatusBanner(
                  tone: BannerTone.error,
                  icon: Icons.event_busy,
                  title: l10n.cardExpiredTitle,
                  message: l10n.cardExpiredNotice(office),
                ),
              ),
              CardState.inactive => Padding(
                padding: const EdgeInsets.only(bottom: AppDimens.sectionGap),
                child: StatusBanner(
                  tone: BannerTone.warning,
                  icon: Icons.block,
                  title: l10n.cardInactiveTitle,
                  message: l10n.cardInactiveNotice(office),
                ),
              ),
              CardState.valid => const SizedBox.shrink(),
            },
            DigitalIdCard(
              profile: p,
              qr: _QrArea(
                state: qr,
                onRetry: () => ref.invalidate(cardQrProvider),
                onShowFullScreen: () => context.push('/qr'),
              ),
            ),
            const SizedBox(height: AppDimens.sectionGap),
            DiscountRulesCard(
              cardType: p.cardType,
              capCentavos: week?.capCentavos,
            ),
          ],
        ),
      );
    }

    return AppScaffold(
      scrollable: false,
      body: BrightnessBoost(
        enabled: AppConfig.boostBrightnessOnCardTab && qr.value != null,
        child: body,
      ),
    );
  }
}

/// The QR code with its caption and the full-screen button, or its loading
/// or error message.
class _QrArea extends StatelessWidget {
  const _QrArea({
    required this.state,
    required this.onRetry,
    required this.onShowFullScreen,
  });

  final AsyncValue<String?> state;
  final VoidCallback onRetry;
  final VoidCallback onShowFullScreen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final payload = state.value;

    if (payload != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => QrFrame(
              child: CardQrCode(
                payload: payload,
                size: math.min(constraints.maxWidth - 26, 240),
                semanticLabel: l10n.cardQrSemantics,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.cardShowToCashier,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: palette.text),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: l10n.cardShowFullScreen,
            icon: Icons.fullscreen,
            onPressed: onShowFullScreen,
          ),
        ],
      );
    }
    if (state.hasError) {
      final error = state.error;
      return Column(
        children: [
          Icon(Icons.qr_code_2, size: 48, color: palette.textSecondary),
          const SizedBox(height: 8),
          Text(
            error is ApiException && error.isConnectivity
                ? l10n.cardQrOffline
                : l10n.cardQrError,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: palette.text),
          ),
          const SizedBox(height: 12),
          OutlinedAppButton(
            label: l10n.tryAgain,
            icon: Icons.refresh,
            onPressed: onRetry,
          ),
        ],
      );
    }
    return LoadingView(label: l10n.cardQrLoading);
  }
}
