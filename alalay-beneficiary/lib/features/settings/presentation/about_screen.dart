import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/alalay_logo.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../l10n/l10n.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final paragraphs = [
      l10n.aboutWhat,
      l10n.aboutWho,
      l10n.aboutPoc,
      l10n.aboutNoTracking,
    ];
    return AppScaffold(
      title: l10n.aboutTitle,
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: AlalayLogo(AlalayLogoAsset.full, height: 120),
                ),
                const SizedBox(height: 20),
                for (final (i, text) in paragraphs.indexed) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Text(
                    text,
                    style: AppTextStyles.body.copyWith(color: palette.text),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedAppButton(
            label: l10n.aboutPrivacyButton,
            icon: Icons.privacy_tip_outlined,
            onPressed: () => context.push('/privacy'),
          ),
        ],
      ),
    );
  }
}
