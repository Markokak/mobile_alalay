import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../receipt/domain/ocr_result.dart';
import '../../transactions/domain/discount_transaction.dart';
import '../domain/verification_result.dart';

enum VerifyMode { scan, manual }

/// In-memory state of one verification → receipt → save run. Nothing here
/// is persisted; the raw ID number disappears when the run is reset.
class VerificationFlowState {
  const VerificationFlowState({
    this.mode = VerifyMode.scan,
    this.result,
    this.ocr,
    this.receiptImagePath,
    this.receiptImageBytes,
    this.clientReference,
    this.saved,
  });

  final VerifyMode mode;
  final VerificationResult? result;
  final OcrResult? ocr;

  /// Temporary photo file. Null once deleted (when images are not stored).
  final String? receiptImagePath;

  /// Preview bytes kept in memory when the file was deleted after OCR.
  final Uint8List? receiptImageBytes;

  /// Idempotency key for the save request, fixed for the receipt.
  final String? clientReference;
  final DiscountTransaction? saved;

  Valid? get valid => switch (result) {
    final Valid v => v,
    _ => null,
  };
}

class VerificationFlowNotifier extends Notifier<VerificationFlowState> {
  @override
  VerificationFlowState build() => const VerificationFlowState();

  void setMode(VerifyMode mode) =>
      state = VerificationFlowState(mode: mode, result: state.result);

  void setResult(VerificationResult result) =>
      state = VerificationFlowState(mode: state.mode, result: result);

  void setReceipt({
    required OcrResult ocr,
    required String? imagePath,
    required Uint8List? imageBytes,
    required String clientReference,
  }) {
    state = VerificationFlowState(
      mode: state.mode,
      result: state.result,
      ocr: ocr,
      receiptImagePath: imagePath,
      receiptImageBytes: imageBytes,
      clientReference: clientReference,
    );
  }

  void clearReceipt() =>
      state = VerificationFlowState(mode: state.mode, result: state.result);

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
