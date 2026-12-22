import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/alalay_logo.dart';

/// Blue gradient with a wavy bottom edge and the white logo, as in the
/// sign-in design (screen 01) and the Beneficiary App. Both sign-in steps
/// use it; [compact] has a smaller logo, for the cashier list.
class AuthHero extends StatelessWidget {
  const AuthHero({super.key, this.compact = false, this.caption});

  final bool compact;

  /// Small white line under the logo (the step).
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final topInset = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, constraints) {
        final logoHeight = compact
            ? 84.0
            : math.min(160.0, constraints.maxWidth * 0.38);
        return ClipPath(
          clipper: WaveClipper(),
          child: Container(
            decoration: BoxDecoration(gradient: palette.headerGradient),
            // The wave rises about 75 dp from the bottom edge, so the bottom
            // padding keeps the caption on the blue in both sizes.
            padding: EdgeInsets.fromLTRB(
              24,
              topInset + (compact ? 16 : 40),
              24,
              88,
            ),
            child: Column(
              children: [
                AlalayLogo(AlalayLogoAsset.fullWhite, height: logoHeight),
                if (caption != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    caption!,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.label.copyWith(
                      color: palette.onPrimary,
                      fontSize: 15,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Wavy bottom edge, after the sign-in design.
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
