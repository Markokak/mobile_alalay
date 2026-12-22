import 'dart:math';

final Random _random = Random.secure();

/// A random (version 4) UUID such as `3f6c1d2e-8a4b-4c7d-9e0f-1a2b3c4d5e6f`.
///
/// Used as the `clientRequestId` of a save: one per receipt, sent again
/// unchanged when the cashier retries, so the server never saves it twice.
String newUuidV4() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // RFC 9562 variant
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
