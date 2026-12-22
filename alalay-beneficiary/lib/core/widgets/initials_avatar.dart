import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';

/// Round avatar with the holder's initials. The registry holds no photo.
/// Decorative: the name is always shown next to it.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.initials, this.size = 84});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.18),
        decoration: BoxDecoration(
          color: palette.tint,
          shape: BoxShape.circle,
          border: Border.all(
            color: palette.primary,
            width: palette.isHighContrast ? 2.5 : 1.5,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            initials,
            style: AppTextStyles.display.copyWith(
              color: palette.primary,
              fontSize: size * 0.36,
            ),
          ),
        ),
      ),
    );
  }
}
