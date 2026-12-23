import 'package:flutter/widgets.dart';

import '../utils/text_width.dart';

/// A title, heading or chip label. It wraps between words like any text;
/// when one word alone is wider than its place (at a large text size), the
/// text is drawn smaller instead of breaking that word in the middle.
///
/// It measures its place with a [LayoutBuilder], so it cannot be used in an
/// `AlertDialog`.
class WholeWordText extends StatelessWidget {
  const WholeWordText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final longest = longestWordWidth(context, text, style);
      if (longest <= constraints.maxWidth) {
        return Text(text, style: style, textAlign: textAlign);
      }
      final size = style.fontSize!;
      final scale = MediaQuery.textScalerOf(context).scale(size) / size;
      return Text(
        text,
        style: style,
        textAlign: textAlign,
        // Letter spacing does not get smaller with the text: 2 is left over
        // for it.
        textScaler: TextScaler.linear(
          scale * (constraints.maxWidth - 2) / longest,
        ),
      );
    },
  );
}
