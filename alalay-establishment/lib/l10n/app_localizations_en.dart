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
  String get confirm => 'Confirm';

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
  String get flagOverBnpcCap => 'Over the weekly BNPC limit';

  @override
  String get flagOverBnpcCapBody =>
      'This 5% discount went past the cardholder\'s weekly BNPC limit. It was saved and marked for the review team.';

  @override
  String get flagUnusualFrequency => 'Card used more often than usual';

  @override
  String get flagUnusualFrequencyBody =>
      'This card was used many times in a short time. It was saved and marked for the review team.';

  @override
  String get flagOther => 'Marked for review';

  @override
  String get flagOtherBody => 'The review team will look at this record.';

  @override
  String get pinTitle => 'Enter the store PIN';

  @override
  String get pinBody => 'The store PIN protects the cashier list.';

  @override
  String get pinLabel => 'PIN';

  @override
  String pinLengthError(int min, int max) {
    return 'Enter $min to $max digits.';
  }

  @override
  String get pinWrong => 'Wrong PIN.';

  @override
  String pinWrongTriesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wrong PIN. $count tries left.',
      one: 'Wrong PIN. $count try left.',
    );
    return '$_temp0';
  }

  @override
  String pinLocked(int seconds) {
    return 'Too many wrong tries. Try again in $seconds s.';
  }

  @override
  String get pinChecking => 'Checking the PIN';

  @override
  String get ok => 'OK';

  @override
  String get save => 'Save';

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
      'Choose your name from the list. It is saved with every discount you record.';

  @override
  String get dutyProceed => 'Proceed';

  @override
  String get dutyChooseFirst => 'Choose your name first.';

  @override
  String get dutyEmptyTitle => 'No cashiers yet';

  @override
  String get dutyEmptyBody =>
      'Add the cashiers of this store. You need the store PIN.';

  @override
  String get dutyAddCashier => 'Add cashier';

  @override
  String get dutyEditList => 'Edit cashier list';

  @override
  String get dutySignOut => 'Use another store account';

  @override
  String get dutyLoadError => 'Could not load the cashier list.';

  @override
  String get cashierListTitle => 'Cashier list';

  @override
  String get cashierListIntro =>
      'The names cashiers choose from when they start their shift.';

  @override
  String get cashierListEmpty => 'The list is empty. Add at least one cashier.';

  @override
  String get cashierRenameTitle => 'Rename cashier';

  @override
  String cashierRenameTooltip(String name) {
    return 'Rename $name';
  }

  @override
  String cashierRemoveTooltip(String name) {
    return 'Remove $name';
  }

  @override
  String get cashierRemoveTitle => 'Remove cashier?';

  @override
  String cashierRemoveBody(String name) {
    return '$name will be removed from the list.';
  }

  @override
  String get cashierRemove => 'Remove';

  @override
  String get cashierNameLabel => 'Cashier name';

  @override
  String get cashierNameRequired => 'Enter a name.';

  @override
  String cashierNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String get cashierNameDuplicate => 'This name is already on the list.';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String get discardBody => 'Your edits to the cashier list are not saved.';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get discard => 'Discard';

  @override
  String get cashierListNotSaved => 'Not saved';

  @override
  String get cashierListNeedsConnection =>
      'Changing the cashier list needs a connection.';

  @override
  String get pinRequired => 'Enter the store PIN again.';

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
  String get scanStep1 =>
      'Ask for the Senior Citizen or PWD ID, or the QR code in the cardholder\'s ALALAY app.';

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
  String get resultExpiredTitle => 'Expired card';

  @override
  String get resultExpiredBody =>
      'This card can no longer be used for a discount. The cardholder can renew it at OSCA (senior citizens) or PDAO (PWD).';

  @override
  String get resultNotFoundTitle => 'Card not found';

  @override
  String get resultNotFoundBody =>
      'This ID number is not in the ALALAY registry. Check the number and try again.';

  @override
  String get resultInactiveTitle => 'Inactive card';

  @override
  String get resultInactiveBody =>
      'This card is not active in ALALAY and cannot be used for a discount.';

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
  String get resultExpiredOn => 'Expired on';

  @override
  String get resultBarangay => 'Barangay';

  @override
  String get resultBnpcUsed => 'BNPC discount used this week';

  @override
  String resultBnpcUsedValue(String used, String cap) {
    return '$used of $cap';
  }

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
  String get labelValues => 'Values';

  @override
  String get valuesCorrected => 'Changed by the cashier';

  @override
  String get valuesAsRead => 'As read from the receipt';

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
  String get unclearTypeBody =>
      'Type the values from the paper receipt. The record will be saved for review with this photo.';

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
      'The total or the discount could not be found. Make sure both lines are in the photo.';

  @override
  String get unclearDiscountAboveTotal =>
      'The values read do not add up. Take the photo again.';

  @override
  String get typeValues => 'Type the values';

  @override
  String get retakePhoto => 'Retake photo';

  @override
  String get checkTitle => 'Check before saving';

  @override
  String get checkBody =>
      'The cardholder will see this record in their ALALAY history.';

  @override
  String get checkTypedTitle => 'Values typed by the cashier';

  @override
  String get checkTypedBody =>
      'The photo was not clear. Type the values from the paper receipt. This record will be saved for review.';

  @override
  String get checkPurchaseHelper =>
      'Total of the items covered by the discount, before the discount.';

  @override
  String get checkPurchaseEstimated =>
      'No subtotal was printed, so this is the amount due plus the discount. Check it against the receipt.';

  @override
  String get checkDiscountHelper => 'As printed on the receipt.';

  @override
  String get checkCategoriesSuggested =>
      'Suggested from the store type. Change it if needed.';

  @override
  String get checkCategoriesFromReceipt =>
      'Read from the item names on the receipt. Change it if needed.';

  @override
  String get checkCorrected => 'Changed by cashier';

  @override
  String get checkPhotoAttached => 'The photo is saved with this record.';

  @override
  String get checkPhotoValuesOnly =>
      'Only the values are saved; the photo is deleted from this phone.';

  @override
  String get checkViewPhoto => 'View photo';

  @override
  String get checkSave => 'Save Transaction';

  @override
  String get checkSaving => 'Saving';

  @override
  String get checkNeedsReviewTitle => 'Will be saved for review';

  @override
  String get checkNeedsReviewMixed =>
      'This receipt has both 5% and 20% discounts.';

  @override
  String get checkNeedsReviewTyped =>
      'The values were typed because the photo was not clear.';

  @override
  String get checkNeedsReviewMultiple =>
      'The receipt shows more than one 20% discount line.';

  @override
  String checkBnpcBody(String cap, String used) {
    return 'This 5% discount goes past the weekly BNPC limit of $cap (already used this week: $used). You can still save; the record will be marked.';
  }

  @override
  String get checkErrorTitle => 'Check the values';

  @override
  String get ruleTotalMissing => 'Enter the purchase amount.';

  @override
  String get ruleDiscountMissing => 'Enter the discount.';

  @override
  String get ruleDiscountAboveTotal =>
      'The discount cannot be more than the purchase amount.';

  @override
  String get ruleDiscountTypeMissing => 'Choose the discount type.';

  @override
  String get ruleSingleCard => 'One transaction can use only one card.';

  @override
  String get amountInvalid => 'Enter an amount, for example 1250.00.';

  @override
  String get saveFailedTitle => 'Not saved';

  @override
  String get saveOfflineBody =>
      'The connection was lost. Tap Save Transaction again when it is back. The receipt will not be saved twice.';

  @override
  String get saveCardExpired =>
      'The card expired before saving. Nothing was saved.';

  @override
  String get saveCardNotValid =>
      'The card is no longer valid in ALALAY. Nothing was saved.';

  @override
  String get saveUnknownCashier =>
      'The cashier on duty is no longer on the store list. Choose the cashier again, then save.';

  @override
  String get saveDuplicateReceipt =>
      'This receipt number was already recorded at this store.';

  @override
  String get changeCashier => 'Change cashier';

  @override
  String get savedTitle => 'Saved';

  @override
  String savedReference(String reference) {
    return 'Reference $reference';
  }

  @override
  String get savedNeedsReviewBody =>
      'The review team will check this record. The discount is recorded.';

  @override
  String get savedPhotoPending =>
      'The receipt photo will be uploaded when the connection is back.';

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
  String get savedPhotoPendingTitle => 'Photo waiting to upload';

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
  String get historyTitle => 'Transactions';

  @override
  String get historyTabReceipts => 'Receipts';

  @override
  String get historyTabDiscounts => 'Discount History';

  @override
  String get historySearchReceipts => 'Reference, OR or name';

  @override
  String get historySearchDiscounts => 'Name, ID or reference';

  @override
  String get historySearchLabel => 'Search';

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
      'It may be older than the saved history, or ALALAY could not be reached. Try again later.';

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
  String get settingsChangeCashierBody => 'Choose who is on duty now.';

  @override
  String get settingsCashierListBody =>
      'Add, rename or remove cashiers. Needs the store PIN.';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsPrivacyMasked =>
      'Card numbers are always shown partly hidden. The full number is used only to check the card and save the discount, and is not kept on this phone.';

  @override
  String get settingsPrivacyPhotoKept =>
      'Receipt photos are saved with the record so the review team can check it.';

  @override
  String get settingsPrivacyPhotoDeleted =>
      'Receipt photos are deleted after the values are read. Only the values are saved.';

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
  String get unconfirmedUnknownCashier =>
      'The cashier of this save is no longer on the store list. Nothing was saved. Continue to transaction to record the receipt again.';
}
