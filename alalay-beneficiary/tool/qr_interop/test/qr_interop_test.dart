// Draws the Beneficiary App's QR code, decodes the picture with a real QR
// decoder (zxing2), and passes the text through the Establishment App's QR
// parser, the same function its scanner calls.
//
// It checks the drawing and the parser. It does not use a camera: a real
// phone scan still needs a manual test.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:alalay_beneficiary/features/profile/presentation/widgets/card_qr_code.dart';
import 'package:capstone_alalay/features/verify/presentation/verify_screen.dart'
    as establishment;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxing2/qrcode.dart';

/// Renders [CardQrCode] and returns the text a QR decoder reads from it.
Future<String> renderAndDecode(
  WidgetTester tester, {
  required String payload,
  required double size,
  double pixelRatio = 1,
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Colors.white,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: CardQrCode(payload: payload, size: size),
          ),
        ),
      ),
    ),
  );
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;

  final (width, height, rgba) = (await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final result = (image.width, image.height, bytes!);
    image.dispose();
    return result;
  }))!;

  // RGBA bytes to the ARGB ints zxing2 expects.
  final pixels = Int32List(width * height);
  for (var i = 0; i < pixels.length; i++) {
    final r = rgba.getUint8(i * 4);
    final g = rgba.getUint8(i * 4 + 1);
    final b = rgba.getUint8(i * 4 + 2);
    final a = rgba.getUint8(i * 4 + 3);
    pixels[i] = (a << 24) | (r << 16) | (g << 8) | b;
  }
  final source = RGBLuminanceSource(width, height, pixels);
  final result = QRCodeReader().decode(
    BinaryBitmap(HybridBinarizer(source)),
  );
  return result.text;
}

void main() {
  // Synthetic seed IDs from the backend, both card types.
  const ids = ['SC-DEMO-0187-2041', 'SC-DEMO-4402-1150', 'PWD-DEMO-2210-5566'];

  for (final id in ids) {
    testWidgets('$id: decoded and accepted by the cashier parser', (
      tester,
    ) async {
      // Home screen size and the full-screen QR size.
      for (final size in [200.0, 320.0]) {
        final text = await renderAndDecode(tester, payload: id, size: size);
        expect(text, id, reason: 'decoded text at $size px');
        expect(
          establishment.idFromQrPayload(text),
          id,
          reason: 'cashier parser at $size px',
        );
      }
    });
  }

  testWidgets('a small, low-resolution QR still decodes', (tester) async {
    // 150 logical px at 0.75x: about 112 device px.
    final text = await renderAndDecode(
      tester,
      payload: 'PWD-DEMO-2210-5566',
      size: 150,
      pixelRatio: 0.75,
    );
    expect(establishment.idFromQrPayload(text), 'PWD-DEMO-2210-5566');
  });

  test('the cashier parser rejects text that is not an ID number', () {
    expect(establishment.idFromQrPayload('hello'), isNull);
    expect(establishment.idFromQrPayload(''), isNull);
  });
}
