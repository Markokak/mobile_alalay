import 'package:capstone_alalay/core/config/app_config.dart';
import 'package:capstone_alalay/features/receipt/data/receipt_ocr_service.dart';
import 'package:capstone_alalay/features/receipt/domain/ocr_result.dart';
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

  test('one clientRequestId per receipt, kept across rescans', () {
    flow()
      ..setResult(valid)
      ..startReceipt();
    final id = state().clientRequestId;

    flow()
      ..startReceipt()
      ..setPhoto('/a.jpg')
      ..markUnclear(darkReceipt.reason, darkReceipt.read)
      ..setPhoto('/b.jpg')
      ..setRead(pharmacyReceipt.result)
      ..clearPhoto();
    expect(state().clientRequestId, id);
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

  test('an unclear receipt can be checked and saved only after a rescan was '
      'unclear too', () {
    expect(AppConfig.receiptPhotoAttempts, 2);
    flow()
      ..setResult(valid)
      ..startReceipt()
      ..setPhoto('/a.jpg')
      ..markUnclear(darkReceipt.reason, darkReceipt.read);
    expect(state().rescanned, isFalse);
    expect(state().readyToCheck, isFalse);

    // Reading the same photo again is not a rescan.
    flow().markUnclear(darkReceipt.reason, darkReceipt.read);
    expect(state().rescanned, isFalse);

    // The new photo keeps the count; the last result is cleared.
    flow().setPhoto('/b.jpg');
    expect(state().photosRead, 1);
    expect(state().unclear, isNull);

    flow().markUnclear(totalOnlyReceipt.reason, totalOnlyReceipt.read);
    expect(state().rescanned, isTrue);
    expect(state().readyToCheck, isTrue);
    // The photo and what could be read go with the record.
    expect(state().photoPath, '/b.jpg');
    expect(state().ocr!.purchaseCentavos, 47000);
    expect(state().ocr!.discountCentavos, isNull);
  });

  test('a clear receipt can be reported as wrong only after a rescan', () {
    flow()
      ..setResult(valid)
      ..startReceipt()
      ..setPhoto('/a.jpg')
      ..setRead(misreadReceipt.result);
    expect(state().readyToCheck, isTrue);
    expect(state().rescanned, isFalse);

    // Back to the preview, then "Read receipt" again: still the same photo.
    flow().setRead(misreadReceipt.result);
    expect(state().rescanned, isFalse);

    flow()
      ..setPhoto('/b.jpg')
      ..setRead(misreadReceipt.result);
    expect(state().rescanned, isTrue);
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

  test('a value that was not read is empty, not zero', () {
    const nothing = OcrResult();
    expect(nothing.purchaseCentavos, isNull);
    expect(nothing.discountCentavos, isNull);
    expect(nothing.categories, isEmpty);
    expect(const OcrUnclear(UnclearReason.tooDark).read.purchaseCentavos, null);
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
