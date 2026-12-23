import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';

/// A visible label above a field, as in the design. The label is not cut
/// off at large text (it wraps), and screen readers still read it as the
/// field's name. Buttons inside the field (show password, clear) keep their
/// own labels.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: FieldLabel(label)),
        const SizedBox(height: 6),
        Semantics(label: label, child: child),
      ],
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTextStyles.bodyStrong.copyWith(color: context.palette.text),
  );
}

/// Looks like an input box; tapping it opens a picker (dates, card type).
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.icon,
    required this.onTap,
    this.value,
    this.onClear,
    this.clearTooltip,
  });

  final String label;

  /// Shown when nothing is chosen ("All").
  final String placeholder;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;

  /// When set and a value is chosen, a clear button is shown.
  final VoidCallback? onClear;
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shown = value ?? placeholder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: FieldLabel(label)),
        const SizedBox(height: 6),
        Material(
          color: palette.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.radiusInput),
            side: palette.borderSide,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: '$label: $shown',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(AppDimens.radiusInput),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(icon, color: palette.textSecondary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                shown,
                                style: AppTextStyles.body.copyWith(
                                  color: value == null
                                      ? palette.textSecondary
                                      : palette.text,
                                  fontWeight: value == null
                                      ? FontWeight.w400
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.expand_more,
                              color: palette.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (value != null && onClear != null)
                IconButton(
                  tooltip: clearTooltip,
                  onPressed: onClear,
                  icon: Icon(Icons.close, color: palette.textSecondary),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
