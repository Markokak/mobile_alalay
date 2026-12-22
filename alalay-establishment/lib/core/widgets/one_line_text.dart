import 'package:flutter/widgets.dart';

/// Text that must stay in one piece, such as a reference number. When it is
/// wider than its place it gets smaller instead of breaking in the middle.
class OneLineText extends StatelessWidget {
  const OneLineText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(text, maxLines: 1, style: style),
  );
}
