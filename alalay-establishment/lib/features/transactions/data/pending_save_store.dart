import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/local_storage_service.dart';
import '../../../core/utils/clock.dart';
import '../../auth/data/auth_repository.dart';
import '../../verify/domain/verification_result.dart';
import '../domain/new_transaction.dart';
import '../domain/pending_save.dart';

/// Saves the server has not confirmed yet, kept on the phone per store.
///
/// The ID number is never written. Each entry has a fingerprint of it
/// instead: HMAC-SHA256 with a random key that stays in the platform
/// keystore, so the entry cannot be turned back into a card number.
///
/// Entries stay after signing out (a session can end while a save is
/// waiting) and are offered again only to the same store.
class PendingSaveStore {
  PendingSaveStore(this._storage, {this._now = DateTime.now});

  final LocalStorageService _storage;
  final DateTime Function() _now;

  static const _secretKey = 'pendingSaves.cardKey';

  String _listKey(String estId) => 'transactions.pendingSaves.$estId';

  /// Keeps [draft] until the server confirms or refuses it. Saving the same
  /// receipt again replaces its entry and keeps the time of the first try.
  Future<void> keep(NewTransaction draft) async {
    final cardKey = await _fingerprint(draft.cardholder.idNumber);
    final earlier = _find(draft.establishmentId, draft.clientRequestId);
    final samePhoto =
        earlier != null && earlier.photoPath == draft.receiptImagePath;
    if (earlier != null && !samePhoto) await _deletePhotoCopy(earlier);
    await _write(
      PendingSave.fromDraft(
        draft,
        cardKey: cardKey,
        startedAt: earlier?.startedAt ?? _now(),
      ).copyWith(photoCopied: samePhoto && earlier.photoCopied),
    );
  }

  /// Copies the receipt photo of a save that got no answer to app storage:
  /// the camera's temporary file is deleted when the cashier moves on.
  Future<void> keepPhoto(NewTransaction draft) async {
    final save = _find(draft.establishmentId, draft.clientRequestId);
    final path = save?.photoPath;
    if (save == null || path == null || save.photoCopied) return;
    if (!File(path).existsSync()) return;
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/pending_receipts');
    if (!folder.existsSync()) await folder.create(recursive: true);
    final copy = await File(path)
        .copy('${folder.path}/${save.clientRequestId}.jpg');
    await _write(save.copyWith(photoPath: copy.path, photoCopied: true));
  }

  /// The unconfirmed save of the card with [idNumber], if there is one.
  Future<PendingSave?> findForCard(String estId, String idNumber) async {
    final saves = readAll(estId);
    if (saves.isEmpty) return null;
    final cardKey = await _fingerprint(idNumber);
    return saves.where((s) => s.cardKey == cardKey).firstOrNull;
  }

  Future<void> remove(String estId, String clientRequestId) async {
    final save = _find(estId, clientRequestId);
    if (save == null) return;
    await _writeAll(estId, [
      for (final s in readAll(estId))
        if (s.clientRequestId != clientRequestId) s,
    ]);
    await _deletePhotoCopy(save);
  }

  /// Oldest first.
  List<PendingSave> readAll(String estId) {
    final json = _storage.getJson(_listKey(estId));
    if (json is! List) return const [];
    final out = <PendingSave>[];
    for (final item in json.whereType<Map<String, dynamic>>()) {
      try {
        out.add(PendingSave.fromJson(item));
      } on Object {
        // Skip damaged entries.
      }
    }
    return out;
  }

  PendingSave? _find(String estId, String clientRequestId) =>
      readAll(estId)
          .where((s) => s.clientRequestId == clientRequestId)
          .firstOrNull;

  Future<void> _write(PendingSave save) => _writeAll(save.establishmentId, [
    for (final s in readAll(save.establishmentId))
      if (s.clientRequestId != save.clientRequestId) s,
    save,
  ]);

  Future<void> _writeAll(String estId, List<PendingSave> saves) => saves.isEmpty
      ? _storage.remove(_listKey(estId))
      : _storage.setJson(
          _listKey(estId),
          saves.map((s) => s.toJson()).toList(),
        );

  Future<void> _deletePhotoCopy(PendingSave save) async {
    final path = save.photoPath;
    if (!save.photoCopied || path == null) return;
    try {
      final file = File(path);
      if (file.existsSync()) await file.delete();
    } on FileSystemException {
      // The entry is gone either way.
    }
  }

  Future<String> _fingerprint(String idNumber) async {
    var secret = await _storage.readSecret(_secretKey);
    if (secret == null) {
      final random = Random.secure();
      secret = base64Encode(List.generate(32, (_) => random.nextInt(256)));
      await _storage.writeSecret(_secretKey, secret);
    }
    return Hmac(
      sha256,
      base64Decode(secret),
    ).convert(utf8.encode(idNumber.trim().toUpperCase())).toString();
  }
}

final pendingSaveStoreProvider = Provider<PendingSaveStore>(
  (ref) => PendingSaveStore(
    ref.watch(localStorageProvider),
    now: ref.watch(clockProvider),
  ),
);

/// The unconfirmed save of a card that was just checked, to be finished
/// before a new receipt is started. One look-up per card check, so an answer
/// for one card is never shown for another.
final pendingSaveForCardProvider = FutureProvider.autoDispose
    .family<PendingSave?, Valid>((ref, valid) async {
      final session = ref.watch(authSessionProvider);
      if (session == null) return null;
      try {
        return await ref
            .watch(pendingSaveStoreProvider)
            .findForCard(session.establishment.id, valid.cardholder.idNumber);
      } on Exception {
        // The keystore could not be read. Recording must still work.
        return null;
      }
    });
