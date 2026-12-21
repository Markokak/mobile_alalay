import '../../../core/config/app_config.dart';

/// Minimal key-value store so the lockout can be tested without plugins.
abstract interface class LockoutStore {
  int? getInt(String key);
  Future<void> setInt(String key, int value);
  Future<void> remove(String key);
}

/// Locks PIN entry for [lockDuration] after [maxAttempts] wrong tries.
/// State is persisted so restarting the app does not reset it.
class PinLockout {
  PinLockout(
    this._store, {
    DateTime Function()? clock,
    this.maxAttempts = AppConfig.pinMaxAttempts,
    this.lockDuration = AppConfig.pinLockoutDuration,
  }) : _clock = clock ?? DateTime.now;

  final LockoutStore _store;
  final DateTime Function() _clock;
  final int maxAttempts;
  final Duration lockDuration;

  static const _failedKey = 'pin.failedAttempts';
  static const _lockedUntilKey = 'pin.lockedUntil';

  int get failedAttempts => _store.getInt(_failedKey) ?? 0;

  int get attemptsLeft => (maxAttempts - failedAttempts).clamp(0, maxAttempts);

  DateTime? get lockedUntil {
    final ms = _store.getInt(_lockedUntilKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  bool get isLocked => remaining > Duration.zero;

  Duration get remaining {
    final until = lockedUntil;
    if (until == null) return Duration.zero;
    final left = until.difference(_clock());
    return left.isNegative ? Duration.zero : left;
  }

  /// Records a wrong PIN. Returns true when this attempt started a lockout.
  Future<bool> recordFailure() async {
    if (isLocked) return true;
    final failed = failedAttempts + 1;
    if (failed >= maxAttempts) {
      await _store.setInt(
        _lockedUntilKey,
        _clock().add(lockDuration).millisecondsSinceEpoch,
      );
      await _store.setInt(_failedKey, 0);
      return true;
    }
    await _store.setInt(_failedKey, failed);
    return false;
  }

  /// Applies a lockout reported by the server, which is the source of truth.
  Future<void> lockFor(Duration duration) async {
    await _store.setInt(
      _lockedUntilKey,
      _clock().add(duration).millisecondsSinceEpoch,
    );
    await _store.setInt(_failedKey, 0);
  }

  Future<void> recordSuccess() async {
    await _store.remove(_failedKey);
    await _store.remove(_lockedUntilKey);
  }
}
