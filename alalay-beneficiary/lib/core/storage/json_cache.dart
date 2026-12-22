import '../network/cached.dart';
import 'local_storage_service.dart';

/// Server answers kept for offline viewing, as `{ savedAt, value }` JSON in
/// preferences. Only masked data is stored here (no raw ID numbers).
class JsonCache {
  JsonCache(this._storage);

  final LocalStorageService _storage;

  /// Every cache key starts with this, so sign-out can remove them all.
  static const prefix = 'cache.';

  Cached<T>? read<T>(String key, T Function(Map<String, dynamic>) fromJson) {
    final json = _storage.getJson('$prefix$key');
    if (json is! Map<String, dynamic>) return null;
    try {
      return Cached(
        fromJson(json['value'] as Map<String, dynamic>),
        savedAt: DateTime.parse(json['savedAt'] as String).toUtc(),
      );
    } on Object {
      return null; // Corrupt or from an older app version.
    }
  }

  Future<DateTime> write(
    String key,
    Map<String, dynamic> value, {
    DateTime? now,
  }) async {
    final savedAt = (now ?? DateTime.now()).toUtc();
    await _storage.setJson('$prefix$key', {
      'savedAt': savedAt.toIso8601String(),
      'value': value,
    });
    return savedAt;
  }

  Future<void> clear() => _storage.removeWhere(prefix);
}
