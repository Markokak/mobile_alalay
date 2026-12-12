import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/local_storage_service.dart';
import '../domain/pin_lockout.dart';

enum PinCheck { valid, invalid }

class EstablishmentRepository {
  EstablishmentRepository(this._api);

  final ApiClient _api;

  /// Checks the establishment PIN on the server.
  /// Throws [ApiException] when the server cannot be reached.
  Future<PinCheck> verifyPin(String pin) async {
    try {
      final data = await _api.post<Map<String, dynamic>>(
        '/establishments/me/pin/verify',
        body: {'pin': pin},
      );
      return data['valid'] == true ? PinCheck.valid : PinCheck.invalid;
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.forbidden ||
          e.type == ApiErrorType.validation) {
        return PinCheck.invalid;
      }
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

final pinLockoutProvider = Provider<PinLockout>(
  (ref) => PinLockout(_StorageLockoutStore(ref.watch(localStorageProvider))),
);

/// When the PIN was last entered correctly. The cashier list editor stays
/// open for [AppConfig.pinUnlockWindow] after that.
class PinUnlockNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void unlock() => state = DateTime.now();

  void lock() => state = null;
}

final pinUnlockProvider = NotifierProvider<PinUnlockNotifier, DateTime?>(
  PinUnlockNotifier.new,
);
