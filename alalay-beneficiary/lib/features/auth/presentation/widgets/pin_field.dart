import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/form_fields.dart';
import '../../../../l10n/l10n.dart';

/// A box for the PIN: numbers only, hidden unless [visible].
class PinField extends StatelessWidget {
  const PinField({
    super.key,
    required this.label,
    required this.controller,
    required this.visible,
    this.onVisibleChanged,
    this.enabled = true,
    this.validator,
    this.onDone,
  });

  final String label;
  final TextEditingController controller;
  final bool visible;

  /// Adds the button that shows or hides the numbers.
  final ValueChanged<bool>? onVisibleChanged;
  final bool enabled;

  /// By default only the length is checked.
  final FormFieldValidator<String>? validator;

  /// The keyboard's "done". When null, it goes to the next box.
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onVisibleChanged = this.onVisibleChanged;
    final onDone = this.onDone;
    return LabeledField(
      label: label,
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        obscureText: !visible,
        enableSuggestions: false,
        autocorrect: false,
        keyboardType: TextInputType.number,
        textInputAction: onDone == null
            ? TextInputAction.next
            : TextInputAction.done,
        onFieldSubmitted: onDone == null ? null : (_) => onDone(),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(AppConfig.pinLength),
        ],
        style: AppTextStyles.subtitle.copyWith(letterSpacing: 4),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: onVisibleChanged == null
              ? null
              : IconButton(
                  tooltip: visible ? l10n.pinHide : l10n.pinShow,
                  icon: Icon(
                    visible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () => onVisibleChanged(!visible),
                ),
        ),
        validator:
            validator ??
            (pin) => (pin ?? '').length == AppConfig.pinLength
                ? null
                : l10n.pinLengthError(AppConfig.pinLength),
      ),
    );
  }
}
