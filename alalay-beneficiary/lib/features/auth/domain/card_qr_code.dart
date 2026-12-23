import '../../../core/config/app_config.dart';

/// The ID number in the text of a card's QR code, or null when the code is
/// not from a card. Only the ID number is used; the rest of the text is
/// never sent or kept.
String? idNumberFromQrCode(String text) =>
    AppConfig.idNumberInQrCode.firstMatch(text.toUpperCase())?.group(0);
