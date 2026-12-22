import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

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

class TransactionRepository {
  TransactionRepository(this._api, this._storage, this._pendingSaves);

  final ApiClient _api;
  final LocalStorageService _storage;
  final PendingSaveStore _pendingSaves;

  /// Largest page the server allows for `GET /transactions`.
  static const _pageLimit = 200;

  /// Stops paging after this many pages (2,000 records).
  static const _maxPages = 10;

  String _cacheKey(String estId) => 'transactions.cache.$estId';
  String _cachedAtKey(String estId) => 'transactions.cachedAt.$estId';
  String _pendingImagesKey(String estId) => 'transactions.pendingImages.$estId';

  /// Records a transaction with `POST /transactions`, then uploads the
  /// receipt photo with `PUT /transactions/:reference/receipt-image`.
  ///
  /// Needs a connection: nothing is sent in the background. The save is
  /// kept on the phone (without the ID number) until the server answers.
  /// When no answer comes, the cashier taps Save again, or checks the card
  /// again and finishes the kept save; the same
  /// [NewTransaction.clientRequestId] keeps the receipt from being recorded
  /// twice. A failed photo upload does not undo the save; the photo is kept
  /// on the device and retried on the next refresh.
  Future<SavedTransaction> create(NewTransaction draft) async {
    // Before sending, so it is kept even when the app is closed meanwhile.
    await _guarded(() => _pendingSaves.keep(draft));
    DiscountTransaction saved;
    final BnpcWeek? bnpcWeek;
    try {
      final data = await _api.post<Map<String, dynamic>>(
        '/transactions',
        body: draft.toRequestJson(),
      );
      saved = _sanitize(
        DiscountTransaction.fromJson(
          data['transaction'] as Map<String, dynamic>,
        ),
      );
      bnpcWeek = data['bnpcWeek'] is Map<String, dynamic>
          ? BnpcWeek.fromJson(data['bnpcWeek'] as Map<String, dynamic>)
          : null;
    } on Object catch (e) {
      await _guarded(
        () => e is ApiException && _refusedCodes.contains(e.code)
            ? _forget(draft)
            : _pendingSaves.keepPhoto(draft),
      );
      rethrow;
    }

    // True only when the photo is kept on the phone for a later upload.
    var photoQueued = false;
    final imagePath = AppConfig.storeReceiptImage
        ? draft.receiptImagePath
        : null;
    if (imagePath != null && File(imagePath).existsSync()) {
      final local = await _keepLocalCopy(imagePath, saved.reference);
      final uploadFrom = local ?? imagePath;
      try {
        await _uploadImage(saved.reference, uploadFrom);
      } on ApiException catch (e) {
        if (local != null && e.code != 'IMAGES_DISABLED') {
          await _setPendingImage(draft.establishmentId, saved.reference, local);
          photoQueued = true;
        }
      } on FileSystemException {
        // The photo could not be read. The record is already saved, so the
        // save still succeeds; the photo is reported as not uploaded.
      }
      if (local != null) saved = saved.copyWith(receiptImagePath: local);
    }

    await _upsertCache(draft.establishmentId, saved);
    await _guarded(() => _forget(draft));
    return SavedTransaction(
      saved,
      bnpcWeek: bnpcWeek,
      photoPending: photoQueued,
    );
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
    'UNKNOWN_CASHIER',
    'DUPLICATE_RECEIPT',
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

  Future<void> _uploadImage(String reference, String path) async {
    final isPng = path.toLowerCase().endsWith('.png');
    final form = FormData.fromMap({
      'image': await MultipartFile.fromFile(
        path,
        filename: '$reference.${isPng ? 'png' : 'jpg'}',
        contentType: DioMediaType('image', isPng ? 'png' : 'jpeg'),
      ),
    });
    await _api.putMultipart<Map<String, dynamic>>(
      '/transactions/${Uri.encodeComponent(reference)}/receipt-image',
      form,
    );
  }

  Map<String, String> _pendingImages(String estId) {
    final json = _storage.getJson(_pendingImagesKey(estId));
    if (json is! Map) return {};
    return {
      for (final e in json.entries)
        if (e.value is String) e.key.toString(): e.value as String,
    };
  }

  Future<void> _setPendingImage(String estId, String reference, String? path) {
    final pending = _pendingImages(estId);
    if (path == null) {
      pending.remove(reference);
    } else {
      pending[reference] = path;
    }
    return pending.isEmpty
        ? _storage.remove(_pendingImagesKey(estId))
        : _storage.setJson(_pendingImagesKey(estId), pending);
  }

  /// Retries photo uploads that failed at save time. Stops at the first
  /// connection problem.
  Future<void> _retryPendingImages(String estId) async {
    for (final entry in _pendingImages(estId).entries) {
      if (!File(entry.value).existsSync()) {
        await _setPendingImage(estId, entry.key, null);
        continue;
      }
      try {
        await _uploadImage(entry.key, entry.value);
        await _setPendingImage(estId, entry.key, null);
      } on ApiException catch (e) {
        if (e.isConnectivity) return;
        // Rejected for good (not found, images disabled, bad file).
        if (e.type != ApiErrorType.server) {
          await _setPendingImage(estId, entry.key, null);
        }
      }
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
      await _retryPendingImages(estId);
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
      final merged = _mergeLocalImages(estId, items)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      await _writeCache(estId, merged);
      await _storage.setString(
        _cachedAtKey(estId),
        DateTime.now().toUtc().toIso8601String(),
      );
      return TransactionPage(merged, fromCache: false);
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
      final local = readCache(estId)
          .where((t) => t.reference == reference)
          .firstOrNull;
      final withImage = _isLocalFile(local?.receiptImagePath)
          ? tx.copyWith(receiptImagePath: local!.receiptImagePath)
          : tx;
      await _upsertCache(estId, withImage);
      return withImage;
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

  /// Server records carry no local photo path; keep the one saved here.
  List<DiscountTransaction> _mergeLocalImages(
    String estId,
    List<DiscountTransaction> remote,
  ) {
    final local = {
      for (final t in readCache(estId))
        if (_isLocalFile(t.receiptImagePath)) t.reference: t.receiptImagePath!,
    };
    return [
      for (final t in remote)
        local.containsKey(t.reference)
            ? t.copyWith(receiptImagePath: local[t.reference])
            : t,
    ];
  }

  /// Guarantees no unmasked ID reaches the cache or the screen, whatever
  /// the server sends.
  DiscountTransaction _sanitize(DiscountTransaction t) {
    if (t.cardholderId.contains('*')) return t;
    return t.copyWith(cardholderId: IdMasker.mask(t.cardholderId));
  }

  /// A photo kept on this phone, not one the server serves.
  static bool _isLocalFile(String? path) =>
      path != null &&
      path.isNotEmpty &&
      !DiscountTransaction.isServerImagePath(path);

  Future<String?> _keepLocalCopy(String sourcePath, String reference) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final receipts = Directory('${dir.path}/receipts');
      if (!receipts.existsSync()) await receipts.create(recursive: true);
      final safeRef = reference.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '_');
      final copy = await File(sourcePath).copy('${receipts.path}/$safeRef.jpg');
      return copy.path;
    } on Exception {
      // No storage folder or no space: upload from the camera file instead.
      return null;
    }
  }
}

/// Result of a save: the stored record plus the cardholder's BNPC week as
/// computed by the server after this transaction.
class SavedTransaction {
  const SavedTransaction(
    this.transaction, {
    this.bnpcWeek,
    this.photoPending = false,
  });

  final DiscountTransaction transaction;
  final BnpcWeek? bnpcWeek;

  /// True when the photo could not be uploaded yet; it is kept on the device
  /// and retried on the next history refresh.
  final bool photoPending;
}

/// `bnpcWeek` from the server, in centavos.
class BnpcWeek {
  const BnpcWeek({
    required this.usedCentavos,
    required this.capCentavos,
    required this.remainingCentavos,
  });

  final int usedCentavos;
  final int capCentavos;
  final int remainingCentavos;

  factory BnpcWeek.fromJson(Map<String, dynamic> json) => BnpcWeek(
    usedCentavos: (json['usedCentavos'] as num?)?.toInt() ?? 0,
    capCentavos: (json['capCentavos'] as num?)?.toInt() ?? 0,
    remainingCentavos: (json['remainingCentavos'] as num?)?.toInt() ?? 0,
  );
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

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(
    ref.watch(apiClientProvider),
    ref.watch(localStorageProvider),
    ref.watch(pendingSaveStoreProvider),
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
