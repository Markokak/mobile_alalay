import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/choice_segments.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/menu_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../l10n/l10n.dart';
import '../../auth/data/auth_repository.dart';
import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

/// Settings (FR-33): language, text size, high contrast, help, about and
/// log out. Choices are saved on the phone.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final palette = context.palette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.logout, size: 32),
        title: Text(l10n.logoutTitle),
        content: Text(l10n.logoutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: palette.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.logoutConfirm),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authSessionProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return AppScaffold(
      title: l10n.settingsTitle,
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MenuGroup(
            children: [
              MenuRow(
                icon: Icons.person_outline,
                title: l10n.settingsPersonalInfo,
                subtitle: l10n.settingsPersonalInfoSubtitle,
                onTap: () => context.go('/profile'),
              ),
              MenuRow(
                icon: Icons.badge_outlined,
                title: l10n.settingsMyCard,
                subtitle: l10n.settingsMyCardSubtitle,
                onTap: () => context.go('/card'),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.sectionGap),
          InfoCard(
            heading: l10n.settingsLanguage,
            child: ChoiceSegments<AppLanguage>(
              options: [
                ChoiceOption(AppLanguage.english, l10n.languageEnglish),
                ChoiceOption(AppLanguage.filipino, l10n.languageFilipino),
              ],
              selected: settings.language,
              onChanged: notifier.setLanguage,
            ),
          ),
          const SizedBox(height: AppDimens.sectionGap),
          InfoCard(
            heading: l10n.settingsTextSize,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChoiceSegments<TextSizeOption>(
                  options: [
                    ChoiceOption(
                      TextSizeOption.standard,
                      l10n.textSizeStandard,
                    ),
                    ChoiceOption(TextSizeOption.large, l10n.textSizeLarge),
                    ChoiceOption(TextSizeOption.largest, l10n.textSizeLargest),
                  ],
                  selected: settings.textSize,
                  onChanged: notifier.setTextSize,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.settingsTextSizePreview,
                  style: AppTextStyles.body.copyWith(color: palette.text),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.sectionGap),
          InfoCard(
            child: MergeSemantics(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.settingsHighContrast,
                          style: AppTextStyles.title.copyWith(
                            color: palette.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.settingsHighContrastSubtitle,
                          style: AppTextStyles.body.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Switch(
                    value: settings.highContrast,
                    onChanged: notifier.setHighContrast,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.phone_android, size: 20, color: palette.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.settingsSavedOnPhone,
                  style: AppTextStyles.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.sectionGap),
          MenuGroup(
            children: [
              MenuRow(
                icon: Icons.help_outline,
                title: l10n.settingsHelp,
                subtitle: l10n.settingsHelpSubtitle,
                onTap: () => context.push('/profile/settings/help'),
              ),
              MenuRow(
                icon: Icons.info_outline,
                title: l10n.settingsAbout,
                subtitle: l10n.settingsAboutSubtitle,
                onTap: () => context.push('/profile/settings/about'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          OutlinedAppButton(
            label: l10n.settingsLogout,
            icon: Icons.logout,
            color: palette.error,
            onPressed: () => _logout(context, ref),
          ),
        ],
      ),
    );
  }
}
