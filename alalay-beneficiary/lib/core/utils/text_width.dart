import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// How wide [text] is on one line when a `Text` with [style] draws it here,
/// at the page's text size or at [scaler]. Rounded up, so a box of this
/// width always holds it.
double textWidth(
  BuildContext context,
  String text,
  TextStyle style, {
  TextScaler? scaler,
}) {
  final painter = TextPainter(
    // Merged with the inherited style, which brings the theme's letter
    // spacing.
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: Directionality.of(context),
    textScaler: scaler ?? MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width.ceilToDouble() + 1;
  painter.dispose();
  return width;
}

/// How wide the longest word of [text] is. In a narrower place, the word
/// breaks between two lines.
double longestWordWidth(BuildContext context, String text, TextStyle style) => [
  for (final word in text.split(RegExp(r'\s+')))
    textWidth(context, word, style),
].reduce(math.max);

/// Lets a long code, such as an ID number, go on to the next line after a
/// hyphen. Without this, a code that is wider than its place breaks in the
/// middle of a group.
String breakAfterHyphens(String code) => code.replaceAll('-', '-\u200B');
