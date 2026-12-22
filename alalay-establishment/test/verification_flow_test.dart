import 'package:capstone_alalay/core/config/app_config.dart';
import 'package:capstone_alalay/features/receipt/data/receipt_ocr_service.dart';
import 'package:capstone_alalay/features/verify/domain/cardholder.dart';
import 'package:capstone_alalay/features/verify/domain/verification_result.dart';
import 'package:capstone_alalay/features/verify/presentation/verification_flow.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'helpers/samples.dart';

void main() {
  late ProviderContainer container;
  VerificationFlowNotifier flow() =>
      container.read(verificationFlowProvider.notifier);
  VerificationFlowState state() => container.read(verificationFlowProvider);

  final valid = Valid(Cardholder.fromJson(cardholderJson()));

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  test('only a valid card starts a receipt', () {
    flow()
      ..setResult(const Invalid(InvalidReason.expired, 'SC-****-****-*011'))
      ..startReceipt();
    expect(state().clientRequestId, isNull);

    flow()
      ..setResult(valid)
      ..startReceipt();
    expect(state().clientRequestId, isNotNull);
  });

  test('one clientRequestId per receipt, kept across retakes and retries', () {
    flow()
      ..setResult(valid)
      ..startReceipt();
    final id = state().clientRequestId;

    flow()
      ..startReceipt()
      ..setPhoto('/a.jpg')
      ..markUnclear(
        UnclearReason.tooDark,
        unclear(UnclearReason.tooDark).categories,
      )
      ..setPhoto('/b.jpg')
      ..setRead(pharmacyReceipt.result)
      ..leaveCheck();
    expect(state().clientRequestId, id);
    expect(flow().ensureRequestId(), id);
    expect(flow().ensureRequestId(), id);
  });

  test('a new card check starts a new receipt', () {
    flow()
      ..setResult(valid)
      ..startReceipt();
    final first = state().clientRequestId;
    flow()
      ..setResult(valid)
      ..startReceipt();
    expect(state().clientRequestId, isNot(first));
  });

  test('ensureRequestId makes one when the step was entered otherwise', () {
    flow().setResult(valid);
    final id = flow().ensureRequestId();
    expect(id, isNotEmpty);
    expect(state().clientRequestId, id);
    expect(state().valid, isNotNull);
  });

  test('typing the values opens only after the retake was unclear too', () {
    expect(AppConfig.receiptPhotoAttempts, 2);
    final categories = unclear(UnclearReason.tooDark).categories;
    flow()
      ..setResult(valid)
      ..startReceipt()
      ..setPhoto('/a.jpg')
      ..markUnclear(UnclearReason.tooDark, categories)
      ..startTyping();
    expect(state().typingValues, isFalse);
    expect(state().photoAttemptsUsed, isFalse);

    // The retake keeps the count; its own result is cleared.
    flow().setPhoto('/b.jpg');
    expect(state().unclearCount, 1);
    expect(state().lastUnclear, isNull);

    flow()
      ..markUnclear(UnclearReason.valuesMissing, categories)
      ..startTyping();
    expect(state().photoAttemptsUsed, isTrue);
    expect(state().typingValues, isTrue);
    expect(state().readyToCheck, isTrue);
    // The photo stays attached to the typed record.
    expect(state().photoPath, '/b.jpg');
  });

  test('values read from a photo do not survive a new photo', () {
    flow()
      ..setResult(valid)
      ..startReceipt()
      ..setPhoto('/a.jpg')
      ..setRead(pharmacyReceipt.result);
    expect(state().readyToCheck, isTrue);
    flow().setPhoto('/b.jpg');
    expect(state().ocr, isNull);
    expect(state().readyToCheck, isFalse);
  });

  test('reset drops the cardholder and the receipt', () {
    flow()
      ..setResult(valid)
      ..startReceipt()
      ..setPhoto('/a.jpg')
      ..reset();
    expect(state().result, isNull);
    expect(state().photoPath, isNull);
    expect(state().clientRequestId, isNull);
  });
}
