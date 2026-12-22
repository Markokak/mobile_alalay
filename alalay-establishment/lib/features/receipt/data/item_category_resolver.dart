import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../auth/domain/auth_session.dart';
import '../domain/ocr_result.dart';
import 'receipt_patterns.dart';

/// Item categories for one receipt. [suggested] is true when no item on the
/// receipt matched and the categories come from the store's business type;
/// the cashier is asked to check them.
class CategoryResolution {
  const CategoryResolution(this.categories, {required this.suggested});

  final List<ItemCategory> categories;
  final bool suggested;

  bool get isEmpty => categories.isEmpty;
}

/// Decides which item categories a receipt covers. The cashier can always
/// correct the result on the check screen. The source is chosen by
/// [AppConfig.itemCategorySource].
abstract interface class ItemCategoryResolver {
  CategoryResolution resolve(Establishment establishment, List<String> rows);
}

/// Pharmacy → medicine, Grocery → BNPC, Restaurant → food, any other store
/// → general goods. Always a suggestion.
class BusinessTypeItemCategoryResolver implements ItemCategoryResolver {
  const BusinessTypeItemCategoryResolver();

  static List<ItemCategory> categoriesFor(BusinessType type) => switch (type) {
    BusinessType.pharmacy => const [ItemCategory.medicine],
    BusinessType.grocery => const [ItemCategory.bnpc],
    BusinessType.restaurant => const [ItemCategory.food],
    BusinessType.other => const [ItemCategory.general],
  };

  @override
  CategoryResolution resolve(Establishment establishment, List<String> rows) =>
      CategoryResolution(
        categoriesFor(establishment.businessType),
        suggested: true,
      );
}

/// Looks for item keywords printed on the receipt. Rows that are not items
/// (totals, discounts, payment, tax and store details) are skipped. Finds
/// nothing when no keyword matches.
class KeywordItemCategoryResolver implements ItemCategoryResolver {
  const KeywordItemCategoryResolver();

  static bool _isItemRow(String row) =>
      !ReceiptPatterns.metaRow.hasMatch(row) &&
      !ReceiptPatterns.discountLine.hasMatch(row) &&
      !ReceiptPatterns.totalKeywords.any((k) => k.hasMatch(row)) &&
      !ReceiptPatterns.grossKeywords.any((k) => k.hasMatch(row));

  @override
  CategoryResolution resolve(Establishment establishment, List<String> rows) {
    final found = <ItemCategory>{};
    for (final row in rows) {
      if (!_isItemRow(row)) continue;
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
    return CategoryResolution(
      ItemCategory.values.where(found.contains).toList(growable: false),
      suggested: false,
    );
  }
}

/// Uses [primary]; falls back to [fallback] when it finds nothing.
class FallbackItemCategoryResolver implements ItemCategoryResolver {
  const FallbackItemCategoryResolver(this.primary, this.fallback);

  final ItemCategoryResolver primary;
  final ItemCategoryResolver fallback;

  @override
  CategoryResolution resolve(Establishment establishment, List<String> rows) {
    final first = primary.resolve(establishment, rows);
    return first.isEmpty ? fallback.resolve(establishment, rows) : first;
  }
}

final itemCategoryResolverProvider = Provider<ItemCategoryResolver>((ref) {
  return switch (AppConfig.itemCategorySource) {
    ItemCategorySource.receiptKeywords => const FallbackItemCategoryResolver(
      KeywordItemCategoryResolver(),
      BusinessTypeItemCategoryResolver(),
    ),
    ItemCategorySource.establishmentBusinessType =>
      const BusinessTypeItemCategoryResolver(),
  };
});
