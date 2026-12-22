import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/utils/uuid.dart';
import '../../receipt/data/item_category_resolver.dart';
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
    this.unclearCount = 0,
    this.lastUnclear,
    this.unclearCategories,
    this.ocr,
    this.typedCategories,
    this.saved,
    this.photoPending = false,
  });

  final VerifyMode mode;
  final VerificationResult? result;

  /// One per receipt: made when the receipt step starts and sent with every
  /// save attempt for it, so tapping Save again after a lost connection
  /// never records the receipt twice.
  final String? clientRequestId;

  /// The receipt photo (a temporary file) of the current attempt.
  final String? photoPath;

  /// Photos of this receipt that came out unclear.
  final int unclearCount;

  /// Why the current photo could not be read (null for a new photo).
  final UnclearReason? lastUnclear;

  /// Categories from what the unclear photo showed, or from the store type.
  final CategoryResolution? unclearCategories;

  /// Values read from the photo.
  final OcrResult? ocr;

  /// Set when the cashier types the values because the photo stayed
  /// unclear: the category suggestion for the form.
  final CategoryResolution? typedCategories;

  final DiscountTransaction? saved;

  /// The record was saved but its photo is still waiting to be uploaded.
  final bool photoPending;

  Valid? get valid => switch (result) {
    final Valid v => v,
    _ => null,
  };

  /// The photo stayed unclear after the allowed retake.
  bool get photoAttemptsUsed => unclearCount >= AppConfig.receiptPhotoAttempts;

  /// True when the check screen shows typed values (no values were read).
  bool get typingValues => typedCategories != null && ocr == null;

  /// The check screen has something to show.
  bool get readyToCheck => ocr != null || typingValues;

  VerificationFlowState copyWith({
    VerifyMode? mode,
    String? clientRequestId,
    String? photoPath,
    bool clearPhoto = false,
    int? unclearCount,
    UnclearReason? lastUnclear,
    CategoryResolution? unclearCategories,
    bool clearUnclear = false,
    OcrResult? ocr,
    bool clearOcr = false,
    CategoryResolution? typedCategories,
    bool clearTyped = false,
  }) => VerificationFlowState(
    mode: mode ?? this.mode,
    result: result,
    clientRequestId: clientRequestId ?? this.clientRequestId,
    photoPath: clearPhoto ? null : photoPath ?? this.photoPath,
    unclearCount: unclearCount ?? this.unclearCount,
    lastUnclear: clearUnclear ? null : lastUnclear ?? this.lastUnclear,
    unclearCategories: clearUnclear
        ? null
        : unclearCategories ?? this.unclearCategories,
    ocr: clearOcr ? null : ocr ?? this.ocr,
    typedCategories: clearTyped
        ? null
        : typedCategories ?? this.typedCategories,
    saved: saved,
    photoPending: photoPending,
  );
}

class VerificationFlowNotifier extends Notifier<VerificationFlowState> {
  @override
  VerificationFlowState build() => const VerificationFlowState();

  void setMode(VerifyMode mode) => state = state.copyWith(mode: mode);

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

  /// The receipt's `clientRequestId`, made now if the receipt step was
  /// entered some other way. Keeps everything else.
  String ensureRequestId() {
    final existing = state.clientRequestId;
    if (existing != null) return existing;
    final id = newUuidV4();
    state = state.copyWith(clientRequestId: id);
    return id;
  }

  /// A new photo replaces the previous one; values read from the previous
  /// one no longer apply. Unclear photos so far still count.
  void setPhoto(String path) => state = state.copyWith(
    photoPath: path,
    clearOcr: true,
    clearTyped: true,
    clearUnclear: true,
  );

  void clearPhoto() => state = state.copyWith(
    clearPhoto: true,
    clearOcr: true,
    clearTyped: true,
    clearUnclear: true,
  );

  void setRead(OcrResult ocr) =>
      state = state.copyWith(ocr: ocr, clearTyped: true, clearUnclear: true);

  /// The photo could not be read. Counts toward the allowed attempts.
  void markUnclear(UnclearReason reason, CategoryResolution categories) =>
      state = state.copyWith(
        unclearCount: state.unclearCount + 1,
        lastUnclear: reason,
        unclearCategories: categories,
        clearOcr: true,
        clearTyped: true,
      );

  /// The cashier will type the values (allowed once the retake was also
  /// unclear). The photo stays attached.
  void startTyping() {
    final categories = state.unclearCategories;
    if (!state.photoAttemptsUsed || categories == null) return;
    state = state.copyWith(typedCategories: categories, clearOcr: true);
  }

  /// Leaving the check screen: the photo stays, the values go.
  void leaveCheck() => state = state.copyWith(clearOcr: true, clearTyped: true);

  void setSaved(DiscountTransaction tx, {required bool photoPending}) =>
      state = VerificationFlowState(
        mode: state.mode,
        saved: tx,
        photoPending: photoPending,
      );

  /// Starts over, dropping the cardholder and receipt from memory.
  void reset({VerifyMode? mode}) =>
      state = VerificationFlowState(mode: mode ?? state.mode);
}

final verificationFlowProvider =
    NotifierProvider<VerificationFlowNotifier, VerificationFlowState>(
      VerificationFlowNotifier.new,
    );
