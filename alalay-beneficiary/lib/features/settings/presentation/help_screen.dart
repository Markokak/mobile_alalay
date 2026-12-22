import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/info_card.dart';
import '../../../l10n/l10n.dart';

/// Common questions. No phone numbers: OSCA and PDAO contact details are not
/// in the API and are not made up here.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final items = <(IconData, String, String)>[
      (Icons.qr_code_2, l10n.helpUseCardQ, l10n.helpUseCardA),
      (Icons.receipt_long_outlined, l10n.helpMissingQ, l10n.helpMissingA),
      (Icons.event_busy, l10n.helpExpiredQ, l10n.helpExpiredA),
      (Icons.lock_reset, l10n.helpPasswordQ, l10n.helpPasswordA),
      (Icons.edit_note, l10n.helpDetailsQ, l10n.helpDetailsA),
      (Icons.support_agent, l10n.helpWhoQ, l10n.helpWhoA),
      (Icons.text_increase, l10n.helpTextQ, l10n.helpTextA),
    ];
    return AppScaffold(
      title: l10n.helpTitle,
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (icon, question, answer)) in items.indexed) ...[
            if (i > 0) const SizedBox(height: 12),
            InfoCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: palette.tint,
                      borderRadius: BorderRadius.circular(
                        AppDimens.radiusBadge,
                      ),
                    ),
                    child: Icon(icon, color: palette.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            question,
                            style: AppTextStyles.subtitle.copyWith(
                              color: palette.text,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          answer,
                          style: AppTextStyles.body.copyWith(
                            color: palette.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
