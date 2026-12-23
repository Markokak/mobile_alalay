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
  String get tryAgain => 'Try again';

  @override
  String get loading => 'Loading';

  @override
  String get notSet => 'Not set';

  @override
  String get errorOfflineTitle => 'You are offline';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get errorNetwork =>
      'Could not reach ALALAY. Check the internet connection and try again.';

  @override
  String get errorTimeout => 'ALALAY took too long to answer. Try again.';

  @override
  String get errorSessionEnded => 'Your session has ended. Sign in again.';

  @override
  String get errorNotAllowed => 'This account cannot do that.';

  @override
  String get errorNotFound => 'The record was not found.';

  @override
  String get errorInvalid =>
      'Some details were not accepted. Check them and try again.';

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
  String get staleSaved => 'Showing what was saved on this phone.';

  @override
  String get navHome => 'Home';

  @override
  String get navVerify => 'Verify';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get navSettings => 'Settings';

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
  String get receiptRecorded => 'Recorded';

  @override
  String get receiptNeedsReview => 'Needs review';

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
  String get ok => 'OK';

  @override
  String signInStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get signInTitle => 'Sign in to your store';

  @override
  String get signInIntro =>
      'Use the store account from your ALALAY administrator.';

  @override
  String get demoModeNotice =>
      'DEMO MODE · Sample data only. Any non-empty username and password will work.';

  @override
  String get usernameLabel => 'Username';

  @override
  String get usernameHint => 'Store username';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'Enter the password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get rememberMe => 'Keep me signed in on this phone';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get forgotPasswordBody =>
      'Contact your ALALAY administrator to reset the store password.';

  @override
  String get signInButton => 'Sign in';

  @override
  String get usernameRequired => 'Enter the username.';

  @override
  String get passwordRequired => 'Enter the password.';

  @override
  String get signInFailedTitle => 'Could not sign in';

  @override
  String get signInWrong => 'Wrong username or password.';

  @override
  String get signInSuspended =>
      'This store account is suspended. Contact your ALALAY administrator.';

  @override
  String get dutyTitle => 'Who is on duty?';

  @override
  String get dutyIntro =>
      'Type your full name. It is saved with every discount you record.';

  @override
  String dutyNow(String name) {
    return 'On duty now: $name';
  }

  @override
  String get dutyProceed => 'Proceed';

  @override
  String get dutySignOut => 'Use another store account';

  @override
  String get cashierNameLabel => 'Enter your full name';

  @override
  String get cashierNameRequired => 'Enter your full name.';

  @override
  String cashierNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String get verifyTitle => 'Verify card';

  @override
  String get verifyTabScan => 'Scan ID';

  @override
  String get verifyTabType => 'Enter ID number';

  @override
  String get scanCameraSemantics =>
      'Camera for scanning the QR code on the card';

  @override
  String get scanChecking => 'Checking the card…';

  @override
  String get scanTorch => 'Flashlight';

  @override
  String get scanStep1 => 'Ask for the Senior Citizen or PWD card.';

  @override
  String get scanStep2 => 'Point the camera at the QR code.';

  @override
  String get scanStep3 => 'Hold still until the result appears.';

  @override
  String get scanPermissionDenied =>
      'Camera access is turned off. Allow camera access for ALALAY in the phone settings, or enter the ID number instead.';

  @override
  String get scanUnsupported =>
      'This phone cannot scan QR codes. Enter the ID number instead.';

  @override
  String get scanCameraFailed =>
      'The camera could not start. Enter the ID number instead.';

  @override
  String get typeTitle => 'Type the ID number';

  @override
  String get typeIntro =>
      'Use this when the QR code will not scan. The SC- or PWD- at the start tells the card type.';

  @override
  String get idNumberLabel => 'ID number';

  @override
  String get idNumberRequired => 'Enter the ID number.';

  @override
  String idNumberFormat(String sc, String pwd) {
    return 'Use the format $sc or $pwd.';
  }

  @override
  String get verifyIdButton => 'Verify ID';

  @override
  String get verifyChecking => 'Checking the card';

  @override
  String get resultTitle => 'Card check';

  @override
  String get resultValidTitle => 'Valid card';

  @override
  String get resultValidBody => 'You can continue to the transaction.';

  @override
  String get resultNotValidTitle => 'Not valid';

  @override
  String get reasonNotRegistered =>
      'This ID number is not registered in ALALAY.';

  @override
  String get reasonInactive => 'This card is inactive.';

  @override
  String get reasonRevoked => 'This card was revoked.';

  @override
  String get reasonExpired => 'This card has expired.';

  @override
  String reasonExpiredOn(String date) {
    return 'This card expired on $date.';
  }

  @override
  String get resultUnreadableTitle => 'QR code not readable';

  @override
  String get resultUnreadableBody =>
      'The QR code has no ALALAY ID number. Scan the QR code again or type the ID number.';

  @override
  String get resultNetworkTitle => 'Could not check the card';

  @override
  String get resultCardholder => 'Cardholder';

  @override
  String get resultCardType => 'Card type';

  @override
  String get resultCardNumber => 'Card number';

  @override
  String maskedNumberSemantics(String last) {
    return 'partly hidden, ends in $last';
  }

  @override
  String get resultValidUntil => 'Valid until';

  @override
  String get resultNoExpiry => 'No expiry date';

  @override
  String get resultNumberChecked => 'Number checked';

  @override
  String get resultContinue => 'Continue to transaction';

  @override
  String get resultVerifyAnother => 'Verify another card';

  @override
  String get resultScanAgain => 'Scan again';

  @override
  String get resultEnterId => 'Enter ID';

  @override
  String get labelReference => 'Reference';

  @override
  String get labelPurchase => 'Purchase amount';

  @override
  String get labelDiscount => 'Discount';

  @override
  String get labelDiscountType => 'Discount type';

  @override
  String get labelCategories => 'Item categories';

  @override
  String get labelStatus => 'Status';

  @override
  String get labelDateTime => 'Date and time';

  @override
  String get labelCashier => 'Cashier';

  @override
  String get labelEstablishment => 'Establishment';

  @override
  String get labelOrNumber => 'OR number';

  @override
  String get valueNotRead => 'Not read';

  @override
  String get valueForReview => 'For review';

  @override
  String get captureTitle => 'Receipt photo';

  @override
  String get captureFrameHint => 'Fit the whole receipt inside the frame';

  @override
  String get captureTips =>
      'Lay it flat in good light. The total and discount lines must be readable.';

  @override
  String get captureTakePhoto => 'Take photo';

  @override
  String get captureCameraDenied =>
      'Camera access is turned off. Allow camera access for ALALAY in the phone settings.';

  @override
  String get captureCameraFailed => 'The camera could not open. Try again.';

  @override
  String get captureCameraTitle => 'Camera not available';

  @override
  String get previewTitle => 'Receipt preview';

  @override
  String get previewPhotoSemantics => 'Receipt photo. Pinch to zoom.';

  @override
  String get previewRetake => 'Retake';

  @override
  String get previewRead => 'Read receipt';

  @override
  String get previewReading => 'Reading the receipt…';

  @override
  String get previewOnDevice => 'The receipt is read on this phone.';

  @override
  String get unclearTitle => 'The photo is not clear';

  @override
  String get unclearAgainTitle => 'The photo is still not clear';

  @override
  String get unclearRetakeBody => 'Take one more photo.';

  @override
  String get rescanReceipt => 'Rescan receipt';

  @override
  String get unclearAgainBody =>
      'Rescan the receipt, or continue with this photo and save it for review.';

  @override
  String get unclearContinue => 'Continue with this photo';

  @override
  String get unclearTooDark => 'It is too dark. Move to better light.';

  @override
  String get unclearTooBright =>
      'It is too bright or has glare. Keep direct light off the receipt.';

  @override
  String get unclearTooSmall =>
      'The photo is too small. Move closer so the receipt fills the frame.';

  @override
  String get unclearUnreadable => 'The photo could not be opened.';

  @override
  String get unclearNotEnoughText =>
      'Not enough text could be read. Fit the whole receipt in the frame and hold still.';

  @override
  String get unclearValuesMissing =>
      'The total, the discount or its rate (5% or 20%) could not be found. Make sure these lines are in the photo.';

  @override
  String get unclearDiscountAboveTotal =>
      'The values read do not add up. Take the photo again.';

  @override
  String get checkTitle => 'Check before saving';

  @override
  String get checkBody =>
      'Compare these values with the paper receipt. If one is wrong, rescan the receipt.';

  @override
  String get checkPurchaseHelper =>
      'The purchase amount is the total before the discount.';

  @override
  String get checkCategoriesSuggested =>
      'No item name was recognized, so the category is based on the store type.';

  @override
  String get checkPhotoAttached => 'The photo is saved with this record.';

  @override
  String get checkViewPhoto => 'View photo';

  @override
  String get checkSave => 'Save Transaction';

  @override
  String get checkSaving => 'Saving';

  @override
  String get checkNeedsReviewTitle => 'Will be saved for review';

  @override
  String get checkUnclearBody =>
      'The photo is still not clear. The review team will read the values from the photo. Until then they are not shown or counted.';

  @override
  String get checkSaveForReview => 'Save for review';

  @override
  String get checkStillWrong => 'Still wrong? Save for review';

  @override
  String get checkWrongTitle => 'Save for review?';

  @override
  String get checkWrongBody =>
      'Do this only if the values are still wrong after rescanning. The review team will read the amounts from the photo. Until then they are not shown or counted.';

  @override
  String get reviewMixed => 'This receipt has both 5% and 20% discounts.';

  @override
  String get reviewUnclear => 'The photo is not clear.';

  @override
  String get reviewWrongValues =>
      'The cashier reported that the values were read wrong.';

  @override
  String get reviewNext =>
      'The review team will check this record against the photo.';

  @override
  String get saveFailedTitle => 'Not saved';

  @override
  String get saveOfflineBody =>
      'The connection was lost. Save again when it is back. The receipt will not be saved twice.';

  @override
  String get saveCardExpired =>
      'The card expired before saving. Nothing was saved.';

  @override
  String get saveCardNotValid =>
      'The card is no longer valid in ALALAY. Nothing was saved.';

  @override
  String get saveDuplicateReceipt =>
      'This receipt number was already recorded at this store.';

  @override
  String get savePhotoProblem =>
      'The receipt photo could not be sent. Rescan the receipt, then save again.';

  @override
  String get changeCashier => 'Change cashier';

  @override
  String get savedTitle => 'Saved';

  @override
  String savedReference(String reference) {
    return 'Reference $reference';
  }

  @override
  String get savedSummary => 'Summary';

  @override
  String get viewDetails => 'View details';

  @override
  String get captureLostPhotoTitle => 'Take the photo again';

  @override
  String get captureLostPhotoBody =>
      'ALALAY closed while the camera was open. That photo was not kept, because it cannot be matched to this card check.';

  @override
  String get checkPhotoTitle => 'Receipt photo';

  @override
  String get homeOnDuty => 'Cashier on duty';

  @override
  String get homeTodayCount => 'Today\'s transactions';

  @override
  String get homeTodayDiscount => 'Total discounts issued';

  @override
  String get homeToday => 'Today';

  @override
  String get homeVerifyCard => 'Verify card';

  @override
  String get homeTodayEmpty => 'No transactions yet today.';

  @override
  String get homeTodayError => 'Today\'s transactions could not be loaded.';

  @override
  String homeChartTitle(int days) {
    return 'Discounts per day, last $days days';
  }

  @override
  String homeChartEmpty(int days) {
    return 'No discounts recorded in the last $days days.';
  }

  @override
  String homeChartDay(String day, String sc, String pwd) {
    return '$day: Senior Citizen $sc, PWD $pwd.';
  }

  @override
  String transactionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '$count transaction',
    );
    return '$_temp0';
  }

  @override
  String receiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receipts',
      one: '$count receipt',
    );
    return '$_temp0';
  }

  @override
  String totalLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receipts for review are not in this total.',
      one: '$count receipt for review is not in this total.',
    );
    return '$_temp0';
  }

  @override
  String get historyTabReceipts => 'Receipts';

  @override
  String get historyTabDiscounts => 'Discount History';

  @override
  String get historySearchReceipts => 'Reference, OR or name';

  @override
  String get historySearchDiscounts => 'Name, ID or reference';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get historyDateRange => 'Date range';

  @override
  String get historyCardType => 'Card type';

  @override
  String get historyStatus => 'Status';

  @override
  String get filterAll => 'All';

  @override
  String get filterToday => 'Today';

  @override
  String get filterLast7 => 'Last 7 days';

  @override
  String get filterLast30 => 'Last 30 days';

  @override
  String get filterCustom => 'Choose dates';

  @override
  String get filterClear => 'Clear filters';

  @override
  String get filterDatesTitle => 'Show dates';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String historyDayTotal(String amount) {
    return '$amount discounts';
  }

  @override
  String get historyEmpty =>
      'No transactions yet. Saved discounts appear here.';

  @override
  String get historyNoMatch => 'No transactions match the search or filters.';

  @override
  String get receiptsEmpty => 'No receipt photos yet.';

  @override
  String get receiptsNoMatch => 'No receipts match the search or dates.';

  @override
  String receiptOrNumber(String number) {
    return 'OR $number';
  }

  @override
  String historyWindowNote(int days) {
    return 'Showing the last $days days.';
  }

  @override
  String get detailsTitle => 'Transaction details';

  @override
  String get detailsNotFoundTitle => 'Transaction not found';

  @override
  String get detailsNotFoundBody =>
      'Your store has no record with this reference number.';

  @override
  String get detailsViewReceipt => 'View receipt photo';

  @override
  String get receiptTitle => 'Digital receipt';

  @override
  String get receiptLinked => 'Linked transaction';

  @override
  String get receiptPhotoError => 'The receipt photo could not be loaded.';

  @override
  String get receiptPhotoMissing => 'This record has no receipt photo.';

  @override
  String get receiptPhotoLoading => 'Loading the receipt photo';

  @override
  String get settingsCashierAccount => 'Cashier account';

  @override
  String get settingsEstablishment => 'Establishment details';

  @override
  String get settingsName => 'Name';

  @override
  String get settingsBranch => 'Branch';

  @override
  String get settingsBranchCode => 'Branch code';

  @override
  String get settingsType => 'Type';

  @override
  String get settingsLanguage => 'Display language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFilipino => 'Filipino';

  @override
  String get settingsLanguageNote => 'Saved on this phone.';

  @override
  String get settingsChangeCashierBody =>
      'Type the name of the cashier now on duty.';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsPrivacyMasked =>
      'Card numbers are always shown partly hidden. The full number is used only to check the card and save the discount, and is not kept on this phone.';

  @override
  String get settingsPrivacyPhotoKept =>
      'Receipt photos are saved with the record so the review team can check it.';

  @override
  String get settingsPrivacyOnDevice =>
      'Receipts are read on this phone. Card checks that fail are not saved.';

  @override
  String get logoutButton => 'Log out';

  @override
  String get logoutTitle => 'Log out?';

  @override
  String get logoutBody => 'You will need to sign in again to use ALALAY.';

  @override
  String get unconfirmedTitle => 'A save was not confirmed';

  @override
  String get unconfirmedBody =>
      'The last save for this card got no answer. Finish it first, so the receipt is recorded only once.';

  @override
  String get unconfirmedFinish => 'Finish saving';

  @override
  String get unconfirmedRemove => 'Remove this save';

  @override
  String get unconfirmedRemoveTitle => 'Remove this save?';

  @override
  String get unconfirmedRemoveBody =>
      'Remove it only if the sale was cancelled. If ALALAY already recorded it, it stays in Transactions.';

  @override
  String get unconfirmedRemoveConfirm => 'Remove';

  @override
  String get unconfirmedOffline =>
      'The connection was lost again. Tap Finish saving when it is back. The receipt will not be saved twice.';

  @override
  String get unconfirmedPhotoGone =>
      'That save did not reach ALALAY, and its photo is no longer on this phone. Continue to transaction to record the receipt again.';
}
