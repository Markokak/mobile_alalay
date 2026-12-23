import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/l10n.dart';
import '../data/profile_repository.dart';
import '../domain/cardholder_profile.dart';
import 'widgets/card_facts.dart';
import 'widgets/card_status_box.dart';

/// My Card (FR-29): the status of the card, its expiry and the masked ID
/// number, nothing else. Stores scan the printed card, not the app.
class MyCardScreen extends ConsumerWidget {
  const MyCardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(profileProvider);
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
      body = RefreshIndicator(
        onRefresh: () => ref.read(profileProvider.notifier).refresh(),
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
            // Says what to do when the card cannot be used.
            if (p.state() != CardState.valid) ...[
              CardStatusBox(profile: p),
              const SizedBox(height: AppDimens.sectionGap),
            ],
            _CardInfo(profile: p),
          ],
        ),
      );
    }

    return AppScaffold(title: l10n.navMyCard, scrollable: false, body: body);
  }
}

/// White card with the blue strip of the card design.
class _CardInfo extends StatelessWidget {
  const _CardInfo({required this.profile});

  final CardholderProfile profile;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        border: Border.fromBorderSide(palette.borderSide),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 10,
            decoration: BoxDecoration(gradient: palette.headerGradient),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CardStatusFact(profile),
                const CardDivider(space: 32),
                CardExpiryFact(profile),
                const CardDivider(space: 32),
                CardNumberFact(profile),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
