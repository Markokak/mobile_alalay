import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/cashier_name.dart';
import 'establishment_repository.dart';

/// Cashier names for the signed-in establishment. The server list is the
/// source of truth; a local copy lets the picker work offline. Edits need a
/// connection and a PIN token (`X-Pin-Token`) from [pinUnlockProvider].
class CashierListRepository {
  CashierListRepository(this._api, this._storage);

  final ApiClient _api;
  final LocalStorageService _storage;

  static const _localIdPrefix = 'local-';

  String _path(String estId) =>
      '/establishments/${Uri.encodeComponent(estId)}/cashiers';
  String _listKey(String estId) => 'cashiers.list.$estId';

  List<CashierName> loadLocal(String estId) {
    final json = _storage.getJson(_listKey(estId));
    if (json is! List) return const [];
    return json
        .whereType<Map<String, dynamic>>()
        .map(CashierName.fromJson)
        .toList(growable: false);
  }

  /// Pulls the server list and stores it locally.
  /// Throws [ApiException] when the server cannot be reached.
  Future<List<CashierName>> fetch(String estId) async {
    final data = await _api.get<Map<String, dynamic>>(_path(estId));
    final list = (data['cashiers'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CashierName.fromJson)
        .toList(growable: false);
    await _storage.setJson(
      _listKey(estId),
      list.map((c) => c.toJson()).toList(),
    );
    return list;
  }

  Future<CashierName> create(String estId, String name, String pinToken) async {
    final data = await _api.post<Map<String, dynamic>>(
      _path(estId),
      body: {'name': name.trim()},
      headers: {'X-Pin-Token': pinToken},
    );
    return CashierName.fromJson(data['cashier'] as Map<String, dynamic>);
  }

  Future<void> rename(
    String estId,
    String cashierId,
    String name,
    String pinToken,
  ) => _api.patch<Map<String, dynamic>>(
    '${_path(estId)}/${Uri.encodeComponent(cashierId)}',
    body: {'name': name.trim()},
    headers: {'X-Pin-Token': pinToken},
  );

  Future<void> remove(String estId, String cashierId, String pinToken) =>
      _api.delete<void>(
        '${_path(estId)}/${Uri.encodeComponent(cashierId)}',
        headers: {'X-Pin-Token': pinToken},
      );

  /// Applies the editor's draft to the server: removals first (so a freed
  /// name can be reused), then renames, then additions. Returns the server
  /// list afterwards. If a step fails the list is reloaded and the error is
  /// rethrown, so the editor shows what was actually saved.
  Future<List<CashierName>> applyDraft(
    String estId, {
    required List<CashierName> original,
    required List<CashierName> draft,
    required String pinToken,
  }) async {
    final draftById = {for (final c in draft) c.id: c};
    try {
      for (final c in original) {
        if (!draftById.containsKey(c.id)) await remove(estId, c.id, pinToken);
      }
      for (final c in original) {
        final edited = draftById[c.id];
        if (edited != null && edited.name != c.name) {
          await rename(estId, c.id, edited.name, pinToken);
        }
      }
      for (final c in draft) {
        if (isLocalId(c.id)) await create(estId, c.name, pinToken);
      }
    } on ApiException {
      try {
        await fetch(estId);
      } on ApiException {
        // Keep the original error.
      }
      rethrow;
    }
    return fetch(estId);
  }

  /// Draft ids for cashiers not yet on the server.
  static String newLocalId() {
    final r = Random.secure();
    return '$_localIdPrefix${List.generate(12, (_) => r.nextInt(16).toRadixString(16)).join()}';
  }

  static bool isLocalId(String id) => id.startsWith(_localIdPrefix);
}

final cashierListRepositoryProvider = Provider<CashierListRepository>(
  (ref) => CashierListRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
  ),
);

/// Thrown when a cashier-list edit is attempted without an active PIN token.
class PinRequiredException implements Exception {
  const PinRequiredException();

  String get userMessage => 'Enter the establishment PIN again.';
}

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
        return await repo.fetch(estId);
      } on ApiException {
        return const [];
      }
    }
    unawaited(_refreshInBackground(estId));
    return local;
  }

  Future<void> _refreshInBackground(String estId) async {
    try {
      final remote = await ref.read(cashierListRepositoryProvider).fetch(estId);
      if (ref.mounted) {
        state = AsyncData(remote);
        ref.read(currentCashierProvider.notifier).reconcile(remote);
      }
    } on ApiException {
      // Offline: keep the local list.
    }
  }

  String _pinToken() {
    final token = ref.read(pinUnlockProvider.notifier).activeToken;
    if (token == null) throw const PinRequiredException();
    return token;
  }

  /// Saves the editor's draft on the server. Keeps the on-duty selection
  /// consistent with the result.
  Future<void> applyDraft(List<CashierName> draft) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    final repo = ref.read(cashierListRepositoryProvider);
    final estId = session.establishment.id;
    try {
      final saved = await repo.applyDraft(
        estId,
        original: state.value ?? const [],
        draft: draft,
        pinToken: _pinToken(),
      );
      _setList(saved);
    } on ApiException {
      _setList(repo.loadLocal(estId));
      rethrow;
    }
  }

  /// Adds one cashier (used by the picker when the list is empty).
  Future<CashierName> add(String name) async {
    final session = ref.read(authSessionProvider);
    if (session == null) throw StateError('Not signed in.');
    final repo = ref.read(cashierListRepositoryProvider);
    final estId = session.establishment.id;
    final created = await repo.create(estId, name, _pinToken());
    try {
      _setList(await repo.fetch(estId));
    } on ApiException {
      _setList([...?state.value, created]);
    }
    return created;
  }

  void _setList(List<CashierName> list) {
    if (!ref.mounted) return;
    state = AsyncData(list);
    ref.read(currentCashierProvider.notifier).reconcile(list);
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
