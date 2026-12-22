import 'api_exception.dart';

/// A value from the server or from the device cache.
class Cached<T> {
  const Cached(this.value, {required this.savedAt, this.error});

  final T value;

  /// When [value] was received from the server.
  final DateTime savedAt;

  /// Set when the latest refresh failed and [value] is the cached copy.
  final ApiException? error;

  bool get isStale => error != null;

  Cached<T> withError(ApiException e) =>
      Cached(value, savedAt: savedAt, error: e);
}
