import 'dart:math';

/// Client-side transaction reference `ALY-YY-#######`. Sent with the save
/// request as an idempotency key; the server may answer with its own
/// reference, which then takes precedence.
abstract final class ReferenceGenerator {
  static final Random _random = Random.secure();
  static final RegExp pattern = RegExp(r'^ALY-\d{2}-\d{7}$');

  static String generate({DateTime? now}) {
    final year = ((now ?? DateTime.now()).year % 100).toString().padLeft(
      2,
      '0',
    );
    final digits = List.generate(7, (_) => _random.nextInt(10)).join();
    return 'ALY-$year-$digits';
  }
}
