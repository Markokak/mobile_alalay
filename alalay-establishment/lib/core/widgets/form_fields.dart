import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';

/// A visible label above a field, as in the design. The label is not cut
/// off at large text (it wraps), and screen readers still read it as the
/// field's name. Buttons inside the field (show password, clear) keep their
/// own labels. [labelTrailing] sits after the label (a "Changed by cashier"
/// marker) and is read on its own.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.child,
    this.labelTrailing,
  });

  final String label;
  final Widget child;
  final Widget? labelTrailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (labelTrailing == null)
          ExcludeSemantics(child: FieldLabel(label))
        else
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ExcludeSemantics(child: FieldLabel(label)),
              labelTrailing!,
            ],
          ),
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

/// A row of choice chips with "All" first, for list filters. Chips wrap
/// onto more lines when they do not fit.
class OptionChips<T> extends StatelessWidget {
  const OptionChips({
    super.key,
    required this.label,
    required this.allLabel,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final String allLabel;
  final List<(T, String)> options;

  /// Null means "All".
  final T? selected;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: FieldLabel(label)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            SelectChip(
              label: allLabel,
              selected: selected == null,
              onTap: () => onSelected(null),
              exclusive: true,
            ),
            for (final (value, text) in options)
              SelectChip(
                label: text,
                selected: selected == value,
                onTap: () => onSelected(value),
                exclusive: true,
              ),
          ],
        ),
      ],
    );
  }
}

/// One chip: filled with a check mark when selected, so the choice is
/// never shown by color alone. [exclusive] marks it as one of a group.
class SelectChip extends StatelessWidget {
  const SelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.exclusive = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool exclusive;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: exclusive,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? palette.primary : palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
          side: selected
              ? BorderSide(color: palette.primary, width: palette.borderWidth)
              : palette.borderSide,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(Icons.check, size: 20, color: palette.onPrimary),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: AppTextStyles.label.copyWith(
                        fontSize: 16,
                        color: selected ? palette.onPrimary : palette.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Peso amount input in the style of the design's "Purchase amount" field
/// (screen 09): a label above, a large value after a ₱ sign, and a helper
/// line below. Accepts digits and up to two decimals.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.label,
    required this.controller,
    this.helper,
    this.validator,
    this.enabled = true,
    this.onChanged,
    this.textInputAction = TextInputAction.next,
    this.focusNode,
    this.labelTrailing,
  });

  final String label;
  final String? helper;
  final Widget? labelTrailing;
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;
  final FocusNode? focusNode;

  static final _amount = RegExp(r'^\d{0,7}(\.\d{0,2})?$');

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LabeledField(
      label: label,
      labelTrailing: labelTrailing,
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: textInputAction,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          TextInputFormatter.withFunction(
            (oldValue, newValue) =>
                _amount.hasMatch(newValue.text) ? newValue : oldValue,
          ),
        ],
        style: AppTextStyles.amountLarge.copyWith(
          color: palette.text,
          fontSize: 26,
        ),
        decoration: InputDecoration(
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 16, right: 6),
            child: Text(
              '₱',
              style: AppTextStyles.amountLarge.copyWith(
                color: palette.textSecondary,
                fontSize: 26,
              ),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 0),
          hintText: '0.00',
          helperText: helper,
          helperMaxLines: 4,
          errorMaxLines: 4,
        ),
        validator: validator,
        onChanged: onChanged,
      ),
    );
  }
}
