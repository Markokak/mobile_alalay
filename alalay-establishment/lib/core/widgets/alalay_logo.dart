import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The logo files in assets/logo (copied unchanged from design/logo).
enum AlalayLogoAsset {
  /// Symbol above the wordmark, in color, for white backgrounds.
  full('assets/logo/logo_full.svg'),

  /// Symbol above the wordmark, in white, for the blue sign-in wave.
  fullWhite('assets/logo/logo_full_white.svg'),

  /// Symbol only, in color.
  symbol('assets/logo/symbol.svg'),

  /// Symbol only, in white.
  symbolWhite('assets/logo/symbol_white.svg');

  const AlalayLogoAsset(this.path);

  final String path;

  static const String wordmark = 'assets/logo/wordmark.svg';
}

/// One logo file at a given height. The width follows the file's own
/// shape, so the logo is never stretched, recolored or redrawn.
class AlalayLogo extends StatelessWidget {
  const AlalayLogo(
    this.asset, {
    super.key,
    required this.height,
    this.semanticLabel = 'ALALAY',
  });

  final AlalayLogoAsset asset;
  final double height;

  /// Null hides the logo from screen readers (when text next to it already
  /// says ALALAY).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset.path,
      height: height,
      fit: BoxFit.contain,
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}

/// The top bar logo: the white symbol and the wordmark tinted white. Tinting
/// the wordmark white is the only recolor the brand rules allow.
class AlalayHeaderLogo extends StatelessWidget {
  const AlalayHeaderLogo({super.key, this.height = 38});

  /// Height of the symbol; the wordmark is sized from it.
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'ALALAY',
      image: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SvgPicture.asset(
            AlalayLogoAsset.symbolWhite.path,
            height: height,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
          SizedBox(width: height * 0.3),
          Padding(
            padding: EdgeInsets.only(bottom: height * 0.06),
            child: SvgPicture.asset(
              AlalayLogoAsset.wordmark,
              height: height * 0.6,
              fit: BoxFit.contain,
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    );
  }
}
