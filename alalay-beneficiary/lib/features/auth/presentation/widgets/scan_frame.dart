import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

/// Yellow corner marks and a moving scan line on the dark camera area, as in
/// the Establishment App.
class ScanFrame extends StatefulWidget {
  const ScanFrame({super.key});

  @override
  State<ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<ScanFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the phone's "reduce motion" setting.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.palette.scannerAccent;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide * 0.78;
        return Center(
          child: SizedBox.square(
            dimension: side,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _CornerPainter(accent)),
                ),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => Positioned(
                    left: 12,
                    right: 12,
                    top: 12 + (side - 24) * _controller.value,
                    child: Container(height: 2, color: accent),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 28.0;
    final w = size.width;
    final h = size.height;
    // Each corner: from one side, through the corner, to the other side.
    for (final corner in [
      const [Offset(0, len), Offset.zero, Offset(len, 0)],
      [Offset(w - len, 0), Offset(w, 0), Offset(w, len)],
      [Offset(0, h - len), Offset(0, h), Offset(len, h)],
      [Offset(w - len, h), Offset(w, h), Offset(w, h - len)],
    ]) {
      canvas.drawPath(Path()..addPolygon(corner, false), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) =>
      oldDelegate.color != color;
}
