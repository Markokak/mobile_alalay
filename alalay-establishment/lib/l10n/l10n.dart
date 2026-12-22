import 'package:flutter/widgets.dart';

import '../core/network/api_exception.dart';
import '../features/auth/domain/auth_session.dart';
import '../features/receipt/domain/ocr_result.dart';
import '../features/transactions/domain/discount_transaction.dart';
import '../features/verify/domain/cardholder.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  /// Screen text in the app language (lib/l10n/*.arb).
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Words for the values the API sends. Every label lives in the language
/// files; the domain classes hold none.
extension AppLabels on AppLocalizations {
  String cardType(CardType type) => switch (type) {
    CardType.sc => cardTypeSc,
    CardType.pwd => cardTypePwd,
  };

  String cardTypeLong(CardType type) => switch (type) {
    CardType.sc => cardTypeSc,
    CardType.pwd => cardTypePwdLong,
  };

  /// Short form for badges: `20%`, `5% BNPC`.
  String discountType(DiscountType type) => switch (type) {
    DiscountType.twenty => discountTwenty,
    DiscountType.five => discountFive,
    DiscountType.mixed => discountMixed,
  };

  String discountTypeLong(DiscountType type) => switch (type) {
    DiscountType.twenty => discountTwentyLong,
    DiscountType.five => discountFiveLong,
    DiscountType.mixed => discountMixedLong,
  };

  String receiptStatus(ReceiptStatus status) => switch (status) {
    ReceiptStatus.ok => receiptRecorded,
    ReceiptStatus.needsReview => receiptNeedsReview,
  };

  String businessType(BusinessType type) => switch (type) {
    BusinessType.pharmacy => businessPharmacy,
    BusinessType.grocery => businessGrocery,
    BusinessType.restaurant => businessRestaurant,
    BusinessType.other => businessOther,
  };

  String category(ItemCategory category) => switch (category) {
    ItemCategory.medicine => categoryMedicine,
    ItemCategory.bnpc => categoryBnpc,
    ItemCategory.food => categoryFood,
    ItemCategory.general => categoryGeneral,
  };

  /// Item categories joined for a detail row, or "Not set".
  String categories(List<ItemCategory> categories) =>
      categories.isEmpty ? notSet : categories.map(category).join(', ');

  /// Title of a server flag. Flags are information; they never block.
  String flagTitle(String flag) => switch (flag) {
    TransactionFlags.overBnpcWeeklyCap => flagOverBnpcCap,
    TransactionFlags.unusualFrequency => flagUnusualFrequency,
    _ => flagOther,
  };

  String flagBody(String flag) => switch (flag) {
    TransactionFlags.overBnpcWeeklyCap => flagOverBnpcCapBody,
    TransactionFlags.unusualFrequency => flagUnusualFrequencyBody,
    _ => flagOtherBody,
  };

  /// Text safe to show for a failed request. Server messages are English and
  /// are not shown; the error type picks the words.
  String apiError(Object error) {
    if (error is! ApiException) return errorGeneric;
    return switch (error.type) {
      ApiErrorType.network => errorNetwork,
      ApiErrorType.timeout => errorTimeout,
      ApiErrorType.unauthorized =>
        error.endsSession ? errorSessionEnded : errorInvalid,
      ApiErrorType.forbidden => errorNotAllowed,
      ApiErrorType.notFound => errorNotFound,
      ApiErrorType.locked => errorLocked,
      ApiErrorType.rateLimited => errorRateLimited,
      ApiErrorType.conflict || ApiErrorType.validation => errorInvalid,
      ApiErrorType.server => errorServer,
      ApiErrorType.cancelled || ApiErrorType.unknown => errorGeneric,
    };
  }
}
