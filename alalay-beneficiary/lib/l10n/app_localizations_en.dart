// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'ALALAY';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get tryAgain => 'Try again';

  @override
  String get loading => 'Loading';

  @override
  String get seeAll => 'See all';

  @override
  String get view => 'View';

  @override
  String get errorOfflineTitle => 'You are offline';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get errorNetwork =>
      'Could not reach ALALAY. Check your internet connection and try again.';

  @override
  String get errorTimeout => 'ALALAY took too long to answer. Try again.';

  @override
  String get errorSessionEnded =>
      'Your session has ended. Please log in again.';

  @override
  String get errorNotAllowed => 'Your account cannot open this.';

  @override
  String get errorNotFound => 'We could not find this record.';

  @override
  String get errorInvalid =>
      'Some details were not accepted. Check them and try again.';

  @override
  String get errorLocked => 'Too many tries. Wait a while and try again.';

  @override
  String get errorRateLimited =>
      'Too many requests. Wait a moment and try again.';

  @override
  String get errorServer => 'ALALAY had a problem. Try again in a moment.';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get staleOfflineTitle => 'Offline';

  @override
  String get staleErrorTitle => 'Could not refresh';

  @override
  String staleSavedOn(String date) {
    return 'Showing what was saved on $date.';
  }

  @override
  String get loginIdLabel => 'ID number';

  @override
  String loginIdHint(String example) {
    return 'As printed on your card, e.g. $example';
  }

  @override
  String get loginPasswordLabel => 'Password';

  @override
  String get loginPasswordHint => 'Enter your password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get loginRememberMe => 'Remember my ID number';

  @override
  String get loginRememberedTitle => 'Your ID number';

  @override
  String loginRememberedSemantics(String maskedId) {
    return 'Your saved ID number, partly hidden: $maskedId';
  }

  @override
  String get loginUseAnotherId => 'Use another ID number';

  @override
  String get loginForgotPassword => 'Forgot password?';

  @override
  String get loginButton => 'Log In';

  @override
  String get loginFirstTime => 'First time using ALALAY?';

  @override
  String get loginActivateButton => 'Activate your Account';

  @override
  String get loginIdRequired => 'Enter your ID number.';

  @override
  String get loginPasswordRequired => 'Enter your password.';

  @override
  String get loginInvalidCredentials => 'Wrong ID number or password.';

  @override
  String get loginAccountDisabled =>
      'This account is turned off. Contact OSCA if you are a senior citizen, or PDAO if you are a person with disability.';

  @override
  String get forgotPasswordTitle => 'Forgot your password?';

  @override
  String get forgotPasswordBody =>
      'Passwords cannot be reset in the app yet. Contact OSCA if you are a senior citizen, or PDAO if you are a person with disability. They will help you get back into your account.';

  @override
  String get claimTitle => 'Activate your account';

  @override
  String get claimIntro =>
      'Use the ID number and birthdate printed on your senior citizen or PWD card. Then choose a password.';

  @override
  String get claimBirthdateLabel => 'Birthdate';

  @override
  String get claimBirthdatePickerHelp => 'Birthdate on your card';

  @override
  String get claimBirthdateChoose => 'Choose your birthdate';

  @override
  String claimBirthdateSemantics(String date) {
    return 'Birthdate: $date';
  }

  @override
  String get claimBirthdateNotChosenSemantics => 'Birthdate, not chosen yet';

  @override
  String get claimNewPasswordLabel => 'New password';

  @override
  String claimPasswordHelper(int min) {
    return 'At least $min characters';
  }

  @override
  String get claimConfirmPasswordLabel => 'Type the password again';

  @override
  String claimIdFormatError(String example) {
    return 'Check the ID number. It looks like $example.';
  }

  @override
  String get claimBirthdateRequired => 'Choose your birthdate.';

  @override
  String claimPasswordTooShort(int min) {
    return 'Use at least $min characters.';
  }

  @override
  String get claimPasswordMismatch => 'The passwords do not match.';

  @override
  String get claimConsentRequired =>
      'Read and accept the privacy notice to continue.';

  @override
  String get claimConsentText =>
      'I have read and I accept the ALALAY privacy notice.';

  @override
  String get claimReadNotice => 'Read the privacy notice';

  @override
  String get claimButton => 'Activate and log in';

  @override
  String get claimMismatch =>
      'We could not match these details with an active card. Check the ID number and birthdate printed on your card.';

  @override
  String get claimAlreadyClaimed =>
      'This card already has an account. Log in with your password.';

  @override
  String get claimGoToLogin => 'Go to log in';

  @override
  String get privacyTitle => 'Privacy notice';

  @override
  String get privacyPocTitle => 'Proof of concept';

  @override
  String get privacyPocBody =>
      'Use sample data only. Do not enter real personal information.';

  @override
  String get privacyWhoRunsTitle => 'Who runs ALALAY';

  @override
  String get privacyWhoRunsBody =>
      'ALALAY is a capstone project of students of National University, Quezon City. This version is a proof of concept that uses sample data only.';

  @override
  String get privacyKeepsTitle => 'What ALALAY keeps about you';

  @override
  String get privacyKeepsBody =>
      '• Your card ID number, your name as printed on the card, your card type, whether the card is active, and its expiry date if it has one.\n• Your barangay. ALALAY never keeps your full address.\n• Your birthdate, used only to confirm that the card is yours when you activate it. It is never shown or sent back to any app.\n• Your password, kept only in a form that cannot be read back.\n• The discounts recorded when you show your card at a participating store: store, branch, date, amounts, discount type and reference number.';

  @override
  String get privacyNotCollectTitle => 'What ALALAY does not collect';

  @override
  String get privacyNotCollectBody =>
      'Your location, contacts, photos or files. There is no advertising or analytics tracking in this app. Card checks that fail are not recorded.';

  @override
  String get privacyWhyTitle => 'Why';

  @override
  String get privacyWhyBody =>
      'To show your digital card and its QR code, your weekly BNPC discount balance, your savings and your discount history, and to show announcements from the city, OSCA and PDAO for your card type and barangay.';

  @override
  String get privacyWhoSeesTitle => 'Who can see it';

  @override
  String get privacyWhoSeesBody =>
      'You. When a cashier at a participating store checks your card, the store sees your ID number, name, card type, barangay, card status, expiry date and how much of your weekly BNPC discount you have used. Authorized OSCA and PDAO staff can review records through the ALALAY web portal.';

  @override
  String get privacyPhoneTitle => 'On this phone';

  @override
  String get privacyPhoneBody =>
      'Your login session and the text of your QR code are kept in the phone\'s secure storage. If you choose \"Remember my ID number\", your ID number is kept there too, never your password. A copy of your card details (with the ID number hidden) and your recent history is kept so you can see them offline. Logging out removes all of it except the remembered ID number and your settings (language, text size and contrast).';

  @override
  String get privacyRightsTitle => 'Your rights';

  @override
  String get privacyRightsBody =>
      'Under the Data Privacy Act of 2012 (RA 10173) you may ask to see, correct or delete your information. Contact OSCA if you are a senior citizen, or PDAO if you are a person with disability.';

  @override
  String get navHome => 'Home';

  @override
  String get navMyCard => 'My Card';

  @override
  String get navHistory => 'History';

  @override
  String get navProfile => 'Profile';

  @override
  String get homeWelcome => 'Welcome,';

  @override
  String get homeMyCard => 'My card';

  @override
  String get homeViewMyCard => 'View My Card';

  @override
  String get homeMyDiscounts => 'My discounts';

  @override
  String get homeTotalDiscounts => 'Total discounts received';

  @override
  String homeFromPurchases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'from $count purchases',
      one: 'from 1 purchase',
      zero: 'No purchases yet',
    );
    return '$_temp0';
  }

  @override
  String get homeLatestDiscounts => 'Latest discounts';

  @override
  String get homeNoDiscounts =>
      'No discounts yet. They will appear here after you show your card at a participating store.';

  @override
  String homeSaved(String amount) {
    return 'Saved $amount';
  }

  @override
  String get homeDiscountNotConfirmed => 'Discount not yet confirmed';

  @override
  String homeViewTransactionSemantics(String store, String date) {
    return 'View the purchase at $store on $date';
  }

  @override
  String get homeSeeAllTransactions => 'See all transactions';

  @override
  String get homeAnnouncements => 'Announcements';

  @override
  String get homeNoAnnouncements => 'No announcements for you right now.';

  @override
  String get homeSeeAllAnnouncements => 'See all announcements';

  @override
  String get homeStoresTitle => 'Where to use your card';

  @override
  String get homeStoresBody =>
      'See the stores that record discounts with ALALAY.';

  @override
  String get homeStoresButton => 'Participating stores';

  @override
  String get homeLoadingCard => 'Loading your card';

  @override
  String get homeSavingsError => 'Your total could not be loaded.';

  @override
  String get homeTransactionsError =>
      'Your latest discounts could not be loaded.';

  @override
  String get homeAnnouncementsError => 'Announcements could not be loaded.';

  @override
  String get cardValidTitle => 'Your card is valid';

  @override
  String cardValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get cardNoExpiryLine => 'This card has no expiry date.';

  @override
  String get cardExpiredTitle => 'Your card has expired';

  @override
  String cardExpiredOn(String date) {
    return 'Expired on $date';
  }

  @override
  String cardExpiredBody(String office) {
    return 'Renew it at $office to keep getting discounts.';
  }

  @override
  String get cardInactiveTitle => 'Your card is inactive';

  @override
  String cardInactiveBody(String office) {
    return 'Stores cannot give your discount through ALALAY. Contact $office.';
  }

  @override
  String get bnpcTitle => 'BNPC discount this week';

  @override
  String bnpcLeftOf(String cap) {
    return 'left of $cap';
  }

  @override
  String bnpcRemainingSemantics(String remaining, String cap) {
    return '$remaining of $cap left this week';
  }

  @override
  String get bnpcUsedLabel => 'Weekly BNPC discount used';

  @override
  String bnpcUsedValue(String used, String cap) {
    return '$used of $cap';
  }

  @override
  String bnpcUsedIn(int count, String used) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Used $used in $count purchases',
      one: 'Used $used in 1 purchase',
      zero: 'Not used yet this week',
    );
    return '$_temp0';
  }

  @override
  String get bnpcCapReached =>
      'You have reached this week\'s BNPC limit. The 20% discount still applies where it is allowed.';

  @override
  String bnpcResets(String date) {
    return 'Resets on $date.';
  }

  @override
  String get bnpcLoading => 'Loading this week\'s balance';

  @override
  String get bnpcError => 'This week\'s balance could not be loaded.';

  @override
  String get rulesTitle => 'Your discounts';

  @override
  String get rulesSpecialSc =>
      '20% discount and VAT exemption on qualified goods and services (RA 9994).';

  @override
  String get rulesSpecialPwd =>
      '20% discount and VAT exemption on qualified goods and services (RA 7277, as amended by RA 10754).';

  @override
  String rulesBnpc(String cap, String purchases) {
    return '5% discount on basic necessities and prime commodities, up to $cap of discount per week on $purchases of purchases (JAO 24-02).';
  }

  @override
  String get cardTitle => 'ALALAY Beneficiary Card';

  @override
  String get cardSampleBadge => 'Sample card';

  @override
  String get cardSampleNote =>
      'Sample card for a school project. It is not a government ID.';

  @override
  String get cardNumberLabel => 'Card number';

  @override
  String cardNumberSemantics(String masked) {
    return 'Card number, partly hidden: $masked';
  }

  @override
  String get cardValidUntilLabel => 'Valid until';

  @override
  String get cardExpiredOnLabel => 'Expired on';

  @override
  String get cardNoExpiry => 'No expiry';

  @override
  String get cardStatusLabel => 'Status';

  @override
  String get cardIssuedByLabel => 'Issued by';

  @override
  String get cardShowToCashier => 'Show this QR code to the cashier.';

  @override
  String get cardShowFullScreen => 'Show full screen';

  @override
  String get cardQrSemantics => 'QR code of your card. Show it to the cashier.';

  @override
  String get cardQrLoading => 'Loading your QR code';

  @override
  String get cardQrOffline =>
      'Connect to the internet once to load your QR code. After that it also works offline.';

  @override
  String get cardQrError => 'Your QR code could not be loaded.';

  @override
  String cardExpiredNotice(String office) {
    return 'This card has expired. Renew it at $office to keep getting discounts. Stores will see that it has expired.';
  }

  @override
  String cardInactiveNotice(String office) {
    return 'This card is inactive, so stores cannot give the discount through ALALAY. Contact $office.';
  }

  @override
  String get qrHoldSteady => 'Hold your phone steady for the cashier to scan.';

  @override
  String get statusValid => 'Valid';

  @override
  String get statusExpired => 'Expired';

  @override
  String get statusInactive => 'Inactive';

  @override
  String get cardTypeSc => 'Senior Citizen';

  @override
  String get cardTypePwd => 'PWD';

  @override
  String get cardTypePwdLong => 'Person with Disability';

  @override
  String cardTypeSemantics(String type) {
    return '$type card';
  }

  @override
  String get officeOsca => 'OSCA';

  @override
  String get officePdao => 'PDAO';

  @override
  String get officeOscaLong => 'Office of Senior Citizens Affairs (OSCA)';

  @override
  String get officePdaoLong => 'Persons with Disability Affairs Office (PDAO)';

  @override
  String get discountTwenty => '20%';

  @override
  String get discountFive => '5% BNPC';

  @override
  String get discountMixed => '20% and 5%';

  @override
  String get discountTwentyLong => '20% senior citizen or PWD discount';

  @override
  String get discountFiveLong => '5% BNPC discount';

  @override
  String get discountMixedLong => '20% and 5% on one receipt';

  @override
  String get businessPharmacy => 'Pharmacy';

  @override
  String get businessGrocery => 'Grocery';

  @override
  String get businessRestaurant => 'Restaurant';

  @override
  String get businessOther => 'Other store';

  @override
  String get categoryMedicine => 'Medicine';

  @override
  String get categoryBnpc => 'Basic necessities (BNPC)';

  @override
  String get categoryFood => 'Food';

  @override
  String get categoryGeneral => 'General goods';

  @override
  String get receiptRecorded => 'Recorded';

  @override
  String get receiptUnderReview => 'Under review';

  @override
  String get notConfirmed => 'Not yet confirmed';

  @override
  String totalLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count purchases under review are not in this total.',
      one: '$count purchase under review is not in this total.',
    );
    return '$_temp0';
  }

  @override
  String get sourceLgu => 'Quezon City LGU';

  @override
  String get sourceOsca => 'OSCA';

  @override
  String get sourcePdao => 'PDAO';

  @override
  String dateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String dateFrom(String date) {
    return 'From $date';
  }

  @override
  String dateUntil(String date) {
    return 'Up to $date';
  }

  @override
  String get historyTotalTitle => 'Total discounts received';

  @override
  String historyTotalCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count purchases',
      one: '1 purchase',
      zero: 'No purchases',
    );
    return '$_temp0';
  }

  @override
  String get historyTotalNoteDates =>
      'This total counts only the dates you chose, not the other filters.';

  @override
  String get historyTotalNoteDatesAndType =>
      'This total counts only the dates and discount type you chose, not the other filters.';

  @override
  String get historyTotalNoteAll => 'The filters do not change this total.';

  @override
  String get historyTotalNoteType =>
      'This total counts only the discount type you chose, not the other filters.';

  @override
  String get historyClearDates => 'Clear dates';

  @override
  String get historyClearStore => 'Clear store';

  @override
  String get historyTotalError => 'The total could not be loaded.';

  @override
  String get historyFiltersTitle => 'Filters';

  @override
  String historyFiltersOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count on',
      one: '1 on',
      zero: 'None on',
    );
    return '$_temp0';
  }

  @override
  String get historyFiltersShow => 'Show';

  @override
  String get historyFiltersHide => 'Hide';

  @override
  String get historySearchLabel => 'Search by store or reference number';

  @override
  String get historySearchHint => 'Store name or ALY-…';

  @override
  String get historyDateLabel => 'Date';

  @override
  String get historyAllDates => 'All dates';

  @override
  String get historyDatePickerHelp => 'Show purchases from';

  @override
  String get historyStoreLabel => 'Store';

  @override
  String get historyAllStores => 'All stores';

  @override
  String get historyStorePickerTitle => 'Choose a store';

  @override
  String get historyStoresLoading => 'Loading your stores';

  @override
  String get historyNoStores => 'No stores in your history yet.';

  @override
  String get historyDiscountTypeLabel => 'Discount type';

  @override
  String get historyStoreTypeLabel => 'Store type';

  @override
  String get filterAll => 'All';

  @override
  String get historyClearFilters => 'Clear all filters';

  @override
  String historyShowing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Showing $count transactions',
      one: 'Showing 1 transaction',
      zero: 'No transactions',
    );
    return '$_temp0';
  }

  @override
  String historySavedTotal(String amount) {
    return '$amount saved';
  }

  @override
  String get historyDiscountReceived => 'Discount received';

  @override
  String get historyViewDetails => 'View Details';

  @override
  String historyViewDetailsSemantics(String store, String date) {
    return 'View details of the purchase at $store on $date';
  }

  @override
  String get historyEmptyTitle => 'No purchases yet';

  @override
  String get historyEmptyBody =>
      'Discounts recorded when you show your card at a participating store will appear here.';

  @override
  String get historyNoMatchTitle => 'No purchases match';

  @override
  String get historyNoMatchBody => 'Try other filters or dates.';

  @override
  String get loadMore => 'Load more';

  @override
  String get loadingMore => 'Loading more';

  @override
  String get historyLoading => 'Loading your history';

  @override
  String historySearchCapped(int count) {
    return 'Search covers your latest $count purchases.';
  }

  @override
  String get historyLoadingAll => 'Loading your whole history for the search';

  @override
  String detailsBranch(String branch) {
    return '$branch branch';
  }

  @override
  String get detailsAmounts => 'Amounts';

  @override
  String get detailsPurchaseAmount => 'Purchase amount';

  @override
  String detailsDiscount(String type) {
    return 'Discount ($type)';
  }

  @override
  String get detailsViewReceipt => 'View Receipt';

  @override
  String get detailsRecord => 'Record';

  @override
  String get detailsReference => 'Reference number';

  @override
  String get detailsStatus => 'Status';

  @override
  String get detailsDiscountType => 'Discount type';

  @override
  String get detailsItems => 'Items';

  @override
  String get detailsCardUsed => 'Card used';

  @override
  String get detailsStoreType => 'Store type';

  @override
  String detailsHelp(String office) {
    return 'Something wrong? Contact $office and give them the reference number.';
  }

  @override
  String get detailsUnderReviewTitle => 'Under review';

  @override
  String get detailsUnderReviewBody =>
      'OSCA or PDAO staff will check this receipt. Your discount stays recorded.';

  @override
  String get detailsUnderReviewNoAmount =>
      'OSCA or PDAO staff will read the amounts from the photo of the receipt. Until then they are not in your totals.';

  @override
  String get detailsBackToHistory => 'Go Back to History';

  @override
  String get detailsBackToHome => 'Back to Home';

  @override
  String get detailsMissing => 'Open this purchase from your history.';

  @override
  String get storeUnknown => 'Store not available';

  @override
  String get receiptTitle => 'Digital receipt';

  @override
  String get receiptNotOfficial => 'This is not an official receipt.';

  @override
  String get receiptDateTime => 'Date and time';

  @override
  String get receiptItems => 'Items';

  @override
  String get receiptNoItems => 'No item types recorded';

  @override
  String get receiptCardType => 'Card type';

  @override
  String get receiptReference => 'ALALAY reference';

  @override
  String get receiptMadeFrom =>
      'Made by the ALALAY app from the saved transaction.';

  @override
  String get profilePersonalInfo => 'My Personal Information';

  @override
  String get profileBeneficiaryId => 'Beneficiary ID';

  @override
  String get profileCardType => 'Card type';

  @override
  String get profileBarangay => 'Barangay';

  @override
  String get profileCardStatus => 'Card status';

  @override
  String get profileValidUntil => 'Valid until';

  @override
  String get profileActivated => 'Account activated';

  @override
  String profileKeptBy(String office) {
    return 'Your details are kept by $office. To correct them, contact $office.';
  }

  @override
  String get profileSettings => 'Settings';

  @override
  String get profileSettingsSubtitle => 'Language, text size, help and log out';

  @override
  String get profilePrivacy => 'Privacy notice';

  @override
  String get profilePrivacySubtitle => 'What ALALAY keeps and who can see it';

  @override
  String get profileDevSignInTitle => 'Development sign-in';

  @override
  String get profileDevSignInBody =>
      'The server is using its temporary login, so your password was not checked.';

  @override
  String get profileLoading => 'Loading your profile';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsPersonalInfo => 'My Personal Information';

  @override
  String get settingsPersonalInfoSubtitle => 'See your details';

  @override
  String get settingsMyCard => 'My Beneficiary Card';

  @override
  String get settingsMyCardSubtitle => 'Show your card and QR code';

  @override
  String get settingsLanguage => 'Display language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFilipino => 'Filipino';

  @override
  String get settingsTextSize => 'Text size';

  @override
  String get textSizeStandard => 'Default';

  @override
  String get textSizeLarge => 'Large';

  @override
  String get textSizeLargest => 'Largest';

  @override
  String get settingsTextSizePreview => 'This is how big the text will be.';

  @override
  String get settingsHighContrast => 'High contrast';

  @override
  String get settingsHighContrastSubtitle => 'Darker text and stronger borders';

  @override
  String get settingsSavedOnPhone => 'Your choices are saved on this phone.';

  @override
  String get settingsHelp => 'Help and Support';

  @override
  String get settingsHelpSubtitle => 'Common questions and where to get help';

  @override
  String get settingsAbout => 'About ALALAY';

  @override
  String get settingsAboutSubtitle => 'What this app is for';

  @override
  String get settingsLogout => 'Log Out';

  @override
  String get logoutTitle => 'Log out?';

  @override
  String get logoutBody =>
      'Your card, QR code and history will be removed from this phone. Log in again to see them.';

  @override
  String get logoutConfirm => 'Log Out';

  @override
  String get helpTitle => 'Help and Support';

  @override
  String get helpUseCardQ => 'How do I get my discount?';

  @override
  String get helpUseCardA =>
      'At a participating store, show the cashier your card or the QR code in this app (My Card). The cashier checks your card and records the discount.';

  @override
  String get helpMissingQ => 'A purchase is missing from my history';

  @override
  String get helpMissingA =>
      'Only discounts recorded with ALALAY at participating stores appear. Keep your receipt and contact OSCA or PDAO.';

  @override
  String get helpExpiredQ => 'My card has expired';

  @override
  String get helpExpiredA =>
      'Renew your card at OSCA (senior citizens) or PDAO (persons with disability). Until then, stores cannot record your discount with ALALAY, but you can still see your history.';

  @override
  String get helpPasswordQ => 'I forgot my password';

  @override
  String get helpPasswordA =>
      'Contact OSCA or PDAO. Passwords cannot be reset in the app yet.';

  @override
  String get helpDetailsQ => 'My details are wrong';

  @override
  String get helpDetailsA =>
      'Your card details come from the ALALAY registry. Contact OSCA or PDAO to correct them.';

  @override
  String get helpWhoQ => 'Who can help me?';

  @override
  String get helpWhoA =>
      'Senior citizens: the Office of Senior Citizens Affairs (OSCA). Persons with disability: the Persons with Disability Affairs Office (PDAO).';

  @override
  String get helpTextQ => 'The text is too small';

  @override
  String get helpTextA =>
      'Go to Profile, then Settings, then Text size. You can also turn on High contrast.';

  @override
  String get aboutTitle => 'About ALALAY';

  @override
  String get aboutWhat =>
      'ALALAY helps senior citizens and persons with disability show their digital card to the cashier and see the discounts recorded at participating stores.';

  @override
  String get aboutWho =>
      'ALALAY is a capstone project of students of National University, Quezon City.';

  @override
  String get aboutPoc =>
      'This version is a proof of concept. It uses sample data only.';

  @override
  String get aboutNoTracking => 'The app has no advertising and no tracking.';

  @override
  String get aboutPrivacyButton => 'Read the privacy notice';

  @override
  String get announcementsTitle => 'Announcements';

  @override
  String get announcementsEmptyTitle => 'No announcements';

  @override
  String get announcementsEmptyBody =>
      'News from the city, OSCA and PDAO for your card and barangay will appear here.';

  @override
  String get announcementsLoading => 'Loading announcements';

  @override
  String get announcementTitle => 'Announcement';

  @override
  String announcementForBarangay(String barangay) {
    return 'For Barangay $barangay';
  }

  @override
  String get announcementMissing => 'Open this announcement from the list.';

  @override
  String get storesTitle => 'Participating stores';

  @override
  String get storesIntro =>
      'Stores where cashiers record discounts with ALALAY. Only active stores are listed.';

  @override
  String get storesSearchLabel => 'Search by store name';

  @override
  String get storesTypeLabel => 'Store type';

  @override
  String storesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stores',
      one: '1 store',
      zero: 'No stores',
    );
    return '$_temp0';
  }

  @override
  String get storesEmptyTitle => 'No stores found';

  @override
  String get storesEmptyBody => 'Try another name or store type.';

  @override
  String get storesNoneYetBody => 'No store has joined yet. Check again later.';

  @override
  String get storesLoading => 'Loading stores';

  @override
  String get clearSearch => 'Clear search';
}
