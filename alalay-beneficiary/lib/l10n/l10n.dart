import 'package:flutter/widgets.dart';

import '../core/network/api_exception.dart';
import '../core/utils/money.dart';
import '../features/establishments/domain/business_type.dart';
import '../features/profile/domain/card_type.dart';
import '../features/profile/domain/cardholder_profile.dart';
import '../features/transactions/domain/beneficiary_transaction.dart';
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

  /// The office that issues the card: OSCA for senior citizens, PDAO for
  /// persons with disability.
  String office(CardType type) => switch (type) {
    CardType.sc => officeOsca,
    CardType.pwd => officePdao,
  };

  String officeLong(CardType type) => switch (type) {
    CardType.sc => officeOscaLong,
    CardType.pwd => officePdaoLong,
  };

  String cardState(CardState state) => switch (state) {
    CardState.valid => statusValid,
    CardState.expired => statusExpired,
    CardState.inactive => statusInactive,
  };

  /// Short form for badges and the discount line: `20%`, `5% BNPC`.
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

  String businessType(BusinessType type) => switch (type) {
    BusinessType.pharmacy => businessPharmacy,
    BusinessType.grocery => businessGrocery,
    BusinessType.restaurant => businessRestaurant,
    BusinessType.other => businessOther,
  };

  /// `itemCategories` values (backend `ITEM_CATEGORIES`). An unknown value is
  /// shown as sent.
  String category(String value) => switch (value) {
    'medicine' => categoryMedicine,
    'bnpc' => categoryBnpc,
    'food' => categoryFood,
    'general' => categoryGeneral,
    _ => value,
  };

  /// A peso amount, or "Not yet confirmed" when it is not known. Never
  /// ₱0.00 for an amount that staff still have to read.
  String amount(int? centavos) =>
      centavos == null ? notConfirmed : Money.format(centavos);

  /// What was bought, for the details and the digital receipt.
  String itemsOf(BeneficiaryTransaction tx) {
    if (tx.itemCategories.isNotEmpty) {
      return tx.itemCategories.map(category).join(', ');
    }
    return tx.underReview ? notConfirmed : receiptNoItems;
  }

  String receiptStatus(ReceiptStatus status) => switch (status) {
    ReceiptStatus.ok => receiptRecorded,
    ReceiptStatus.needsReview => receiptUnderReview,
  };

  /// Who posted an announcement, or null when the API sent no source.
  String? announcementSource(String? source) => switch (source) {
    'lgu' => sourceLgu,
    'osca' => sourceOsca,
    'pdao' => sourcePdao,
    _ => null,
  };

  String specialDiscountRule(CardType type) => switch (type) {
    CardType.sc => rulesSpecialSc,
    CardType.pwd => rulesSpecialPwd,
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
