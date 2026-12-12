import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/id_masker.dart';
import '../../auth/data/auth_repository.dart';
import '../../receipt/domain/ocr_result.dart';
import '../../verify/domain/cardholder.dart';
import '../domain/discount_transaction.dart';

/// Values for a new transaction. Holds the raw ID number in memory only for
/// the duration of the save request.
class NewTransaction {
  const NewTransaction({
    required this.clientReference,
    required this.cardholder,
    required this.establishmentId,
    required this.cashierName,
    required this.totalCentavos,
    required this.discountCentavos,
    required this.discountType,
    required this.itemCategories,
    required this.receiptStatus,
    required this.cashierCorrected,
    required this.flags,
    this.receiptNumber,
    this.receiptImagePath,
  });

  final String clientReference;
  final Cardholder cardholder;
  final String establishmentId;
  final String cashierName;
  final int totalCentavos;
  final int discountCentavos;
  final DiscountType discountType;
  final List<ItemCategory> itemCategories;
  final ReceiptStatus receiptStatus;
  final bool cashierCorrected;
  final List<String> flags;
  final String? receiptNumber;

  /// Sent only when [AppConfig.storeReceiptImage] is true.
  final String? receiptImagePath;

  Map<String, dynamic> toRequestJson() => {
    'clientReference': clientReference,
    'cardholderId': cardholder.idNumber,
    'cardType': cardholder.cardType.toJson(),
    'cashierName': cashierName,
    'totalCentavos': totalCentavos,
    'discountCentavos': discountCentavos,
    'discountType': discountType.toJson(),
    'itemCategories': itemCategories.map((c) => c.toJson()).toList(),
    'receiptStatus': receiptStatus.toJson(),
    'cashierCorrected': cashierCorrected,
    'flags': flags,
    'receiptNumber': ?receiptNumber,
  };
}

class TransactionRepository {
  TransactionRepository(this._api, this._storage);

  final ApiClient _api;
  final LocalStorageService _storage;

  String _cacheKey(String estId) => 'transactions.cache.$estId';

  /// Records a transaction. Needs a connection: nothing is queued on the
  /// device, so the raw ID number is never stored locally.
  Future<DiscountTransaction> create(NewTransaction draft) async {
    final Map<String, dynamic> data;
    final imagePath = AppConfig.storeReceiptImage
        ? draft.receiptImagePath
        : null;

    if (imagePath != null && File(imagePath).existsSync()) {
      final form = FormData.fromMap({
        ...draft.toRequestJson().map(
          (k, v) => MapEntry(k, v is List ? v.join(',') : v.toString()),
        ),
        'receipt': await MultipartFile.fromFile(
          imagePath,
          filename: '${draft.clientReference}.jpg',
        ),
      });
      data = await _api.postMultipart<Map<String, dynamic>>(
        '/transactions',
        form,
      );
    } else {
      data = await _api.post<Map<String, dynamic>>(
        '/transactions',
        body: draft.toRequestJson(),
      );
    }

    var saved = _fromServer(data, draft);
    if (imagePath != null) {
      final local = await _keepLocalCopy(imagePath, saved.reference);
      saved = saved.copyWith(receiptImagePath: local ?? saved.receiptImagePath);
    }
    await _upsertCache(draft.establishmentId, saved);
    return saved;
  }

  /// Builds the stored record from the server answer, falling back to the
  /// draft for fields the server leaves out. The ID is always stored masked.
  DiscountTransaction _fromServer(
    Map<String, dynamic> data,
    NewTransaction draft,
  ) {
    final createdAt = data['createdAt'] is String
        ? DateTime.parse(data['createdAt'] as String).toLocal()
        : DateTime.now();
    return DiscountTransaction(
      reference: (data['reference'] as String?) ?? draft.clientReference,
      cardholderId: IdMasker.mask(draft.cardholder.idNumber),
      cardType: draft.cardholder.cardType,
      establishmentId: draft.establishmentId,
      cashierName: draft.cashierName,
      createdAt: createdAt,
      totalCentavos: draft.totalCentavos,
      discountCentavos: draft.discountCentavos,
      discountType: draft.discountType,
      itemCategories: draft.itemCategories,
      receiptStatus: data['receiptStatus'] != null
          ? ReceiptStatus.fromJson(data['receiptStatus'])
          : draft.receiptStatus,
      cashierCorrected: draft.cashierCorrected,
      flags: draft.flags,
      cardholderName: draft.cardholder.displayName,
      receiptImagePath:
          (data['receiptImageUrl'] ?? data['receiptImagePath']) as String?,
    );
  }

  /// Fetches the establishment's recent history and refreshes the cache.
  /// Falls back to the cache when offline.
  Future<TransactionPage> fetchRecent(String estId) async {
    final from = AppDates.startOfDay(DateTime.now())
        .subtract(const Duration(days: AppConfig.historyWindowDays));
    try {
      final data = await _api.get<Map<String, dynamic>>(
        '/transactions',
        query: {'from': from.toUtc().toIso8601String()},
      );
      final items = (data['items'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DiscountTransaction.fromJson)
          .map(_sanitize)
          .where((t) => t.establishmentId == estId)
          .toList();
      final merged = _mergeLocalImages(estId, items);
      await _writeCache(estId, merged);
      return TransactionPage(merged, fromCache: false);
    } on ApiException catch (e) {
      final cached = readCache(estId);
      return TransactionPage(cached, fromCache: true, error: e);
    }
  }

  Future<DiscountTransaction?> fetchOne(String estId, String reference) async {
    try {
      final data = await _api.get<Map<String, dynamic>>(
        '/transactions/${Uri.encodeComponent(reference)}',
      );
      final tx = _sanitize(DiscountTransaction.fromJson(data));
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

  /// True when this establishment already recorded [receiptNumber].
  Future<bool> isDuplicateReceipt(String receiptNumber) async {
    final data = await _api.get<Map<String, dynamic>>(
      '/transactions/receipt-check',
      query: {'receiptNumber': receiptNumber},
    );
    return data['exists'] == true;
  }

  /// Same-day correction, behind [AppConfig.allowSameDayCorrection].
  Future<DiscountTransaction> correct(
    DiscountTransaction tx, {
    required int totalCentavos,
    required int discountCentavos,
  }) async {
    if (!AppConfig.allowSameDayCorrection) {
      throw StateError('Same-day correction is turned off.');
    }
    await _api.patch<Map<String, dynamic>>(
      '/transactions/${Uri.encodeComponent(tx.reference)}',
      body: {
        'totalCentavos': totalCentavos,
        'discountCentavos': discountCentavos,
      },
    );
    final updated = tx.copyWith(
      totalCentavos: totalCentavos,
      discountCentavos: discountCentavos,
      cashierCorrected: true,
    );
    await _upsertCache(tx.establishmentId, updated);
    return updated;
  }

  // --- cache ------------------------------------------------------------------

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

  /// Guarantees no unmasked ID reaches the cache, whatever the server sends.
  DiscountTransaction _sanitize(DiscountTransaction t) {
    if (t.cardholderId.contains('*')) return t;
    return DiscountTransaction(
      reference: t.reference,
      cardholderId: IdMasker.mask(t.cardholderId),
      cardType: t.cardType,
      establishmentId: t.establishmentId,
      cashierName: t.cashierName,
      createdAt: t.createdAt,
      totalCentavos: t.totalCentavos,
      discountCentavos: t.discountCentavos,
      discountType: t.discountType,
      itemCategories: t.itemCategories,
      receiptStatus: t.receiptStatus,
      cashierCorrected: t.cashierCorrected,
      flags: t.flags,
      cardholderName: t.cardholderName,
      receiptImagePath: t.receiptImagePath,
    );
  }

  static bool _isLocalFile(String? path) =>
      path != null && path.isNotEmpty && !path.startsWith('http');

  Future<String?> _keepLocalCopy(String sourcePath, String reference) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final receipts = Directory('${dir.path}/receipts');
      if (!receipts.existsSync()) await receipts.create(recursive: true);
      final safeRef = reference.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '_');
      final copy = await File(sourcePath).copy('${receipts.path}/$safeRef.jpg');
      return copy.path;
    } on FileSystemException {
      return null;
    }
  }
}

class TransactionPage {
  const TransactionPage(this.items, {required this.fromCache, this.error});
  final List<DiscountTransaction> items;
  final bool fromCache;
  final ApiException? error;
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
      TransactionPage(items, fromCache: current?.fromCache ?? false),
    );
  }

  void replaceLocal(DiscountTransaction tx) => addLocal(tx);
}

final transactionsProvider =
    AsyncNotifierProvider<TransactionsNotifier, TransactionPage>(
      TransactionsNotifier.new,
    );
