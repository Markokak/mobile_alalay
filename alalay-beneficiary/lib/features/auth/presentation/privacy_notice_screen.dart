import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';

/// Privacy notice accepted at activation and reachable from Profile. "Who
/// can see it" lists exactly what the card check (`GET /cards/verify`)
/// returns to a store.
class PrivacyNoticeScreen extends StatelessWidget {
  const PrivacyNoticeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final sections = <(String, String)>[
      (l10n.privacyWhoRunsTitle, l10n.privacyWhoRunsBody),
      (l10n.privacyKeepsTitle, l10n.privacyKeepsBody),
      (l10n.privacyNotCollectTitle, l10n.privacyNotCollectBody),
      (l10n.privacyWhyTitle, l10n.privacyWhyBody),
      (l10n.privacyWhoSeesTitle, l10n.privacyWhoSeesBody),
      (l10n.privacyPhoneTitle, l10n.privacyPhoneBody),
      (l10n.privacyRightsTitle, l10n.privacyRightsBody),
    ];
    return AppScaffold(
      title: l10n.privacyTitle,
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatusBanner(
            tone: BannerTone.info,
            title: l10n.privacyPocTitle,
            message: l10n.privacyPocBody,
          ),
          const SizedBox(height: 16),
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < sections.length; i++) ...[
                  if (i > 0) const CardDivider(space: 28),
                  Semantics(
                    header: true,
                    child: Text(
                      sections[i].$1,
                      style: AppTextStyles.subtitle.copyWith(
                        color: palette.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    sections[i].$2,
                    style: AppTextStyles.body.copyWith(color: palette.text),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
