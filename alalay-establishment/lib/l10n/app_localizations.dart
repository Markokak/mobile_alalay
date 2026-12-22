import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fil.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fil'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'ALALAY'**
  String get appName;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @errorOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'You are offline'**
  String get errorOfflineTitle;

  /// No description provided for @errorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorTitle;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach ALALAY. Check the internet connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'ALALAY took too long to answer. Try again.'**
  String get errorTimeout;

  /// No description provided for @errorSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Sign in again.'**
  String get errorSessionEnded;

  /// No description provided for @errorNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This account cannot do that.'**
  String get errorNotAllowed;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'The record was not found.'**
  String get errorNotFound;

  /// No description provided for @errorInvalid.
  ///
  /// In en, this message translates to:
  /// **'Some details were not accepted. Check them and try again.'**
  String get errorInvalid;

  /// No description provided for @errorLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a while and try again.'**
  String get errorLocked;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Wait a moment and try again.'**
  String get errorRateLimited;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'ALALAY had a problem. Try again in a moment.'**
  String get errorServer;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errorGeneric;

  /// No description provided for @staleOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get staleOfflineTitle;

  /// No description provided for @staleErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh'**
  String get staleErrorTitle;

  /// No description provided for @staleSavedOn.
  ///
  /// In en, this message translates to:
  /// **'Showing what was saved on {date}.'**
  String staleSavedOn(String date);

  /// No description provided for @staleSaved.
  ///
  /// In en, this message translates to:
  /// **'Showing what was saved on this phone.'**
  String get staleSaved;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get navVerify;

  /// No description provided for @navTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get navTransactions;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @cardTypeSc.
  ///
  /// In en, this message translates to:
  /// **'Senior Citizen'**
  String get cardTypeSc;

  /// No description provided for @cardTypePwd.
  ///
  /// In en, this message translates to:
  /// **'PWD'**
  String get cardTypePwd;

  /// No description provided for @cardTypePwdLong.
  ///
  /// In en, this message translates to:
  /// **'Person with Disability'**
  String get cardTypePwdLong;

  /// No description provided for @cardTypeSemantics.
  ///
  /// In en, this message translates to:
  /// **'{type} card'**
  String cardTypeSemantics(String type);

  /// No description provided for @discountTwenty.
  ///
  /// In en, this message translates to:
  /// **'20%'**
  String get discountTwenty;

  /// No description provided for @discountFive.
  ///
  /// In en, this message translates to:
  /// **'5% BNPC'**
  String get discountFive;

  /// No description provided for @discountMixed.
  ///
  /// In en, this message translates to:
  /// **'20% and 5%'**
  String get discountMixed;

  /// No description provided for @discountTwentyLong.
  ///
  /// In en, this message translates to:
  /// **'20% senior citizen or PWD discount'**
  String get discountTwentyLong;

  /// No description provided for @discountFiveLong.
  ///
  /// In en, this message translates to:
  /// **'5% BNPC discount'**
  String get discountFiveLong;

  /// No description provided for @discountMixedLong.
  ///
  /// In en, this message translates to:
  /// **'20% and 5% on one receipt'**
  String get discountMixedLong;

  /// No description provided for @receiptRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get receiptRecorded;

  /// No description provided for @receiptNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get receiptNeedsReview;

  /// No description provided for @businessPharmacy.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy'**
  String get businessPharmacy;

  /// No description provided for @businessGrocery.
  ///
  /// In en, this message translates to:
  /// **'Grocery'**
  String get businessGrocery;

  /// No description provided for @businessRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get businessRestaurant;

  /// No description provided for @businessOther.
  ///
  /// In en, this message translates to:
  /// **'Other store'**
  String get businessOther;

  /// No description provided for @categoryMedicine.
  ///
  /// In en, this message translates to:
  /// **'Medicine'**
  String get categoryMedicine;

  /// No description provided for @categoryBnpc.
  ///
  /// In en, this message translates to:
  /// **'Basic necessities (BNPC)'**
  String get categoryBnpc;

  /// No description provided for @categoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get categoryFood;

  /// No description provided for @categoryGeneral.
  ///
  /// In en, this message translates to:
  /// **'General goods'**
  String get categoryGeneral;

  /// No description provided for @flagOverBnpcCap.
  ///
  /// In en, this message translates to:
  /// **'Over the weekly BNPC limit'**
  String get flagOverBnpcCap;

  /// No description provided for @flagOverBnpcCapBody.
  ///
  /// In en, this message translates to:
  /// **'This 5% discount went past the cardholder\'s weekly BNPC limit. It was saved and marked for the review team.'**
  String get flagOverBnpcCapBody;

  /// No description provided for @flagUnusualFrequency.
  ///
  /// In en, this message translates to:
  /// **'Card used more often than usual'**
  String get flagUnusualFrequency;

  /// No description provided for @flagUnusualFrequencyBody.
  ///
  /// In en, this message translates to:
  /// **'This card was used many times in a short time. It was saved and marked for the review team.'**
  String get flagUnusualFrequencyBody;

  /// No description provided for @flagOther.
  ///
  /// In en, this message translates to:
  /// **'Marked for review'**
  String get flagOther;

  /// No description provided for @flagOtherBody.
  ///
  /// In en, this message translates to:
  /// **'The review team will look at this record.'**
  String get flagOtherBody;

  /// No description provided for @pinTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the store PIN'**
  String get pinTitle;

  /// No description provided for @pinBody.
  ///
  /// In en, this message translates to:
  /// **'The store PIN protects the cashier list.'**
  String get pinBody;

  /// No description provided for @pinLabel.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get pinLabel;

  /// No description provided for @pinLengthError.
  ///
  /// In en, this message translates to:
  /// **'Enter {min} to {max} digits.'**
  String pinLengthError(int min, int max);

  /// No description provided for @pinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN.'**
  String get pinWrong;

  /// No description provided for @pinWrongTriesLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Wrong PIN. {count} try left.} other{Wrong PIN. {count} tries left.}}'**
  String pinWrongTriesLeft(int count);

  /// No description provided for @pinLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong tries. Try again in {seconds} s.'**
  String pinLocked(int seconds);

  /// No description provided for @pinChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the PIN'**
  String get pinChecking;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @signInStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String signInStep(int step, int total);

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your store'**
  String get signInTitle;

  /// No description provided for @signInIntro.
  ///
  /// In en, this message translates to:
  /// **'Use the store account from your ALALAY administrator.'**
  String get signInIntro;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// No description provided for @usernameHint.
  ///
  /// In en, this message translates to:
  /// **'Store username'**
  String get usernameHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the password'**
  String get passwordHint;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @rememberMe.
  ///
  /// In en, this message translates to:
  /// **'Keep me signed in on this phone'**
  String get rememberMe;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @forgotPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Contact your ALALAY administrator to reset the store password.'**
  String get forgotPasswordBody;

  /// No description provided for @signInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInButton;

  /// No description provided for @usernameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the username.'**
  String get usernameRequired;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the password.'**
  String get passwordRequired;

  /// No description provided for @signInFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in'**
  String get signInFailedTitle;

  /// No description provided for @signInWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong username or password.'**
  String get signInWrong;

  /// No description provided for @signInSuspended.
  ///
  /// In en, this message translates to:
  /// **'This store account is suspended. Contact your ALALAY administrator.'**
  String get signInSuspended;

  /// No description provided for @dutyTitle.
  ///
  /// In en, this message translates to:
  /// **'Who is on duty?'**
  String get dutyTitle;

  /// No description provided for @dutyIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose your name from the list. It is saved with every discount you record.'**
  String get dutyIntro;

  /// No description provided for @dutyProceed.
  ///
  /// In en, this message translates to:
  /// **'Proceed'**
  String get dutyProceed;

  /// No description provided for @dutyChooseFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose your name first.'**
  String get dutyChooseFirst;

  /// No description provided for @dutyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No cashiers yet'**
  String get dutyEmptyTitle;

  /// No description provided for @dutyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add the cashiers of this store. You need the store PIN.'**
  String get dutyEmptyBody;

  /// No description provided for @dutyAddCashier.
  ///
  /// In en, this message translates to:
  /// **'Add cashier'**
  String get dutyAddCashier;

  /// No description provided for @dutyEditList.
  ///
  /// In en, this message translates to:
  /// **'Edit cashier list'**
  String get dutyEditList;

  /// No description provided for @dutySignOut.
  ///
  /// In en, this message translates to:
  /// **'Use another store account'**
  String get dutySignOut;

  /// No description provided for @dutyLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the cashier list.'**
  String get dutyLoadError;

  /// No description provided for @cashierListTitle.
  ///
  /// In en, this message translates to:
  /// **'Cashier list'**
  String get cashierListTitle;

  /// No description provided for @cashierListIntro.
  ///
  /// In en, this message translates to:
  /// **'The names cashiers choose from when they start their shift.'**
  String get cashierListIntro;

  /// No description provided for @cashierListEmpty.
  ///
  /// In en, this message translates to:
  /// **'The list is empty. Add at least one cashier.'**
  String get cashierListEmpty;

  /// No description provided for @cashierRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename cashier'**
  String get cashierRenameTitle;

  /// No description provided for @cashierRenameTooltip.
  ///
  /// In en, this message translates to:
  /// **'Rename {name}'**
  String cashierRenameTooltip(String name);

  /// No description provided for @cashierRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String cashierRemoveTooltip(String name);

  /// No description provided for @cashierRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove cashier?'**
  String get cashierRemoveTitle;

  /// No description provided for @cashierRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will be removed from the list.'**
  String cashierRemoveBody(String name);

  /// No description provided for @cashierRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get cashierRemove;

  /// No description provided for @cashierNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Cashier name'**
  String get cashierNameLabel;

  /// No description provided for @cashierNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get cashierNameRequired;

  /// No description provided for @cashierNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String cashierNameTooLong(int max);

  /// No description provided for @cashierNameDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This name is already on the list.'**
  String get cashierNameDuplicate;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'Your edits to the cashier list are not saved.'**
  String get discardBody;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @cashierListNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved'**
  String get cashierListNotSaved;

  /// No description provided for @cashierListNeedsConnection.
  ///
  /// In en, this message translates to:
  /// **'Changing the cashier list needs a connection.'**
  String get cashierListNeedsConnection;

  /// No description provided for @pinRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the store PIN again.'**
  String get pinRequired;

  /// No description provided for @verifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify card'**
  String get verifyTitle;

  /// No description provided for @verifyTabScan.
  ///
  /// In en, this message translates to:
  /// **'Scan ID'**
  String get verifyTabScan;

  /// No description provided for @verifyTabType.
  ///
  /// In en, this message translates to:
  /// **'Enter ID number'**
  String get verifyTabType;

  /// No description provided for @scanCameraSemantics.
  ///
  /// In en, this message translates to:
  /// **'Camera for scanning the QR code on the card'**
  String get scanCameraSemantics;

  /// No description provided for @scanChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the card…'**
  String get scanChecking;

  /// No description provided for @scanTorch.
  ///
  /// In en, this message translates to:
  /// **'Flashlight'**
  String get scanTorch;

  /// No description provided for @scanStep1.
  ///
  /// In en, this message translates to:
  /// **'Ask for the Senior Citizen or PWD ID, or the QR code in the cardholder\'s ALALAY app.'**
  String get scanStep1;

  /// No description provided for @scanStep2.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the QR code.'**
  String get scanStep2;

  /// No description provided for @scanStep3.
  ///
  /// In en, this message translates to:
  /// **'Hold still until the result appears.'**
  String get scanStep3;

  /// No description provided for @scanPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera access is turned off. Allow camera access for ALALAY in the phone settings, or enter the ID number instead.'**
  String get scanPermissionDenied;

  /// No description provided for @scanUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This phone cannot scan QR codes. Enter the ID number instead.'**
  String get scanUnsupported;

  /// No description provided for @scanCameraFailed.
  ///
  /// In en, this message translates to:
  /// **'The camera could not start. Enter the ID number instead.'**
  String get scanCameraFailed;

  /// No description provided for @typeTitle.
  ///
  /// In en, this message translates to:
  /// **'Type the ID number'**
  String get typeTitle;

  /// No description provided for @typeIntro.
  ///
  /// In en, this message translates to:
  /// **'Use this when the QR code will not scan. The SC- or PWD- at the start tells the card type.'**
  String get typeIntro;

  /// No description provided for @idNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'ID number'**
  String get idNumberLabel;

  /// No description provided for @idNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the ID number.'**
  String get idNumberRequired;

  /// No description provided for @idNumberFormat.
  ///
  /// In en, this message translates to:
  /// **'Use the format {sc} or {pwd}.'**
  String idNumberFormat(String sc, String pwd);

  /// No description provided for @verifyIdButton.
  ///
  /// In en, this message translates to:
  /// **'Verify ID'**
  String get verifyIdButton;

  /// No description provided for @verifyChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the card'**
  String get verifyChecking;

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'Card check'**
  String get resultTitle;

  /// No description provided for @resultValidTitle.
  ///
  /// In en, this message translates to:
  /// **'Valid card'**
  String get resultValidTitle;

  /// No description provided for @resultValidBody.
  ///
  /// In en, this message translates to:
  /// **'You can continue to the transaction.'**
  String get resultValidBody;

  /// No description provided for @resultExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Expired card'**
  String get resultExpiredTitle;

  /// No description provided for @resultExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'This card can no longer be used for a discount. The cardholder can renew it at OSCA (senior citizens) or PDAO (PWD).'**
  String get resultExpiredBody;

  /// No description provided for @resultNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Card not found'**
  String get resultNotFoundTitle;

  /// No description provided for @resultNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'This ID number is not in the ALALAY registry. Check the number and try again.'**
  String get resultNotFoundBody;

  /// No description provided for @resultInactiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Inactive card'**
  String get resultInactiveTitle;

  /// No description provided for @resultInactiveBody.
  ///
  /// In en, this message translates to:
  /// **'This card is not active in ALALAY and cannot be used for a discount.'**
  String get resultInactiveBody;

  /// No description provided for @resultUnreadableTitle.
  ///
  /// In en, this message translates to:
  /// **'QR code not readable'**
  String get resultUnreadableTitle;

  /// No description provided for @resultUnreadableBody.
  ///
  /// In en, this message translates to:
  /// **'The QR code has no ALALAY ID number. Scan the QR code again or type the ID number.'**
  String get resultUnreadableBody;

  /// No description provided for @resultNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not check the card'**
  String get resultNetworkTitle;

  /// No description provided for @resultCardholder.
  ///
  /// In en, this message translates to:
  /// **'Cardholder'**
  String get resultCardholder;

  /// No description provided for @resultCardType.
  ///
  /// In en, this message translates to:
  /// **'Card type'**
  String get resultCardType;

  /// No description provided for @resultCardNumber.
  ///
  /// In en, this message translates to:
  /// **'Card number'**
  String get resultCardNumber;

  /// No description provided for @maskedNumberSemantics.
  ///
  /// In en, this message translates to:
  /// **'partly hidden, ends in {last}'**
  String maskedNumberSemantics(String last);

  /// No description provided for @resultValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until'**
  String get resultValidUntil;

  /// No description provided for @resultNoExpiry.
  ///
  /// In en, this message translates to:
  /// **'No expiry date'**
  String get resultNoExpiry;

  /// No description provided for @resultExpiredOn.
  ///
  /// In en, this message translates to:
  /// **'Expired on'**
  String get resultExpiredOn;

  /// No description provided for @resultBarangay.
  ///
  /// In en, this message translates to:
  /// **'Barangay'**
  String get resultBarangay;

  /// No description provided for @resultBnpcUsed.
  ///
  /// In en, this message translates to:
  /// **'BNPC discount used this week'**
  String get resultBnpcUsed;

  /// No description provided for @resultBnpcUsedValue.
  ///
  /// In en, this message translates to:
  /// **'{used} of {cap}'**
  String resultBnpcUsedValue(String used, String cap);

  /// No description provided for @resultNumberChecked.
  ///
  /// In en, this message translates to:
  /// **'Number checked'**
  String get resultNumberChecked;

  /// No description provided for @resultContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue to transaction'**
  String get resultContinue;

  /// No description provided for @resultVerifyAnother.
  ///
  /// In en, this message translates to:
  /// **'Verify another card'**
  String get resultVerifyAnother;

  /// No description provided for @resultScanAgain.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get resultScanAgain;

  /// No description provided for @resultEnterId.
  ///
  /// In en, this message translates to:
  /// **'Enter ID'**
  String get resultEnterId;

  /// No description provided for @labelReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get labelReference;

  /// No description provided for @labelPurchase.
  ///
  /// In en, this message translates to:
  /// **'Purchase amount'**
  String get labelPurchase;

  /// No description provided for @labelDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get labelDiscount;

  /// No description provided for @labelDiscountType.
  ///
  /// In en, this message translates to:
  /// **'Discount type'**
  String get labelDiscountType;

  /// No description provided for @labelCategories.
  ///
  /// In en, this message translates to:
  /// **'Item categories'**
  String get labelCategories;

  /// No description provided for @labelStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get labelStatus;

  /// No description provided for @labelDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get labelDateTime;

  /// No description provided for @labelCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get labelCashier;

  /// No description provided for @labelEstablishment.
  ///
  /// In en, this message translates to:
  /// **'Establishment'**
  String get labelEstablishment;

  /// No description provided for @labelOrNumber.
  ///
  /// In en, this message translates to:
  /// **'OR number'**
  String get labelOrNumber;

  /// No description provided for @labelValues.
  ///
  /// In en, this message translates to:
  /// **'Values'**
  String get labelValues;

  /// No description provided for @valuesCorrected.
  ///
  /// In en, this message translates to:
  /// **'Changed by the cashier'**
  String get valuesCorrected;

  /// No description provided for @valuesAsRead.
  ///
  /// In en, this message translates to:
  /// **'As read from the receipt'**
  String get valuesAsRead;

  /// No description provided for @captureTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo'**
  String get captureTitle;

  /// No description provided for @captureFrameHint.
  ///
  /// In en, this message translates to:
  /// **'Fit the whole receipt inside the frame'**
  String get captureFrameHint;

  /// No description provided for @captureTips.
  ///
  /// In en, this message translates to:
  /// **'Lay it flat in good light. The total and discount lines must be readable.'**
  String get captureTips;

  /// No description provided for @captureTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get captureTakePhoto;

  /// No description provided for @captureCameraDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera access is turned off. Allow camera access for ALALAY in the phone settings.'**
  String get captureCameraDenied;

  /// No description provided for @captureCameraFailed.
  ///
  /// In en, this message translates to:
  /// **'The camera could not open. Try again.'**
  String get captureCameraFailed;

  /// No description provided for @captureCameraTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera not available'**
  String get captureCameraTitle;

  /// No description provided for @previewTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt preview'**
  String get previewTitle;

  /// No description provided for @previewPhotoSemantics.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo. Pinch to zoom.'**
  String get previewPhotoSemantics;

  /// No description provided for @previewRetake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get previewRetake;

  /// No description provided for @previewRead.
  ///
  /// In en, this message translates to:
  /// **'Read receipt'**
  String get previewRead;

  /// No description provided for @previewReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the receipt…'**
  String get previewReading;

  /// No description provided for @previewOnDevice.
  ///
  /// In en, this message translates to:
  /// **'The receipt is read on this phone.'**
  String get previewOnDevice;

  /// No description provided for @unclearTitle.
  ///
  /// In en, this message translates to:
  /// **'The photo is not clear'**
  String get unclearTitle;

  /// No description provided for @unclearAgainTitle.
  ///
  /// In en, this message translates to:
  /// **'The photo is still not clear'**
  String get unclearAgainTitle;

  /// No description provided for @unclearRetakeBody.
  ///
  /// In en, this message translates to:
  /// **'Take one more photo.'**
  String get unclearRetakeBody;

  /// No description provided for @unclearTypeBody.
  ///
  /// In en, this message translates to:
  /// **'Type the values from the paper receipt. The record will be saved for review with this photo.'**
  String get unclearTypeBody;

  /// No description provided for @unclearTooDark.
  ///
  /// In en, this message translates to:
  /// **'It is too dark. Move to better light.'**
  String get unclearTooDark;

  /// No description provided for @unclearTooBright.
  ///
  /// In en, this message translates to:
  /// **'It is too bright or has glare. Keep direct light off the receipt.'**
  String get unclearTooBright;

  /// No description provided for @unclearTooSmall.
  ///
  /// In en, this message translates to:
  /// **'The photo is too small. Move closer so the receipt fills the frame.'**
  String get unclearTooSmall;

  /// No description provided for @unclearUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be opened.'**
  String get unclearUnreadable;

  /// No description provided for @unclearNotEnoughText.
  ///
  /// In en, this message translates to:
  /// **'Not enough text could be read. Fit the whole receipt in the frame and hold still.'**
  String get unclearNotEnoughText;

  /// No description provided for @unclearValuesMissing.
  ///
  /// In en, this message translates to:
  /// **'The total or the discount could not be found. Make sure both lines are in the photo.'**
  String get unclearValuesMissing;

  /// No description provided for @unclearDiscountAboveTotal.
  ///
  /// In en, this message translates to:
  /// **'The values read do not add up. Take the photo again.'**
  String get unclearDiscountAboveTotal;

  /// No description provided for @typeValues.
  ///
  /// In en, this message translates to:
  /// **'Type the values'**
  String get typeValues;

  /// No description provided for @retakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Retake photo'**
  String get retakePhoto;

  /// No description provided for @checkTitle.
  ///
  /// In en, this message translates to:
  /// **'Check before saving'**
  String get checkTitle;

  /// No description provided for @checkBody.
  ///
  /// In en, this message translates to:
  /// **'The cardholder will see this record in their ALALAY history.'**
  String get checkBody;

  /// No description provided for @checkTypedTitle.
  ///
  /// In en, this message translates to:
  /// **'Values typed by the cashier'**
  String get checkTypedTitle;

  /// No description provided for @checkTypedBody.
  ///
  /// In en, this message translates to:
  /// **'The photo was not clear. Type the values from the paper receipt. This record will be saved for review.'**
  String get checkTypedBody;

  /// No description provided for @checkPurchaseHelper.
  ///
  /// In en, this message translates to:
  /// **'Total of the items covered by the discount, before the discount.'**
  String get checkPurchaseHelper;

  /// No description provided for @checkPurchaseEstimated.
  ///
  /// In en, this message translates to:
  /// **'No subtotal was printed, so this is the amount due plus the discount. Check it against the receipt.'**
  String get checkPurchaseEstimated;

  /// No description provided for @checkDiscountHelper.
  ///
  /// In en, this message translates to:
  /// **'As printed on the receipt.'**
  String get checkDiscountHelper;

  /// No description provided for @checkCategoriesSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested from the store type. Change it if needed.'**
  String get checkCategoriesSuggested;

  /// No description provided for @checkCategoriesFromReceipt.
  ///
  /// In en, this message translates to:
  /// **'Read from the item names on the receipt. Change it if needed.'**
  String get checkCategoriesFromReceipt;

  /// No description provided for @checkCorrected.
  ///
  /// In en, this message translates to:
  /// **'Changed by cashier'**
  String get checkCorrected;

  /// No description provided for @checkPhotoAttached.
  ///
  /// In en, this message translates to:
  /// **'The photo is saved with this record.'**
  String get checkPhotoAttached;

  /// No description provided for @checkPhotoValuesOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the values are saved; the photo is deleted from this phone.'**
  String get checkPhotoValuesOnly;

  /// No description provided for @checkViewPhoto.
  ///
  /// In en, this message translates to:
  /// **'View photo'**
  String get checkViewPhoto;

  /// No description provided for @checkSave.
  ///
  /// In en, this message translates to:
  /// **'Save Transaction'**
  String get checkSave;

  /// No description provided for @checkSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get checkSaving;

  /// No description provided for @checkNeedsReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Will be saved for review'**
  String get checkNeedsReviewTitle;

  /// No description provided for @checkNeedsReviewMixed.
  ///
  /// In en, this message translates to:
  /// **'This receipt has both 5% and 20% discounts.'**
  String get checkNeedsReviewMixed;

  /// No description provided for @checkNeedsReviewTyped.
  ///
  /// In en, this message translates to:
  /// **'The values were typed because the photo was not clear.'**
  String get checkNeedsReviewTyped;

  /// No description provided for @checkNeedsReviewMultiple.
  ///
  /// In en, this message translates to:
  /// **'The receipt shows more than one 20% discount line.'**
  String get checkNeedsReviewMultiple;

  /// No description provided for @checkBnpcBody.
  ///
  /// In en, this message translates to:
  /// **'This 5% discount goes past the weekly BNPC limit of {cap} (already used this week: {used}). You can still save; the record will be marked.'**
  String checkBnpcBody(String cap, String used);

  /// No description provided for @checkErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the values'**
  String get checkErrorTitle;

  /// No description provided for @ruleTotalMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter the purchase amount.'**
  String get ruleTotalMissing;

  /// No description provided for @ruleDiscountMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter the discount.'**
  String get ruleDiscountMissing;

  /// No description provided for @ruleDiscountAboveTotal.
  ///
  /// In en, this message translates to:
  /// **'The discount cannot be more than the purchase amount.'**
  String get ruleDiscountAboveTotal;

  /// No description provided for @ruleDiscountTypeMissing.
  ///
  /// In en, this message translates to:
  /// **'Choose the discount type.'**
  String get ruleDiscountTypeMissing;

  /// No description provided for @ruleSingleCard.
  ///
  /// In en, this message translates to:
  /// **'One transaction can use only one card.'**
  String get ruleSingleCard;

  /// No description provided for @amountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount, for example 1250.00.'**
  String get amountInvalid;

  /// No description provided for @saveFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not saved'**
  String get saveFailedTitle;

  /// No description provided for @saveOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost. Tap Save Transaction again when it is back. The receipt will not be saved twice.'**
  String get saveOfflineBody;

  /// No description provided for @saveCardExpired.
  ///
  /// In en, this message translates to:
  /// **'The card expired before saving. Nothing was saved.'**
  String get saveCardExpired;

  /// No description provided for @saveCardNotValid.
  ///
  /// In en, this message translates to:
  /// **'The card is no longer valid in ALALAY. Nothing was saved.'**
  String get saveCardNotValid;

  /// No description provided for @saveUnknownCashier.
  ///
  /// In en, this message translates to:
  /// **'The cashier on duty is no longer on the store list. Choose the cashier again, then save.'**
  String get saveUnknownCashier;

  /// No description provided for @saveDuplicateReceipt.
  ///
  /// In en, this message translates to:
  /// **'This receipt number was already recorded at this store.'**
  String get saveDuplicateReceipt;

  /// No description provided for @changeCashier.
  ///
  /// In en, this message translates to:
  /// **'Change cashier'**
  String get changeCashier;

  /// No description provided for @savedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedTitle;

  /// No description provided for @savedReference.
  ///
  /// In en, this message translates to:
  /// **'Reference {reference}'**
  String savedReference(String reference);

  /// No description provided for @savedNeedsReviewBody.
  ///
  /// In en, this message translates to:
  /// **'The review team will check this record. The discount is recorded.'**
  String get savedNeedsReviewBody;

  /// No description provided for @savedPhotoPending.
  ///
  /// In en, this message translates to:
  /// **'The receipt photo will be uploaded when the connection is back.'**
  String get savedPhotoPending;

  /// No description provided for @savedSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get savedSummary;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get viewDetails;

  /// No description provided for @captureLostPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Take the photo again'**
  String get captureLostPhotoTitle;

  /// No description provided for @captureLostPhotoBody.
  ///
  /// In en, this message translates to:
  /// **'ALALAY closed while the camera was open. That photo was not kept, because it cannot be matched to this card check.'**
  String get captureLostPhotoBody;

  /// No description provided for @savedPhotoPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo waiting to upload'**
  String get savedPhotoPendingTitle;

  /// No description provided for @checkPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo'**
  String get checkPhotoTitle;

  /// No description provided for @homeOnDuty.
  ///
  /// In en, this message translates to:
  /// **'Cashier on duty'**
  String get homeOnDuty;

  /// No description provided for @homeTodayCount.
  ///
  /// In en, this message translates to:
  /// **'Today\'s transactions'**
  String get homeTodayCount;

  /// No description provided for @homeTodayDiscount.
  ///
  /// In en, this message translates to:
  /// **'Total discounts issued'**
  String get homeTodayDiscount;

  /// No description provided for @homeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get homeToday;

  /// No description provided for @homeVerifyCard.
  ///
  /// In en, this message translates to:
  /// **'Verify card'**
  String get homeVerifyCard;

  /// No description provided for @homeTodayEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet today.'**
  String get homeTodayEmpty;

  /// No description provided for @homeTodayError.
  ///
  /// In en, this message translates to:
  /// **'Today\'s transactions could not be loaded.'**
  String get homeTodayError;

  /// No description provided for @homeChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Discounts per day, last {days} days'**
  String homeChartTitle(int days);

  /// No description provided for @homeChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'No discounts recorded in the last {days} days.'**
  String homeChartEmpty(int days);

  /// Read by screen readers for each day of the chart.
  ///
  /// In en, this message translates to:
  /// **'{day}: Senior Citizen {sc}, PWD {pwd}.'**
  String homeChartDay(String day, String sc, String pwd);

  /// No description provided for @transactionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} transaction} other{{count} transactions}}'**
  String transactionCount(int count);

  /// No description provided for @receiptCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} receipt} other{{count} receipts}}'**
  String receiptCount(int count);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get historyTitle;

  /// No description provided for @historyTabReceipts.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get historyTabReceipts;

  /// No description provided for @historyTabDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Discount History'**
  String get historyTabDiscounts;

  /// No description provided for @historySearchReceipts.
  ///
  /// In en, this message translates to:
  /// **'Reference, OR or name'**
  String get historySearchReceipts;

  /// No description provided for @historySearchDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Name, ID or reference'**
  String get historySearchDiscounts;

  /// No description provided for @historySearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get historySearchLabel;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @historyDateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get historyDateRange;

  /// No description provided for @historyCardType.
  ///
  /// In en, this message translates to:
  /// **'Card type'**
  String get historyCardType;

  /// No description provided for @historyStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get historyStatus;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get filterToday;

  /// No description provided for @filterLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get filterLast7;

  /// No description provided for @filterLast30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get filterLast30;

  /// No description provided for @filterCustom.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get filterCustom;

  /// No description provided for @filterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get filterClear;

  /// No description provided for @filterDatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Show dates'**
  String get filterDatesTitle;

  /// No description provided for @historyYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get historyYesterday;

  /// No description provided for @historyDayTotal.
  ///
  /// In en, this message translates to:
  /// **'{amount} discounts'**
  String historyDayTotal(String amount);

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet. Saved discounts appear here.'**
  String get historyEmpty;

  /// No description provided for @historyNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No transactions match the search or filters.'**
  String get historyNoMatch;

  /// No description provided for @receiptsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No receipt photos yet.'**
  String get receiptsEmpty;

  /// No description provided for @receiptsNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No receipts match the search or dates.'**
  String get receiptsNoMatch;

  /// No description provided for @receiptOrNumber.
  ///
  /// In en, this message translates to:
  /// **'OR {number}'**
  String receiptOrNumber(String number);

  /// No description provided for @historyWindowNote.
  ///
  /// In en, this message translates to:
  /// **'Showing the last {days} days.'**
  String historyWindowNote(int days);

  /// No description provided for @detailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Transaction details'**
  String get detailsTitle;

  /// No description provided for @detailsNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Transaction not found'**
  String get detailsNotFoundTitle;

  /// No description provided for @detailsNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'It may be older than the saved history, or ALALAY could not be reached. Try again later.'**
  String get detailsNotFoundBody;

  /// No description provided for @detailsViewReceipt.
  ///
  /// In en, this message translates to:
  /// **'View receipt photo'**
  String get detailsViewReceipt;

  /// No description provided for @receiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Digital receipt'**
  String get receiptTitle;

  /// No description provided for @receiptLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked transaction'**
  String get receiptLinked;

  /// No description provided for @receiptPhotoError.
  ///
  /// In en, this message translates to:
  /// **'The receipt photo could not be loaded.'**
  String get receiptPhotoError;

  /// No description provided for @receiptPhotoMissing.
  ///
  /// In en, this message translates to:
  /// **'This record has no receipt photo.'**
  String get receiptPhotoMissing;

  /// No description provided for @receiptPhotoLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the receipt photo'**
  String get receiptPhotoLoading;

  /// No description provided for @settingsCashierAccount.
  ///
  /// In en, this message translates to:
  /// **'Cashier account'**
  String get settingsCashierAccount;

  /// No description provided for @settingsEstablishment.
  ///
  /// In en, this message translates to:
  /// **'Establishment details'**
  String get settingsEstablishment;

  /// No description provided for @settingsName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsName;

  /// No description provided for @settingsBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get settingsBranch;

  /// No description provided for @settingsBranchCode.
  ///
  /// In en, this message translates to:
  /// **'Branch code'**
  String get settingsBranchCode;

  /// No description provided for @settingsType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get settingsType;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Display language'**
  String get settingsLanguage;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageFilipino.
  ///
  /// In en, this message translates to:
  /// **'Filipino'**
  String get languageFilipino;

  /// No description provided for @settingsLanguageNote.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone.'**
  String get settingsLanguageNote;

  /// No description provided for @settingsChangeCashierBody.
  ///
  /// In en, this message translates to:
  /// **'Choose who is on duty now.'**
  String get settingsChangeCashierBody;

  /// No description provided for @settingsCashierListBody.
  ///
  /// In en, this message translates to:
  /// **'Add, rename or remove cashiers. Needs the store PIN.'**
  String get settingsCashierListBody;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// No description provided for @settingsPrivacyMasked.
  ///
  /// In en, this message translates to:
  /// **'Card numbers are always shown partly hidden. The full number is used only to check the card and save the discount, and is not kept on this phone.'**
  String get settingsPrivacyMasked;

  /// No description provided for @settingsPrivacyPhotoKept.
  ///
  /// In en, this message translates to:
  /// **'Receipt photos are saved with the record so the review team can check it.'**
  String get settingsPrivacyPhotoKept;

  /// No description provided for @settingsPrivacyPhotoDeleted.
  ///
  /// In en, this message translates to:
  /// **'Receipt photos are deleted after the values are read. Only the values are saved.'**
  String get settingsPrivacyPhotoDeleted;

  /// No description provided for @settingsPrivacyOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Receipts are read on this phone. Card checks that fail are not saved.'**
  String get settingsPrivacyOnDevice;

  /// No description provided for @logoutButton.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logoutButton;

  /// No description provided for @logoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logoutTitle;

  /// No description provided for @logoutBody.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again to use ALALAY.'**
  String get logoutBody;

  /// Shown when a card is checked again and an earlier save for it got no answer from the server.
  ///
  /// In en, this message translates to:
  /// **'A save was not confirmed'**
  String get unconfirmedTitle;

  /// No description provided for @unconfirmedBody.
  ///
  /// In en, this message translates to:
  /// **'The last save for this card got no answer. Finish it first, so the receipt is recorded only once.'**
  String get unconfirmedBody;

  /// No description provided for @unconfirmedFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish saving'**
  String get unconfirmedFinish;

  /// No description provided for @unconfirmedRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this save'**
  String get unconfirmedRemove;

  /// No description provided for @unconfirmedRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this save?'**
  String get unconfirmedRemoveTitle;

  /// No description provided for @unconfirmedRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Remove it only if the sale was cancelled. If ALALAY already recorded it, it stays in Transactions.'**
  String get unconfirmedRemoveBody;

  /// No description provided for @unconfirmedRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get unconfirmedRemoveConfirm;

  /// No description provided for @unconfirmedOffline.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost again. Tap Finish saving when it is back. The receipt will not be saved twice.'**
  String get unconfirmedOffline;

  /// No description provided for @unconfirmedUnknownCashier.
  ///
  /// In en, this message translates to:
  /// **'The cashier of this save is no longer on the store list. Nothing was saved. Continue to transaction to record the receipt again.'**
  String get unconfirmedUnknownCashier;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fil'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fil':
      return AppLocalizationsFil();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
