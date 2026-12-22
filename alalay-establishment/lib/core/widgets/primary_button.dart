import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';

/// Full-width filled button in the primary color (style from the theme).
/// The label wraps instead of being cut off at large text sizes. [color]
/// fills it with another color (red for Log out in the dialog).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.loadingLabel,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  /// Read out while [loading]; defaults to "Loading".
  final String? loadingLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppDimens.buttonHeight,
        minWidth: double.infinity,
      ),
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: color == null
            ? null
            : FilledButton.styleFrom(backgroundColor: color),
        child: loading
            ? Semantics(
                label: loadingLabel ?? context.l10n.loading,
                liveRegion: true,
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: palette.onPrimary,
                  ),
                ),
              )
            : ButtonContent(label: label, icon: icon),
      ),
    );
  }
}

/// Icon and label of a button; the label may wrap onto more lines.
class ButtonContent extends StatelessWidget {
  const ButtonContent({super.key, required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 24), const SizedBox(width: 10)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
  }
}
