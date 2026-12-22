import 'package:capstone_alalay/features/receipt/data/item_category_resolver.dart';
import 'package:capstone_alalay/features/receipt/data/receipt_ocr_service.dart';
import 'package:capstone_alalay/features/receipt/domain/ocr_result.dart';

import '../fixtures.dart';

// Sample receipts and history for tests only. Every value here is made up.

/// A pharmacy receipt with one 20% discount line.
const pharmacyReceipt = OcrSuccess(
  OcrResult(
    purchaseCentavos: 47000,
    discountCentavos: 8393,
    categories: [ItemCategory.medicine],
    has5: false,
    has20: true,
    confidence: 0.9,
    twentyPercentLineCount: 1,
  ),
);

/// A receipt with both a 20% and a 5% discount.
const mixedReceipt = OcrSuccess(
  OcrResult(
    purchaseCentavos: 200000,
    discountCentavos: 30000,
    categories: [ItemCategory.medicine, ItemCategory.bnpc],
    has5: true,
    has20: true,
    confidence: 0.9,
    fivePercentDiscountCentavos: 2500,
    twentyPercentLineCount: 1,
  ),
);

/// An unclear photo; the categories are the store type's suggestion.
OcrUnclear unclear(UnclearReason reason) => OcrUnclear(
  reason,
  categories: const CategoryResolution([
    ItemCategory.medicine,
  ], suggested: true),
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
    receiptImageUrl: photoUrl('ALY-26-0000012'),
  ),
  // 23:30 on 21 Dec in Manila: yesterday.
  transactionJson(
    reference: 'ALY-26-0000013',
    createdAt: '2026-12-21T15:30:00.000Z',
    receiptImageUrl: photoUrl('ALY-26-0000013'),
  ),
  // 18 Dec, saved without a photo.
  transactionJson(
    reference: 'ALY-26-0000014',
    createdAt: '2026-12-18T03:00:00.000Z',
    receiptImageUrl: null,
  ),
];
