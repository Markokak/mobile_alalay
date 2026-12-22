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
import '../../receipt/domain/ocr_result.dart';
import '../../verify/domain/cardholder.dart';
import '../domain/discount_transaction.dart';

/// Values for a new transaction. Holds the raw ID number in memory only for
/// the duration of the save request.
class NewTransaction {
  const NewTransaction({
    required this.cardholder,
    required this.establishmentId,
    required this.cashierName,
    required this.totalCentavos,
    required this.discountCentavos,
    required this.discountType,
    required this.itemCategories,
    required this.receiptStatus,
    required this.cashierCorrected,
    required this.clientRequestId,
    this.receiptNumber,
    this.receiptImagePath,
  });

  final Cardholder cardholder;
  final String establishmentId;
  final String cashierName;
  final int totalCentavos;
  final int discountCentavos;
  final DiscountType discountType;
  final List<ItemCategory> itemCategories;
  final ReceiptStatus receiptStatus;
  final bool cashierCorrected;
  final String? receiptNumber;

  /// One per receipt (a UUID). The same value is sent again when the
  /// cashier retries after a lost connection; the server then answers with
  /// the record it already saved instead of saving a second one.
  final String clientRequestId;

  /// Uploaded after the save only when [AppConfig.storeReceiptImage] is true.
  final String? receiptImagePath;

  /// Body of `POST /transactions`. The server re-checks the card, sets the
  /// reference, card type and flags, and can only raise `needsReview`.
  /// `totalCentavos` is the purchase amount before the discount.
  Map<String, dynamic> toRequestJson() => {
    'idNumber': cardholder.idNumber,
    'cashierName': cashierName,
    'totalCentavos': totalCentavos,
    'discountCentavos': discountCentavos,
    'discountType': discountType.toJson(),
    'itemCategories': itemCategories.map((c) => c.toJson()).toList(),
    'receiptStatus': receiptStatus.toJson(),
    'cashierCorrected': cashierCorrected,
    'receiptNumber': ?receiptNumber,
    'clientRequestId': clientRequestId,
  };
}

class TransactionRepository {
  TransactionRepository(this._api, this._storage);

  final ApiClient _api;
  final LocalStorageService _storage;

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
  /// Needs a connection: nothing is queued on the device, so the raw ID
  /// number is never stored locally. When the connection drops, the cashier
  /// taps Save again; the same [NewTransaction.clientRequestId] keeps the
  /// receipt from being recorded twice. A failed photo upload does not undo
  /// the save; the photo is kept on the device and retried on the next
  /// refresh.
  Future<SavedTransaction> create(NewTransaction draft) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/transactions',
      body: draft.toRequestJson(),
    );
    var saved = _sanitize(
      DiscountTransaction.fromJson(data['transaction'] as Map<String, dynamic>),
    );
    final bnpcWeek = data['bnpcWeek'] is Map<String, dynamic>
        ? BnpcWeek.fromJson(data['bnpcWeek'] as Map<String, dynamic>)
        : null;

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
    return SavedTransaction(
      saved,
      bnpcWeek: bnpcWeek,
      photoPending: photoQueued,
    );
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
  /// Falls back to the cache when offline.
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
      return TransactionPage(
        readCache(estId),
        fromCache: true,
        error: e,
        savedAt: _cachedAt(estId),
      );
    } on TypeError {
      // Unexpected response shape.
      return TransactionPage(
        readCache(estId),
        fromCache: true,
        error: const ApiException(ApiErrorType.server),
        savedAt: _cachedAt(estId),
      );
    }
  }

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
    } on ApiException {
      return readCache(estId)
          .where((t) => t.reference == reference)
          .firstOrNull;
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
    final page = await ref
        .read(transactionRepositoryProvider)
        .fetchRecent(session.establishment.id);
    if (ref.mounted) state = AsyncData(page);
  }

  /// Shows a just-saved transaction at once, before the next refresh.
  void addLocal(DiscountTransaction tx) {
    final current = state.value;
    final items = [
      tx,
      ...?current?.items.where((t) => t.reference != tx.reference),
    ];
    state = AsyncData(
      TransactionPage(
        items,
        fromCache: current?.fromCache ?? false,
        error: current?.error,
        savedAt: current?.savedAt,
      ),
    );
  }
}

final transactionsProvider =
    AsyncNotifierProvider<TransactionsNotifier, TransactionPage>(
      TransactionsNotifier.new,
    );
