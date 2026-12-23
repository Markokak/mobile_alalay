import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_storage_service.dart';
import '../../auth/data/auth_repository.dart';

/// The name of the cashier on duty, as he or she typed it. It is saved with
/// every discount, and stays on this phone until someone changes it or the
/// store signs out.
class CurrentCashierNotifier extends Notifier<String?> {
  static String _key(String estId) => '$cashierKeyPrefix.name.$estId';

  @override
  String? build() {
    final session = ref.watch(authSessionProvider);
    if (session == null) return null;
    final name = ref
        .read(localStorageProvider)
        .getString(_key(session.establishment.id))
        ?.trim();
    return name == null || name.isEmpty ? null : name;
  }

  Future<void> setName(String name) async {
    final session = ref.read(authSessionProvider);
    final typed = name.trim();
    if (session == null || typed.isEmpty) return;
    await ref
        .read(localStorageProvider)
        .setString(_key(session.establishment.id), typed);
    state = typed;
  }
}

final currentCashierProvider =
    NotifierProvider<CurrentCashierNotifier, String?>(
      CurrentCashierNotifier.new,
    );
