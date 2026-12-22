import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'primary_button.dart';

/// Full-width white button with a primary border (style from the theme).
/// [color] changes the text and border, e.g. red for Log out.
class OutlinedAppButton extends StatelessWidget {
  const OutlinedAppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppDimens.buttonHeight,
        minWidth: double.infinity,
      ),
      child: OutlinedButton(
        onPressed: onPressed,
        style: c == null
            ? null
            : OutlinedButton.styleFrom(
                foregroundColor: c,
                side: BorderSide(color: c, width: 1.5),
              ),
        child: ButtonContent(label: label, icon: icon),
      ),
    );
  }
}
