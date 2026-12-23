import 'package:capstone_alalay/features/receipt/data/receipt_ocr_service.dart';
import 'package:capstone_alalay/features/receipt/domain/ocr_result.dart';

import '../fixtures.dart';

// Sample receipts and history for tests only. Every value here is made up.

/// A pharmacy receipt with one 20% discount line.
const pharmacyReceipt = OcrSuccess(
  OcrResult(
    purchaseCentavos: 47000,
    discountCentavos: 8393,
    has20: true,
    categories: [ItemCategory.medicine],
  ),
);

/// The same receipt with the total misread.
const misreadReceipt = OcrSuccess(
  OcrResult(
    purchaseCentavos: 97000,
    discountCentavos: 8393,
    has20: true,
    categories: [ItemCategory.medicine],
  ),
);

/// A receipt with both a 20% and a 5% discount.
const mixedReceipt = OcrSuccess(
  OcrResult(
    purchaseCentavos: 200000,
    discountCentavos: 30000,
    has5: true,
    has20: true,
    categories: [ItemCategory.medicine, ItemCategory.bnpc],
  ),
);

/// A photo that is too dark: nothing could be read.
const darkReceipt = OcrUnclear(UnclearReason.tooDark);

/// Only the total could be read.
const totalOnlyReceipt = OcrUnclear(
  UnclearReason.valuesMissing,
  read: OcrResult(purchaseCentavos: 47000),
);

String photoUrl(String reference) =>
    '/v1/transactions/$reference/receipt-image';

/// Sample history around noon on 22 Dec 2026 in Manila (`sampleNow`).
List<Map<String, dynamic>> sampleHistory() => [
  // 10:30 on 22 Dec in Manila: today, with an OR number.
  transactionJson(
    reference: 'ALY-26-0000011',
    createdAt: '2026-12-22T02:30:00.000Z',
    receiptNumber: '55501',
    receiptImageUrl: photoUrl('ALY-26-0000011'),
  ),
  // 00:30 on 22 Dec in Manila (still 21 Dec in UTC): today. PWD, mixed,
  // needs review.
  transactionJson(
    reference: 'ALY-26-0000012',
    createdAt: '2026-12-21T16:30:00.000Z',
    cardType: 'pwd',
    masked: 'PWD-****-****-*042',
    cardholderName: 'SAMPLE Jose Santos',
    totalCentavos: 200000,
    discountCentavos: 30000,
    discountType: 'mixed',
    itemCategories: ['medicine', 'bnpc'],
    receiptStatus: 'needsReview',
    reviewReasons: ['mixed'],
    receiptImageUrl: photoUrl('ALY-26-0000012'),
  ),
  // 23:30 on 21 Dec in Manila: yesterday.
  transactionJson(
    reference: 'ALY-26-0000013',
    createdAt: '2026-12-21T15:30:00.000Z',
    receiptImageUrl: photoUrl('ALY-26-0000013'),
  ),
  // 18 Dec, saved without a photo (before a photo was required).
  transactionJson(
    reference: 'ALY-26-0000014',
    createdAt: '2026-12-18T03:00:00.000Z',
    receiptImageUrl: null,
  ),
];
