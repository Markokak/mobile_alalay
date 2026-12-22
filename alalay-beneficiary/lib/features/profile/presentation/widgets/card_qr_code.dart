import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// QR settings shared by the widget and the interop test, so the test checks
/// exactly what the app draws.
abstract final class CardQrSpec {
  /// Medium error correction: survives glare and small scratches on screen.
  static const int errorCorrectLevel = QrErrorCorrectLevel.M;

  /// White margin around the code, as a share of its size (a quiet zone of
  /// about four modules, which scanners need).
  static const double quietZoneFraction = 0.08;

  static QrPainter painter(String payload) => QrPainter(
    data: payload,
    version: QrVersions.auto,
    errorCorrectionLevel: errorCorrectLevel,
    gapless: true,
    eyeStyle: const QrEyeStyle(
      eyeShape: QrEyeShape.square,
      color: Colors.black,
    ),
    dataModuleStyle: const QrDataModuleStyle(
      dataModuleShape: QrDataModuleShape.square,
      color: Colors.black,
    ),
  );
}

/// The cardholder's QR code, black on white with a quiet zone. The cashier
/// app reads the ID number from it and checks the card.
class CardQrCode extends StatelessWidget {
  const CardQrCode({
    super.key,
    required this.payload,
    required this.size,
    this.semanticLabel,
  });

  final String payload;
  final double size;

  /// What a screen reader says for the code (from the language files).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final margin = size * CardQrSpec.quietZoneFraction;
    return Semantics(
      image: true,
      label: semanticLabel,
      child: Container(
        color: Colors.white,
        padding: EdgeInsets.all(margin),
        child: CustomPaint(
          size: Size.square(size - margin * 2),
          painter: CardQrSpec.painter(payload),
        ),
      ),
    );
  }
}
