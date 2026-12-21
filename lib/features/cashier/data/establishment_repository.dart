import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/local_storage_service.dart';
import '../domain/pin_lockout.dart';

/// Outcome of `POST /establishments/:id/verify-pin`.
sealed class PinCheck {
  const PinCheck();
}

/// Correct PIN. [pinToken] authorises cashier-list edits until [expiresAt]
/// and is kept in memory only.
final class PinAccepted extends PinCheck {
  const PinAccepted(this.pinToken, this.expiresAt);
  final String pinToken;
  final DateTime expiresAt;
}

final class PinRejected extends PinCheck {
  const PinRejected(this.attemptsRemaining);

  /// As counted by the server; null when it did not say.
  final int? attemptsRemaining;
}

/// The server locked PIN entry after too many wrong tries.
final class PinLocked extends PinCheck {
  const PinLocked(this.retryAfter);
  final Duration retryAfter;
}

class EstablishmentRepository {
  EstablishmentRepository(this._api);

  final ApiClient _api;

  /// Checks the establishment PIN on the server, which also counts wrong
  /// tries and applies the lockout.
  /// Throws [ApiException] when the server cannot be reached.
  Future<PinCheck> verifyPin(String establishmentId, String pin) async {
    try {
      final data = await _api.post<Map<String, dynamic>>(
        '/establishments/${Uri.encodeComponent(establishmentId)}/verify-pin',
        body: {'pin': pin},
      );
      final token = data['pinToken'];
      if (data['valid'] != true || token is! String) {
        return const PinRejected(null);
      }
      final expiresAt =
          DateTime.tryParse(data['expiresAt'] as String? ?? '') ??
          DateTime.now().add(AppConfig.pinUnlockWindow);
      return PinAccepted(token, expiresAt);
    } on ApiException catch (e) {
      if (e.code == 'PIN_INVALID') {
        final left = e.details?['attemptsRemaining'];
        return PinRejected(left is num ? left.toInt() : null);
      }
      if (e.type == ApiErrorType.locked) {
        final seconds = e.details?['retryAfterSeconds'];
        return PinLocked(
          seconds is num
              ? Duration(seconds: seconds.toInt())
              : AppConfig.pinLockoutDuration,
        );
      }
      if (e.type == ApiErrorType.validation) return const PinRejected(null);
      rethrow;
    }
  }
}

final establishmentRepositoryProvider = Provider<EstablishmentRepository>(
  (ref) => EstablishmentRepository(ref.watch(apiClientProvider)),
);

class _StorageLockoutStore implements LockoutStore {
  _StorageLockoutStore(this._storage);
  final LocalStorageService _storage;

  @override
  int? getInt(String key) => _storage.getInt(key);

  @override
  Future<void> remove(String key) => _storage.remove(key);

  @override
  Future<void> setInt(String key, int value) => _storage.setInt(key, value);
}

/// Mirrors the server lockout on the device so the PIN field stays disabled
/// with a countdown, also across app restarts.
final pinLockoutProvider = Provider<PinLockout>(
  (ref) => PinLockout(_StorageLockoutStore(ref.watch(localStorageProvider))),
);

/// A correct PIN: the server's short-lived token for cashier-list edits.
class PinUnlock {
  const PinUnlock({
    required this.pinToken,
    required this.expiresAt,
    required this.unlockedAt,
  });

  final String pinToken;
  final DateTime expiresAt;
  final DateTime unlockedAt;

  /// Open until the token expires or [AppConfig.pinUnlockWindow] passes,
  /// whichever comes first.
  bool get isActive {
    final now = DateTime.now();
    return now.isBefore(expiresAt) &&
        now.difference(unlockedAt) < AppConfig.pinUnlockWindow;
  }
}

/// Holds the PIN token in memory only. Cleared when the editor closes.
class PinUnlockNotifier extends Notifier<PinUnlock?> {
  @override
  PinUnlock? build() => null;

  void unlock(PinAccepted accepted) => state = PinUnlock(
    pinToken: accepted.pinToken,
    expiresAt: accepted.expiresAt,
    unlockedAt: DateTime.now(),
  );

  void lock() => state = null;

  /// The token to send as `X-Pin-Token`, or null when the PIN must be
  /// entered again.
  String? get activeToken {
    final unlock = state;
    return unlock != null && unlock.isActive ? unlock.pinToken : null;
  }
}

final pinUnlockProvider = NotifierProvider<PinUnlockNotifier, PinUnlock?>(
  PinUnlockNotifier.new,
);
