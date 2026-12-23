import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/id_masker.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/discount_transaction.dart';
import '../domain/new_transaction.dart';
import 'pending_save_store.dart';

/// Reads a receipt photo from this phone. Null when the file is gone.
typedef PhotoReader = Future<Uint8List?> Function(String path);

class TransactionRepository {
  TransactionRepository(
    this._api,
    this._storage,
    this._pendingSaves,
    this._readPhoto,
  );

  final ApiClient _api;
  final LocalStorageService _storage;
  final PendingSaveStore _pendingSaves;
  final PhotoReader _readPhoto;

  /// Largest page the server allows for `GET /transactions`.
  static const _pageLimit = 200;

  /// Stops paging after this many pages (2,000 records).
  static const _maxPages = 10;

  String _cacheKey(String estId) => 'transactions.cache.$estId';
  String _cachedAtKey(String estId) => 'transactions.cachedAt.$estId';

  /// Records a transaction with `POST /transactions`: the values and the
  /// receipt photo in one request, so no record is ever without its photo.
  ///
  /// Needs a connection: nothing is sent in the background. The save is
  /// kept on the phone (without the ID number) until the server answers.
  /// When no answer comes, the cashier taps Save again, or checks the card
  /// again and finishes the kept save; the same
  /// [NewTransaction.clientRequestId] keeps the receipt from being recorded
  /// twice.
  Future<DiscountTransaction> create(NewTransaction draft) async {
    // Before sending, so it is kept even when the app is closed meanwhile.
    await _guarded(() => _pendingSaves.keep(draft));
    final DiscountTransaction saved;
    try {
      final path = draft.receiptImagePath;
      final photo = path == null ? null : await _readPhoto(path);
      final data = await _api.post<Map<String, dynamic>>(
        '/transactions',
        body: FormData.fromMap({
          'data': jsonEncode(draft.toRequestJson()),
          // Without its photo the server only looks for a record it already
          // has for this save; it never makes a new one.
          if (photo != null)
            'image': MultipartFile.fromBytes(
              photo,
              filename: 'receipt.jpg',
              contentType: DioMediaType('image', 'jpeg'),
            ),
        }),
      );
      saved = _sanitize(
        DiscountTransaction.fromJson(
          data['transaction'] as Map<String, dynamic>,
        ),
      );
    } on Object catch (e) {
      await _guarded(
        () => e is ApiException && _refusedCodes.contains(e.code)
            ? _forget(draft)
            : _pendingSaves.keepPhoto(draft),
      );
      rethrow;
    }
    await _upsertCache(draft.establishmentId, saved);
    await _guarded(() => _forget(draft));
    return saved;
  }

  Future<void> _forget(NewTransaction draft) =>
      _pendingSaves.remove(draft.establishmentId, draft.clientRequestId);

  /// Answers of `POST /transactions` that prove nothing was saved. The
  /// server gives them only after looking for the `clientRequestId`, so an
  /// earlier try was not recorded either. Anything else (no answer, a server
  /// error, an ended session) leaves the save unconfirmed.
  static const _refusedCodes = {
    'CARD_EXPIRED',
    'CARD_NOT_VALID',
    'DUPLICATE_RECEIPT',
    'IMAGE_REQUIRED',
  };

  /// Trouble with the kept copy (keystore, storage space) must never stop a
  /// save or hide its result.
  static Future<void> _guarded(Future<void> Function() action) async {
    try {
      await action();
    } on Exception {
      // Tapping Save again still sends the same clientRequestId.
    }
  }

  /// Fetches the establishment's recent history and refreshes the cache.
  /// Falls back to the cache when offline. Throws the [ApiException] when
  /// this phone has no copy yet, so the screens say that the list could not
  /// be loaded instead of showing a store without transactions.
  Future<TransactionPage> fetchRecent(String estId) async {
    // Whole Manila days, as the server reads `YYYY-MM-DD`.
    final today = ManilaTime.day(DateTime.now());
    final from = DateTime.utc(
      today.year,
      today.month,
      today.day - AppConfig.historyWindowDays,
    );
    try {
      final items = <DiscountTransaction>[];
      for (var page = 1; page <= _maxPages; page++) {
        final data = await _api.get<Map<String, dynamic>>(
          '/transactions',
          query: {
            'from': ManilaTime.queryDate(from),
            'page': page,
            'limit': _pageLimit,
          },
        );
        final batch = (data['items'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(DiscountTransaction.fromJson)
            .map(_sanitize)
            .where((t) => t.establishmentId == estId)
            .toList();
        items.addAll(batch);
        final total = (data['total'] as num?)?.toInt() ?? 0;
        if (batch.length < _pageLimit || page * _pageLimit >= total) break;
      }
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      await _writeCache(estId, items);
      await _storage.setString(
        _cachedAtKey(estId),
        DateTime.now().toUtc().toIso8601String(),
      );
      return TransactionPage(items, fromCache: false);
    } on ApiException catch (e) {
      return _savedPage(estId, e);
    } on TypeError {
      // Unexpected response shape.
      return _savedPage(estId, const ApiException(ApiErrorType.server));
    }
  }

  /// The copy on this phone, shown because of [error].
  TransactionPage _savedPage(String estId, ApiException error) {
    final items = readCache(estId);
    final savedAt = _cachedAt(estId);
    if (items.isEmpty && savedAt == null) throw error;
    return TransactionPage(
      items,
      fromCache: true,
      error: error,
      savedAt: savedAt,
    );
  }

  /// One record, or the copy on this phone when the server cannot be
  /// reached. Null when the server does not have it; throws the
  /// [ApiException] when that is not known.
  Future<DiscountTransaction?> fetchOne(String estId, String reference) async {
    try {
      final data = await _api.get<Map<String, dynamic>>(
        '/transactions/${Uri.encodeComponent(reference)}',
      );
      final tx = _sanitize(
        DiscountTransaction.fromJson(
          data['transaction'] as Map<String, dynamic>,
        ),
      );
      if (tx.establishmentId != estId) return null;
      await _upsertCache(estId, tx);
      return tx;
    } on ApiException catch (e) {
      final saved = readCache(estId)
          .where((t) => t.reference == reference)
          .firstOrNull;
      if (saved == null && e.type != ApiErrorType.notFound) rethrow;
      return saved;
    }
  }

  // --- cache ------------------------------------------------------------------

  DateTime? _cachedAt(String estId) =>
      DateTime.tryParse(_storage.getString(_cachedAtKey(estId)) ?? '');

  List<DiscountTransaction> readCache(String estId) {
    final json = _storage.getJson(_cacheKey(estId));
    if (json is! List) return const [];
    final out = <DiscountTransaction>[];
    for (final item in json.whereType<Map<String, dynamic>>()) {
      try {
        out.add(DiscountTransaction.fromJson(item));
      } on Object {
        // Skip corrupt entries.
      }
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  Future<void> _writeCache(String estId, List<DiscountTransaction> items) {
    final cutoff = DateTime.now().subtract(
      const Duration(days: AppConfig.historyWindowDays),
    );
    final kept = items.where((t) => t.createdAt.isAfter(cutoff)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _storage.setJson(
      _cacheKey(estId),
      kept.map((t) => t.toJson()).toList(),
    );
  }

  Future<void> _upsertCache(String estId, DiscountTransaction tx) {
    final items = readCache(
      estId,
    ).where((t) => t.reference != tx.reference).toList()..add(tx);
    return _writeCache(estId, items);
  }

  /// Guarantees no unmasked ID reaches the cache or the screen, whatever
  /// the server sends.
  DiscountTransaction _sanitize(DiscountTransaction t) {
    if (t.cardholderId.contains('*')) return t;
    return t.withCardholderId(IdMasker.mask(t.cardholderId));
  }
}

class TransactionPage {
  const TransactionPage(
    this.items, {
    required this.fromCache,
    this.error,
    this.savedAt,
  });
  final List<DiscountTransaction> items;
  final bool fromCache;

  /// Why the list could not be refreshed (the saved copy is shown).
  final ApiException? error;

  /// When the saved copy was last refreshed.
  final DateTime? savedAt;
}

/// Overridable in tests.
final photoReaderProvider = Provider<PhotoReader>(
  (ref) => (path) async {
    final file = File(path);
    try {
      return await file.exists() ? await file.readAsBytes() : null;
    } on FileSystemException {
      return null;
    }
  },
);

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
    ref.watch(pendingSaveStoreProvider),
    ref.watch(photoReaderProvider),
  ),
);

/// Recent transactions for the signed-in establishment.
class TransactionsNotifier extends AsyncNotifier<TransactionPage> {
  @override
  Future<TransactionPage> build() async {
    final session = ref.watch(authSessionProvider);
    if (session == null) {
      return const TransactionPage([], fromCache: false);
    }
    return ref
        .read(transactionRepositoryProvider)
        .fetchRecent(session.establishment.id);
  }

  Future<void> refresh() async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    final page = await AsyncValue.guard(
      () => ref
          .read(transactionRepositoryProvider)
          .fetchRecent(session.establishment.id),
    );
    if (ref.mounted) state = page;
  }

  /// Shows a just-saved transaction at once, before the next refresh.
  void addLocal(DiscountTransaction tx) {
    final current = state.value;
    if (current == null) {
      // The list never loaded. Load it now: the new record alone would look
      // like the whole day.
      ref.invalidateSelf();
      return;
    }
    state = AsyncData(
      TransactionPage(
        [tx, ...current.items.where((t) => t.reference != tx.reference)],
        fromCache: current.fromCache,
        error: current.error,
        savedAt: current.savedAt,
      ),
    );
  }
}

final transactionsProvider =
    AsyncNotifierProvider<TransactionsNotifier, TransactionPage>(
      TransactionsNotifier.new,
    );
