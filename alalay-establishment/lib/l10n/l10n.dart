import 'package:flutter/widgets.dart';

import '../core/network/api_exception.dart';
import '../core/utils/money.dart';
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

  /// Item categories joined for a detail row.
  String categories(List<ItemCategory> categories) =>
      categories.map(category).join(', ');

  /// A peso amount, or [missing] when it is not known. Never ₱0.00 for an
  /// amount that was not read.
  String amountOr(int? centavos, String missing) =>
      centavos == null ? missing : Money.format(centavos);

  /// The same for a discount, with a minus sign.
  String discountOr(int? centavos, String missing) =>
      centavos == null ? missing : '− ${Money.format(centavos)}';

  /// Why a receipt needs review, one sentence for each reason.
  String reviewReason(ReviewReason reason) => switch (reason) {
    ReviewReason.mixed => reviewMixed,
    ReviewReason.unclear => reviewUnclear,
    ReviewReason.wrongValues => reviewWrongValues,
  };

  /// The reasons of a saved record, and what happens next.
  String reviewMessage(DiscountTransaction tx) =>
      [...tx.reviewReasons.map(reviewReason), reviewNext].join(' ');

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
      ApiErrorType.rateLimited => errorRateLimited,
      ApiErrorType.conflict || ApiErrorType.validation => errorInvalid,
      ApiErrorType.server => errorServer,
      ApiErrorType.cancelled || ApiErrorType.unknown => errorGeneric,
    };
  }
}
