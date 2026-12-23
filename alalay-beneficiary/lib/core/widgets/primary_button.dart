import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';
import 'whole_word_text.dart';

/// Full-width filled button in the primary color (style from the theme).
/// The label wraps instead of being cut off at large text sizes.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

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
        child: loading
            ? Semantics(
                label: context.l10n.loading,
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

/// Icon and label of a button; the label may wrap onto more lines. The
/// color comes from the button's own style.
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
        Flexible(
          child: WholeWordText(
            label,
            style: AppTextStyles.button,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
