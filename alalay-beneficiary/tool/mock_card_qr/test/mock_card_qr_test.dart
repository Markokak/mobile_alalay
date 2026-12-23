// Makes the QR code pictures for the printed mock cards.
//
//   cd alalay-beneficiary/tool/mock_card_qr
//   flutter test
//
// One PNG per card, named after its ID number, is saved in build/mock_cards
// (not in git). Print them on the mock cards. Each picture is also read back
// with a QR decoder (zxing2) and checked with the functions of both apps: the
// Establishment App scans the card at the store, and the Beneficiary App scans
// it once to activate the account.
//
// The cards are the sample cards of alalay-backend/scripts/seed.js, with one
// number that is not registered, for the "Not valid" screen. For other cards:
//
//   flutter test --dart-define=IDS=SC-DEMO-0187-2041,PWD-DEMO-2210-5566
//
// Sample ID numbers only, never a real one. The camera itself still needs a
// test with a real phone.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:alalay_beneficiary/features/auth/domain/card_qr_code.dart';
import 'package:capstone_alalay/features/verify/presentation/verify_screen.dart'
    show idFromQrPayload;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:zxing2/qrcode.dart';

const ids = String.fromEnvironment('IDS');
const pictureSize = 800;

/// The ID numbers in the seed script, or those given with `IDS`.
Set<String> cardNumbers() {
  if (ids.isNotEmpty) {
    return {for (final id in ids.split(',')) id.trim().toUpperCase()};
  }
  final seed = File('../../../alalay-backend/scripts/seed.js');
  return {
    for (final match in RegExp(
      r'(SC|PWD)-DEMO-\d{4}-\d{4}',
    ).allMatches(seed.readAsStringSync()))
      match[0]!,
  };
}

/// Black on white, with the white border that scanners need around it.
Future<ui.Image> drawQr(String text) {
  final size = pictureSize.toDouble();
  final border = size * 0.1;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & Size.square(size), Paint()..color = Colors.white)
    ..translate(border, border);
  QrPainter(
    data: text,
    version: QrVersions.auto,
    // Still readable with small scratches on the card.
    errorCorrectionLevel: QrErrorCorrectLevel.M,
    gapless: true,
    eyeStyle: const QrEyeStyle(
      eyeShape: QrEyeShape.square,
      color: Colors.black,
    ),
    dataModuleStyle: const QrDataModuleStyle(
      dataModuleShape: QrDataModuleShape.square,
      color: Colors.black,
    ),
  ).paint(canvas, Size.square(size - border * 2));
  return recorder.endRecording().toImage(pictureSize, pictureSize);
}

/// The text a QR decoder reads from [image].
Future<String> readQr(ui.Image image) async {
  final rgba = (await image.toByteData())!;
  final pixels = Int32List(image.width * image.height);
  for (var i = 0; i < pixels.length; i++) {
    final gray = rgba.getUint8(i * 4); // black and white only
    pixels[i] = 0xff << 24 | gray << 16 | gray << 8 | gray;
  }
  final source = RGBLuminanceSource(image.width, image.height, pixels);
  return QRCodeReader().decode(BinaryBitmap(HybridBinarizer(source))).text;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final folder = Directory('build/mock_cards');

  for (final id in cardNumbers()) {
    test('$id: picture made, read back and accepted', () async {
      final image = await drawQr(id);
      final text = await readQr(image);
      expect(text, id);
      expect(idFromQrPayload(text), id, reason: 'Establishment App');
      expect(idNumberFromQrCode(text), id, reason: 'Beneficiary App');

      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      folder.createSync(recursive: true);
      File('${folder.path}/$id.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  tearDownAll(() => debugPrint('Saved in ${folder.absolute.path}'));
}
