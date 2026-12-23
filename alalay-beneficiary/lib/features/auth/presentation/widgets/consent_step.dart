import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/icon_text_row.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../l10n/l10n.dart';

/// Activation, step 2: what ALALAY keeps and who sees it, the full privacy
/// notice, and the box to accept it. The server records the consent with the
/// next step, before it sends anything about the cardholder.
class ConsentStep extends StatefulWidget {
  const ConsentStep({
    super.key,
    required this.accepted,
    required this.onAcceptedChanged,
    required this.onContinue,
  });

  final bool accepted;
  final ValueChanged<bool> onAcceptedChanged;
  final VoidCallback onContinue;

  @override
  State<ConsentStep> createState() => _ConsentStepState();
}

class _ConsentStepState extends State<ConsentStep> {
  bool _missing = false;

  void _continue() {
    if (widget.accepted) return widget.onContinue();
    setState(() => _missing = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final points = [
      (Icons.folder_shared_outlined, l10n.consentKeeps),
      (Icons.visibility_outlined, l10n.consentWhoSees),
      (Icons.smartphone, l10n.consentOnePhone),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, (icon, text)) in points.indexed) ...[
                if (i > 0) const SizedBox(height: 16),
                IconTextRow(
                  icon: Icon(icon, color: palette.primary, size: 28),
                  child: Text(
                    text,
                    style: AppTextStyles.body.copyWith(color: palette.text),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => context.push('/privacy'),
            icon: const Icon(Icons.privacy_tip_outlined),
            label: Text(l10n.readPrivacyNotice),
          ),
        ),
        MergeSemantics(
          child: InkWell(
            onTap: () => widget.onAcceptedChanged(!widget.accepted),
            borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: widget.accepted,
                  onChanged: (v) => widget.onAcceptedChanged(v ?? false),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 8),
                    child: Text(
                      l10n.consentAccept,
                      style: AppTextStyles.body.copyWith(color: palette.text),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_missing && !widget.accepted)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 6),
            child: Semantics(
              liveRegion: true,
              child: Text(
                l10n.consentRequired,
                style: AppTextStyles.caption.copyWith(color: palette.error),
              ),
            ),
          ),
        const SizedBox(height: 20),
        PrimaryButton(label: l10n.continueButton, onPressed: _continue),
      ],
    );
  }
}
