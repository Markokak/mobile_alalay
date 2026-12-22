import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/choice_segments.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/menu_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/pin_dialog.dart';
import '../../../l10n/l10n.dart';
import '../../auth/data/auth_repository.dart';
import '../../cashier/data/cashier_list_repository.dart';
import '../../verify/presentation/verification_flow.dart';
import '../data/settings_repository.dart';
import '../domain/app_settings.dart';
import 'logout_dialog.dart';

/// Settings (designs 18 and 19): the cashier account (cashier on duty and
/// the store username), Change cashier, the cashier list (store PIN first),
/// establishment details, display language and Log out. The design's
/// cashier ID, lane, shift, "Cashier since", address and TIN are left out:
/// the API has none of them.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    if (!await showLogoutDialog(context)) return;
    ref.read(verificationFlowProvider.notifier).reset(mode: VerifyMode.scan);
    await ref.read(authSessionProvider.notifier).logout();
    // The router opens sign-in once the session is cleared.
  }

  Future<void> _openCashierList(BuildContext context) async {
    if (await showPinDialog(context) && context.mounted) {
      await context.push('/settings/cashiers');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final session = ref.watch(authSessionProvider);
    final cashier = ref.watch(currentCashierProvider);
    final language = ref.watch(settingsProvider.select((s) => s.language));
    final est = session?.establishment;
    String orNotSet(String? v) => (v == null || v.isEmpty) ? l10n.notSet : v;
    final cashierName = cashier?.name ?? l10n.notSet;

    return AppScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OverlineLabel(l10n.settingsCashierAccount),
          const SizedBox(height: 10),
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    InitialsAvatar(name: cashierName),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cashierName,
                            style: AppTextStyles.title.copyWith(
                              color: palette.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.homeOnDuty,
                            style: AppTextStyles.body.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                KeyValueRow(
                  label: l10n.usernameLabel,
                  value: orNotSet(session?.username),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          MenuGroup(
            children: [
              MenuRow(
                icon: Icons.swap_horiz,
                title: l10n.changeCashier,
                subtitle: l10n.settingsChangeCashierBody,
                onTap: () => unawaited(context.push('/select-cashier')),
              ),
              MenuRow(
                icon: Icons.groups_outlined,
                title: l10n.cashierListTitle,
                subtitle: l10n.settingsCashierListBody,
                onTap: () => unawaited(_openCashierList(context)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          OverlineLabel(l10n.settingsEstablishment),
          const SizedBox(height: 10),
          InfoCard(
            child: Column(
              children: [
                KeyValueRow(
                  label: l10n.settingsName,
                  value: orNotSet(est?.name),
                ),
                KeyValueRow(
                  label: l10n.settingsBranch,
                  value: orNotSet(est?.branch),
                ),
                KeyValueRow(
                  label: l10n.settingsBranchCode,
                  value: orNotSet(est?.branchCode),
                ),
                KeyValueRow(
                  label: l10n.settingsType,
                  value: est == null
                      ? l10n.notSet
                      : l10n.businessType(est.businessType),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OverlineLabel(l10n.settingsLanguage),
          const SizedBox(height: 10),
          ChoiceSegments<AppLanguage>(
            options: [
              ChoiceOption(AppLanguage.english, l10n.languageEnglish),
              ChoiceOption(AppLanguage.filipino, l10n.languageFilipino),
            ],
            selected: language,
            onChanged: (l) =>
                unawaited(ref.read(settingsProvider.notifier).setLanguage(l)),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.settingsLanguageNote,
            style: AppTextStyles.caption.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: 24),
          OverlineLabel(l10n.settingsPrivacy),
          const SizedBox(height: 10),
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final text in [
                  l10n.settingsPrivacyMasked,
                  AppConfig.storeReceiptImage
                      ? l10n.settingsPrivacyPhotoKept
                      : l10n.settingsPrivacyPhotoDeleted,
                  l10n.settingsPrivacyOnDevice,
                ]) ...[
                  Text(
                    text,
                    style: AppTextStyles.body.copyWith(color: palette.text),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedAppButton(
            label: l10n.logoutButton,
            icon: Icons.logout,
            color: palette.error,
            onPressed: () => unawaited(_logout(context, ref)),
          ),
        ],
      ),
    );
  }
}
