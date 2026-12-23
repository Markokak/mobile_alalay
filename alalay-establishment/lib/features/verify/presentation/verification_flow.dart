import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/utils/uuid.dart';
import '../../receipt/data/receipt_ocr_service.dart';
import '../../receipt/domain/ocr_result.dart';
import '../../transactions/domain/discount_transaction.dart';
import '../domain/verification_result.dart';

enum VerifyMode { scan, manual }

/// In-memory state of one run: card check → receipt photo → reading →
/// check before saving → saved. Nothing here is persisted; the raw ID
/// number disappears when the run is reset.
class VerificationFlowState {
  const VerificationFlowState({
    this.mode = VerifyMode.scan,
    this.result,
    this.clientRequestId,
    this.photoPath,
    this.photosRead = 0,
    this.photoWasRead = false,
    this.unclear,
    this.ocr,
    this.saved,
  });

  final VerifyMode mode;
  final VerificationResult? result;

  /// One per receipt: made when the receipt step starts and sent with every
  /// save attempt for it, so tapping Save again after a lost connection
  /// never records the receipt twice.
  final String? clientRequestId;

  /// The receipt photo (a temporary file) of the current attempt.
  final String? photoPath;

  /// How many photos of this receipt were read. Reading the same photo again
  /// does not count.
  final int photosRead;

  /// The photo in [photoPath] is one of [photosRead].
  final bool photoWasRead;

  /// Why the current photo is not clear (null for a clear or a new photo).
  final UnclearReason? unclear;

  /// What was read from the current photo.
  final OcrResult? ocr;

  final DiscountTransaction? saved;

  Valid? get valid => switch (result) {
    final Valid v => v,
    _ => null,
  };

  /// The receipt was scanned again at least once. From then on, a receipt
  /// that is still unclear or wrong can be saved for review.
  bool get rescanned => photosRead >= AppConfig.receiptPhotoAttempts;

  /// The check screen has something to show: a clear receipt, or one that is
  /// still unclear after a rescan.
  bool get readyToCheck => ocr != null && (unclear == null || rescanned);

  /// A new or no photo; the values of the previous one no longer apply.
  VerificationFlowState _withPhoto(String? path) => VerificationFlowState(
    mode: mode,
    result: result,
    clientRequestId: clientRequestId,
    photoPath: path,
    photosRead: photosRead,
  );

  /// The current photo was read.
  VerificationFlowState _withReading(OcrResult values, UnclearReason? why) =>
      VerificationFlowState(
        mode: mode,
        result: result,
        clientRequestId: clientRequestId,
        photoPath: photoPath,
        photosRead: photoWasRead ? photosRead : photosRead + 1,
        photoWasRead: true,
        unclear: why,
        ocr: values,
      );
}

class VerificationFlowNotifier extends Notifier<VerificationFlowState> {
  @override
  VerificationFlowState build() => const VerificationFlowState();

  /// Between scanning and typing the ID number. Only used before a check.
  void setMode(VerifyMode mode) => state = VerificationFlowState(mode: mode);

  /// A new card check: everything about an earlier receipt is dropped.
  void setResult(VerificationResult result) =>
      state = VerificationFlowState(mode: state.mode, result: result);

  /// The cashier continues with a valid card. Makes the receipt's
  /// `clientRequestId` once; going back and forward keeps it.
  void startReceipt() {
    if (state.valid == null || state.clientRequestId != null) return;
    state = VerificationFlowState(
      mode: state.mode,
      result: state.result,
      clientRequestId: newUuidV4(),
    );
  }

  /// A new photo replaces the previous one. Photos read so far still count.
  void setPhoto(String path) => state = state._withPhoto(path);

  void clearPhoto() => state = state._withPhoto(null);

  /// Both amounts and the discount type were read.
  void setRead(OcrResult values) => state = state._withReading(values, null);

  /// The photo is not clear; [read] holds what could still be read.
  void markUnclear(UnclearReason reason, OcrResult read) =>
      state = state._withReading(read, reason);

  void setSaved(DiscountTransaction tx) =>
      state = VerificationFlowState(mode: state.mode, saved: tx);

  /// Starts over, dropping the cardholder and receipt from memory.
  void reset({VerifyMode? mode}) =>
      state = VerificationFlowState(mode: mode ?? state.mode);
}

final verificationFlowProvider =
    NotifierProvider<VerificationFlowNotifier, VerificationFlowState>(
      VerificationFlowNotifier.new,
    );
