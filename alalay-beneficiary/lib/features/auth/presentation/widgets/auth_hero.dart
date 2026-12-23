import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/alalay_logo.dart';

/// Blue gradient with a wavy bottom edge and the white logo (login design),
/// on the start and PIN pages. [compact] draws a shorter wave for a form
/// that needs the room.
class AuthHero extends StatelessWidget {
  const AuthHero({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final topInset = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, constraints) {
        final logoHeight = compact
            ? 96.0
            : math.min(180.0, constraints.maxWidth * 0.42);
        return ClipPath(
          clipper: WaveClipper(),
          child: Container(
            decoration: BoxDecoration(gradient: palette.headerGradient),
            // The wave rises 92 on the left: the space under the logo keeps
            // it whole.
            padding: EdgeInsets.fromLTRB(
              24,
              topInset + (compact ? 20 : 48),
              24,
              96,
            ),
            child: Center(
              child: AlalayLogo(AlalayLogoAsset.fullWhite, height: logoHeight),
            ),
          ),
        );
      },
    );
  }
}

/// Wavy bottom edge, after the login design.
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final h = size.height;
    final w = size.width;
    return Path()
      ..lineTo(0, h - 18)
      ..cubicTo(w * 0.18, h - 40, w * 0.3, h - 92, w * 0.4, h - 70)
      ..cubicTo(w * 0.45, h - 58, w * 0.4, h - 4, w * 0.55, h - 12)
      ..cubicTo(w * 0.75, h - 24, w * 0.92, h - 70, w, h - 120)
      ..lineTo(w, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
