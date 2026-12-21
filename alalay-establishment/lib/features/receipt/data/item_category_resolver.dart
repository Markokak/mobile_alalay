import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../auth/domain/auth_session.dart';
import '../domain/ocr_result.dart';
import 'receipt_patterns.dart';

/// Decides which item categories a receipt covers, for the legal-limit
/// check. [OPEN] The source is chosen by [AppConfig.itemCategorySource].
abstract interface class ItemCategoryResolver {
  List<ItemCategory> resolve(Establishment establishment, List<String> rows);
}

/// Pharmacy → medicine, Grocery → BNPC, Restaurant → food.
class BusinessTypeItemCategoryResolver implements ItemCategoryResolver {
  const BusinessTypeItemCategoryResolver();

  @override
  List<ItemCategory> resolve(Establishment establishment, List<String> rows) =>
      switch (establishment.businessType) {
        BusinessType.pharmacy => const [ItemCategory.medicine],
        BusinessType.grocery => const [ItemCategory.bnpc],
        BusinessType.restaurant => const [ItemCategory.food],
        BusinessType.retail => const [ItemCategory.general],
        BusinessType.other => const [],
      };
}

/// Looks for item keywords printed on the receipt.
class KeywordItemCategoryResolver implements ItemCategoryResolver {
  const KeywordItemCategoryResolver();

  @override
  List<ItemCategory> resolve(Establishment establishment, List<String> rows) {
    final found = <ItemCategory>{};
    for (final row in rows) {
      if (ReceiptPatterns.totalKeywords.any((k) => k.hasMatch(row)) ||
          ReceiptPatterns.discountLine.hasMatch(row)) {
        continue;
      }
      if (ReceiptPatterns.medicineKeywords.hasMatch(row)) {
        found.add(ItemCategory.medicine);
      }
      if (ReceiptPatterns.bnpcKeywords.hasMatch(row)) {
        found.add(ItemCategory.bnpc);
      }
      if (ReceiptPatterns.foodKeywords.hasMatch(row)) {
        found.add(ItemCategory.food);
      }
    }
    if (found.isEmpty) return const [ItemCategory.general];
    return ItemCategory.values.where(found.contains).toList(growable: false);
  }
}

/// Uses [primary]; falls back to [fallback] when it finds nothing.
class FallbackItemCategoryResolver implements ItemCategoryResolver {
  const FallbackItemCategoryResolver(this.primary, this.fallback);

  final ItemCategoryResolver primary;
  final ItemCategoryResolver fallback;

  @override
  List<ItemCategory> resolve(Establishment establishment, List<String> rows) {
    final first = primary.resolve(establishment, rows);
    return first.isNotEmpty ? first : fallback.resolve(establishment, rows);
  }
}

final itemCategoryResolverProvider = Provider<ItemCategoryResolver>((ref) {
  return switch (AppConfig.itemCategorySource) {
    ItemCategorySource.establishmentBusinessType =>
      const FallbackItemCategoryResolver(
        BusinessTypeItemCategoryResolver(),
        KeywordItemCategoryResolver(),
      ),
    ItemCategorySource.receiptKeywords => const KeywordItemCategoryResolver(),
  };
});
