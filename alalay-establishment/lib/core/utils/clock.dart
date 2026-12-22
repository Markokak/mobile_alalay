import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current instant. Tests override it to check "today" in Manila time
/// without depending on the phone's clock or time zone.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
