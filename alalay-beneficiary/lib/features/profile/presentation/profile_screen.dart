import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/menu_row.dart';
import '../../../core/widgets/one_line_text.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../../auth/data/auth_repository.dart';
import '../data/profile_repository.dart';
import '../domain/cardholder_profile.dart';

/// Profile: name, card type, masked ID and barangay, as the registry keeps
/// them. The API has no way to edit them, and no street address is kept.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref.watch(authSessionProvider);
    final profile = ref.watch(profileProvider);
    final cached = profile.value;

    if (cached == null) {
      return AppScaffold(
        scrollable: false,
        body: profile.hasError
            ? ErrorView(
                error: profile.error!,
                onRetry: () => ref.invalidate(profileProvider),
              )
            : LoadingView(label: l10n.profileLoading),
      );
    }

    final p = cached.value;
    return AppScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cached.error != null) ...[
            StaleBanner(error: cached.error!, savedAt: cached.savedAt),
            const SizedBox(height: AppDimens.sectionGap),
          ],
          if (session?.provisional ?? false) ...[
            StatusBanner(
              tone: BannerTone.warning,
              title: l10n.profileDevSignInTitle,
              message: l10n.profileDevSignInBody,
            ),
            const SizedBox(height: AppDimens.sectionGap),
          ],
          _ProfileHeader(profile: p),
          const SizedBox(height: 20),
          _PersonalInfo(profile: p),
          const SizedBox(height: AppDimens.sectionGap),
          MenuGroup(
            children: [
              MenuRow(
                icon: Icons.settings_outlined,
                title: l10n.profileSettings,
                subtitle: l10n.profileSettingsSubtitle,
                onTap: () => context.push('/profile/settings'),
              ),
              MenuRow(
                icon: Icons.privacy_tip_outlined,
                title: l10n.profilePrivacy,
                subtitle: l10n.profilePrivacySubtitle,
                onTap: () => context.push('/privacy'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final CardholderProfile profile;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        InitialsAvatar(initials: profile.initials, size: 76),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  profile.displayName,
                  style: AppTextStyles.headline.copyWith(
                    color: palette.primary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              CardTypeBadge(cardType: profile.cardType),
            ],
          ),
        ),
      ],
    );
  }
}

class _PersonalInfo extends StatelessWidget {
  const _PersonalInfo({required this.profile});

  final CardholderProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final state = profile.state();
    final expiry = profile.expiryDate;
    final office = l10n.office(profile.cardType);
    final rows = <Widget>[
      LabeledValue(
        label: l10n.profileBeneficiaryId,
        valueWidget: OneLineText(
          profile.idNumberMasked,
          style: AppTextStyles.subtitle.copyWith(
            color: palette.text,
            letterSpacing: 1,
          ),
        ),
        semanticValue: l10n.cardNumberSemantics(profile.idNumberMasked),
      ),
      LabeledValue(
        label: l10n.profileCardType,
        value: l10n.cardTypeLong(profile.cardType),
      ),
      LabeledValue(label: l10n.profileBarangay, value: profile.barangay),
      Semantics(
        label: '${l10n.profileCardStatus}: ${l10n.cardState(state)}',
        excludeSemantics: true,
        child: LabeledValue(
          label: l10n.profileCardStatus,
          valueWidget: Align(
            alignment: Alignment.centerLeft,
            child: CardStateBadge(state: state),
          ),
        ),
      ),
      LabeledValue(
        label: state == CardState.expired && expiry != null
            ? l10n.cardExpiredOnLabel
            : l10n.profileValidUntil,
        value: expiry == null
            ? l10n.cardNoExpiry
            : ManilaTime.calendarDate(expiry),
      ),
      if (profile.claimedAt != null)
        LabeledValue(
          label: l10n.profileActivated,
          value: ManilaTime.date(profile.claimedAt!),
        ),
    ];

    return InfoCard(
      heading: l10n.profilePersonalInfo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const CardDivider(space: 24),
            rows[i],
          ],
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: palette.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.profileKeptBy(office),
                  style: AppTextStyles.body.copyWith(color: palette.text),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
