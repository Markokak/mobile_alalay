import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';

/// Round avatar with a person's initials. Decorative: the name is always
/// shown next to it.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.size = 56});

  final String name;
  final double size;

  /// First letters of the first and last words: "Ana Cruz" → "AC".
  static String initialsOf(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    String first(String w) => w.characters.first.toUpperCase();
    if (words.length == 1) return first(words.first);
    return '${first(words.first)}${first(words.last)}';
  }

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
          border: Border.all(color: palette.primary, width: 1.5),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            initialsOf(name),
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
