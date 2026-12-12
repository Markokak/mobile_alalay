import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/cashier_name.dart';

/// Cashier names for the signed-in establishment. Local storage is the
/// working copy; the server copy is pulled and pushed when reachable.
class CashierListRepository {
  CashierListRepository(this._api, this._storage);

  final ApiClient _api;
  final LocalStorageService _storage;

  static const _path = '/establishments/me/cashiers';
  String _listKey(String estId) => 'cashiers.list.$estId';
  String _pendingKey(String estId) => 'cashiers.pending.$estId';

  List<CashierName> loadLocal(String estId) {
    final json = _storage.getJson(_listKey(estId));
    if (json is! List) return const [];
    return json
        .whereType<Map<String, dynamic>>()
        .map(CashierName.fromJson)
        .toList(growable: false);
  }

  bool hasPendingChanges(String estId) =>
      _storage.getBool(_pendingKey(estId)) ?? false;

  /// Pushes pending local edits, then pulls the server list.
  /// Throws [ApiException] when the server cannot be reached.
  Future<List<CashierName>> sync(String estId) async {
    if (hasPendingChanges(estId)) {
      return _push(estId, loadLocal(estId));
    }
    final data = await _api.get<Map<String, dynamic>>(_path);
    final list = _parse(data);
    await _saveLocal(estId, list);
    return list;
  }

  /// Saves locally first, then tries the server. Returns the list as stored.
  Future<List<CashierName>> save(String estId, List<CashierName> list) async {
    await _saveLocal(estId, list);
    await _storage.setBool(_pendingKey(estId), true);
    try {
      return await _push(estId, list);
    } on ApiException catch (e) {
      // The server rejected the values: surface it to the editor.
      if (e.type == ApiErrorType.validation ||
          e.type == ApiErrorType.conflict) {
        rethrow;
      }
      return list; // Kept locally; pushed on the next sync.
    }
  }

  Future<List<CashierName>> _push(String estId, List<CashierName> list) async {
    final data = await _api.put<Map<String, dynamic>>(
      _path,
      body: {'cashiers': list.map((c) => c.toJson()).toList()},
    );
    final saved = _parse(data);
    await _saveLocal(estId, saved);
    await _storage.remove(_pendingKey(estId));
    return saved;
  }

  List<CashierName> _parse(Map<String, dynamic> data) =>
      (data['cashiers'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CashierName.fromJson)
          .toList(growable: false);

  Future<void> _saveLocal(String estId, List<CashierName> list) =>
      _storage.setJson(_listKey(estId), list.map((c) => c.toJson()).toList());

  static String newLocalId() {
    final r = Random.secure();
    return 'local-${List.generate(12, (_) => r.nextInt(16).toRadixString(16)).join()}';
  }
}

final cashierListRepositoryProvider = Provider<CashierListRepository>(
  (ref) => CashierListRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
  ),
);

class CashierListNotifier extends AsyncNotifier<List<CashierName>> {
  @override
  Future<List<CashierName>> build() async {
    final session = ref.watch(authSessionProvider);
    if (session == null) return const [];
    final repo = ref.read(cashierListRepositoryProvider);
    final estId = session.establishment.id;
    final local = repo.loadLocal(estId);

    if (local.isEmpty) {
      // Nothing to show yet: wait for the server list.
      try {
        return await repo.sync(estId);
      } on ApiException {
        return const [];
      }
    }
    unawaited(_refreshInBackground(estId));
    return local;
  }

  Future<void> _refreshInBackground(String estId) async {
    try {
      final remote = await ref.read(cashierListRepositoryProvider).sync(estId);
      if (ref.mounted) state = AsyncData(remote);
    } on ApiException {
      // Offline: keep the local list.
    }
  }

  /// Replaces the whole list. Keeps the on-duty selection consistent.
  Future<void> replaceAll(List<CashierName> list) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    final saved = await ref
        .read(cashierListRepositoryProvider)
        .save(session.establishment.id, list);
    // Q13: cashier list edits are assumed not to be audit-logged. If a log is
    // required, record the change here.
    state = AsyncData(saved);
    ref.read(currentCashierProvider.notifier).reconcile(saved);
  }

  Future<CashierName> add(String name) async {
    final current = state.value ?? const <CashierName>[];
    final cashier = CashierName(
      id: CashierListRepository.newLocalId(),
      name: name.trim(),
    );
    await replaceAll([...current, cashier]);
    final saved = state.value ?? const <CashierName>[];
    return saved.firstWhere(
      (c) => c.name == cashier.name,
      orElse: () => cashier,
    );
  }
}

final cashierListProvider =
    AsyncNotifierProvider<CashierListNotifier, List<CashierName>>(
      CashierListNotifier.new,
    );

/// Cashier on duty, persisted per establishment.
class CurrentCashierNotifier extends Notifier<CashierName?> {
  String? _key;

  @override
  CashierName? build() {
    final session = ref.watch(authSessionProvider);
    if (session == null) {
      _key = null;
      return null;
    }
    _key = 'cashier.current.${session.establishment.id}';
    final json = ref.read(localStorageProvider).getJson(_key!);
    if (json is Map<String, dynamic>) {
      try {
        return CashierName.fromJson(json);
      } on Object {
        return null;
      }
    }
    return null;
  }

  Future<void> select(CashierName cashier) async {
    final key = _key;
    if (key == null) return;
    await ref.read(localStorageProvider).setJson(key, cashier.toJson());
    state = cashier;
  }

  Future<void> clear() async {
    final key = _key;
    if (key != null) await ref.read(localStorageProvider).remove(key);
    state = null;
  }

  /// Follows renames and clears the selection when the cashier was removed.
  void reconcile(List<CashierName> list) {
    final current = state;
    if (current == null) return;
    final match = list.where(
      (c) => c.id == current.id || c.name == current.name,
    );
    if (match.isEmpty) {
      unawaited(clear());
    } else if (match.first != current) {
      unawaited(select(match.first));
    }
  }
}

final currentCashierProvider =
    NotifierProvider<CurrentCashierNotifier, CashierName?>(
      CurrentCashierNotifier.new,
    );
