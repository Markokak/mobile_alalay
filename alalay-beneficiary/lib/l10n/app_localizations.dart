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

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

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

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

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
  /// **'Could not reach ALALAY. Check your internet connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'ALALAY took too long to answer. Try again.'**
  String get errorTimeout;

  /// No description provided for @errorSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'You were logged out. Scan your printed card to use the app again.'**
  String get errorSessionEnded;

  /// No description provided for @errorNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Your account cannot open this.'**
  String get errorNotAllowed;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'We could not find this record.'**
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

  /// No description provided for @startTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to ALALAY'**
  String get startTitle;

  /// No description provided for @startBody.
  ///
  /// In en, this message translates to:
  /// **'See the status of your card, your discounts and announcements. To start, scan the QR code on your printed senior citizen or PWD card.'**
  String get startBody;

  /// No description provided for @startScanButton.
  ///
  /// In en, this message translates to:
  /// **'Scan my card'**
  String get startScanButton;

  /// No description provided for @demoLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to ALALAY'**
  String get demoLoginTitle;

  /// No description provided for @demoLoginBody.
  ///
  /// In en, this message translates to:
  /// **'Demo mode is on. Enter any username and password to explore sample screens; nothing is sent to a server.'**
  String get demoLoginBody;

  /// No description provided for @demoModeNotice.
  ///
  /// In en, this message translates to:
  /// **'DEMO MODE · Sample data only'**
  String get demoModeNotice;

  /// No description provided for @demoLoginButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get demoLoginButton;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// No description provided for @usernameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter any username'**
  String get usernameHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter any password'**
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

  /// No description provided for @usernameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a username.'**
  String get usernameRequired;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a password.'**
  String get passwordRequired;

  /// No description provided for @demoActivationNote.
  ///
  /// In en, this message translates to:
  /// **'Card activation in demo mode uses sample data.'**
  String get demoActivationNote;

  /// No description provided for @startNoCard.
  ///
  /// In en, this message translates to:
  /// **'No card, or lost your card? Contact OSCA if you are a senior citizen, or PDAO if you are a person with disability.'**
  String get startNoCard;

  /// No description provided for @signedOutOtherPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This phone was logged out'**
  String get signedOutOtherPhoneTitle;

  /// No description provided for @signedOutOtherPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'Your account was activated on another phone. It works on one phone at a time. If you did not do this, contact OSCA if you are a senior citizen, or PDAO if you are a person with disability.'**
  String get signedOutOtherPhoneBody;

  /// No description provided for @accountDeactivatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is deactivated'**
  String get accountDeactivatedTitle;

  /// No description provided for @accountDeactivatedBody.
  ///
  /// In en, this message translates to:
  /// **'The office turned off your account, so you cannot use this app. Contact OSCA if you are a senior citizen, or PDAO if you are a person with disability.'**
  String get accountDeactivatedBody;

  /// No description provided for @signedOutEndedTitle.
  ///
  /// In en, this message translates to:
  /// **'You were logged out'**
  String get signedOutEndedTitle;

  /// No description provided for @signedOutEndedBody.
  ///
  /// In en, this message translates to:
  /// **'Scan your printed card to use the app again.'**
  String get signedOutEndedBody;

  /// No description provided for @activateStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String activateStep(int step, int total);

  /// No description provided for @scanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan your card'**
  String get scanTitle;

  /// No description provided for @scanCameraSemantics.
  ///
  /// In en, this message translates to:
  /// **'Camera for scanning the QR code on your card'**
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
  /// **'Get your printed senior citizen or PWD card.'**
  String get scanStep1;

  /// No description provided for @scanStep2.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the QR code.'**
  String get scanStep2;

  /// No description provided for @scanStep3.
  ///
  /// In en, this message translates to:
  /// **'Hold still until the next page opens.'**
  String get scanStep3;

  /// No description provided for @scanAgain.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get scanAgain;

  /// No description provided for @scanPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'The camera is not allowed'**
  String get scanPermissionTitle;

  /// No description provided for @scanPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'ALALAY needs the camera to scan your card. Tap Try again and allow it. If nothing happens, open the phone settings, find ALALAY Card and allow the camera.'**
  String get scanPermissionBody;

  /// No description provided for @scanCameraTitle.
  ///
  /// In en, this message translates to:
  /// **'The camera could not start'**
  String get scanCameraTitle;

  /// No description provided for @scanCameraBody.
  ///
  /// In en, this message translates to:
  /// **'Close other apps that use the camera, then try again.'**
  String get scanCameraBody;

  /// No description provided for @scanWrongCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'This is not the QR code of a card'**
  String get scanWrongCodeTitle;

  /// No description provided for @scanWrongCodeBody.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code on your printed senior citizen or PWD card.'**
  String get scanWrongCodeBody;

  /// No description provided for @activateNotRegisteredTitle.
  ///
  /// In en, this message translates to:
  /// **'This card is not registered'**
  String get activateNotRegisteredTitle;

  /// No description provided for @activateNotRegisteredBody.
  ///
  /// In en, this message translates to:
  /// **'Check that you scanned your own card. If you did, contact {office}.'**
  String activateNotRegisteredBody(String office);

  /// No description provided for @activateCardBody.
  ///
  /// In en, this message translates to:
  /// **'You can start using this app only with an active card. Contact {office}.'**
  String activateCardBody(String office);

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Your privacy'**
  String get consentTitle;

  /// No description provided for @consentKeeps.
  ///
  /// In en, this message translates to:
  /// **'ALALAY keeps your card details, your barangay and the discounts recorded when you use your card.'**
  String get consentKeeps;

  /// No description provided for @consentWhoSees.
  ///
  /// In en, this message translates to:
  /// **'You and authorized OSCA and PDAO staff can see them. A store sees only what it needs to check your card.'**
  String get consentWhoSees;

  /// No description provided for @consentOnePhone.
  ///
  /// In en, this message translates to:
  /// **'Your account works on one phone at a time. If you already use it on another phone, that phone will be logged out.'**
  String get consentOnePhone;

  /// No description provided for @consentAccept.
  ///
  /// In en, this message translates to:
  /// **'I have read and I accept the ALALAY privacy notice.'**
  String get consentAccept;

  /// No description provided for @consentRequired.
  ///
  /// In en, this message translates to:
  /// **'Read and accept the privacy notice to continue.'**
  String get consentRequired;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @pinCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Make your PIN'**
  String get pinCreateTitle;

  /// No description provided for @pinCreateBody.
  ///
  /// In en, this message translates to:
  /// **'Choose {length} numbers that only you know. The app asks for this PIN once every {days} days.'**
  String pinCreateBody(int length, int days);

  /// No description provided for @pinNewLabel.
  ///
  /// In en, this message translates to:
  /// **'New PIN'**
  String get pinNewLabel;

  /// No description provided for @pinAgainLabel.
  ///
  /// In en, this message translates to:
  /// **'Type the PIN again'**
  String get pinAgainLabel;

  /// No description provided for @pinLengthError.
  ///
  /// In en, this message translates to:
  /// **'Type all {length} numbers of the PIN.'**
  String pinLengthError(int length);

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two PINs are not the same.'**
  String get pinMismatch;

  /// No description provided for @pinShow.
  ///
  /// In en, this message translates to:
  /// **'Show the PIN'**
  String get pinShow;

  /// No description provided for @pinHide.
  ///
  /// In en, this message translates to:
  /// **'Hide the PIN'**
  String get pinHide;

  /// No description provided for @activateButton.
  ///
  /// In en, this message translates to:
  /// **'Activate my account'**
  String get activateButton;

  /// No description provided for @unlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get unlockTitle;

  /// No description provided for @unlockBody.
  ///
  /// In en, this message translates to:
  /// **'The app asks for your PIN once every {days} days.'**
  String unlockBody(int days);

  /// No description provided for @unlockPinLabel.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get unlockPinLabel;

  /// No description provided for @unlockButton.
  ///
  /// In en, this message translates to:
  /// **'Open ALALAY'**
  String get unlockButton;

  /// No description provided for @unlockWrong.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Wrong PIN. You have 1 try left.} other{Wrong PIN. You have {count} tries left.}}'**
  String unlockWrong(int count);

  /// No description provided for @unlockLocked.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{Too many wrong tries. Try again in 1 minute.} other{Too many wrong tries. Try again in {minutes} minutes.}}'**
  String unlockLocked(int minutes);

  /// No description provided for @unlockForgot.
  ///
  /// In en, this message translates to:
  /// **'I forgot my PIN'**
  String get unlockForgot;

  /// No description provided for @unlockForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot your PIN?'**
  String get unlockForgotTitle;

  /// No description provided for @unlockForgotBody.
  ///
  /// In en, this message translates to:
  /// **'This phone will be logged out. Then scan your printed card again and make a new PIN. Have your card ready.'**
  String get unlockForgotBody;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice'**
  String get privacyTitle;

  /// No description provided for @privacyPocTitle.
  ///
  /// In en, this message translates to:
  /// **'Proof of concept'**
  String get privacyPocTitle;

  /// No description provided for @privacyPocBody.
  ///
  /// In en, this message translates to:
  /// **'Use sample data only. Do not enter real personal information.'**
  String get privacyPocBody;

  /// No description provided for @privacyWhoRunsTitle.
  ///
  /// In en, this message translates to:
  /// **'Who runs ALALAY'**
  String get privacyWhoRunsTitle;

  /// No description provided for @privacyWhoRunsBody.
  ///
  /// In en, this message translates to:
  /// **'ALALAY is a capstone project of students of National University, Quezon City. This version is a proof of concept that uses sample data only.'**
  String get privacyWhoRunsBody;

  /// No description provided for @privacyKeepsTitle.
  ///
  /// In en, this message translates to:
  /// **'What ALALAY keeps about you'**
  String get privacyKeepsTitle;

  /// No description provided for @privacyKeepsBody.
  ///
  /// In en, this message translates to:
  /// **'• Your card ID number, your name as printed on the card, your card type, the status of the card, and its expiry date if it has one.\n• Your barangay. ALALAY never keeps your full address.\n• Your birthdate, if the office recorded it. The apps do not use it or show it.\n• Your PIN, kept only in a form that cannot be read back, and the date you accepted this notice.\n• The discounts recorded when you show your card at a participating store: store, branch, date, amounts, discount type, reference number and a photo of the receipt.'**
  String get privacyKeepsBody;

  /// No description provided for @privacyNotCollectTitle.
  ///
  /// In en, this message translates to:
  /// **'What ALALAY does not collect'**
  String get privacyNotCollectTitle;

  /// No description provided for @privacyNotCollectBody.
  ///
  /// In en, this message translates to:
  /// **'Your location, contacts or files. This app uses the camera only to scan the QR code on your card and keeps no picture of it. There is no advertising or analytics tracking in this app. Card checks that fail are not recorded.'**
  String get privacyNotCollectBody;

  /// No description provided for @privacyWhyTitle.
  ///
  /// In en, this message translates to:
  /// **'Why'**
  String get privacyWhyTitle;

  /// No description provided for @privacyWhyBody.
  ///
  /// In en, this message translates to:
  /// **'To show the status of your card, your weekly BNPC discount balance, your savings and your discount history, and to show announcements from the city, OSCA and PDAO for your card type and barangay.'**
  String get privacyWhyBody;

  /// No description provided for @privacyWhoSeesTitle.
  ///
  /// In en, this message translates to:
  /// **'Who can see it'**
  String get privacyWhoSeesTitle;

  /// Must match what GET /cards/verify returns to the store.
  ///
  /// In en, this message translates to:
  /// **'You. When a cashier at a participating store checks your card, the store\'s app receives your ID number, name, card type, card status and expiry date. It shows only the last 3 digits of the ID number. A store also sees the discounts that it recorded for you. Authorized OSCA and PDAO staff can review records through the ALALAY web portal.'**
  String get privacyWhoSeesBody;

  /// No description provided for @privacyPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get privacyPhoneTitle;

  /// No description provided for @privacyPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'This phone stays logged in, and the login is kept in the phone\'s secure storage. Your PIN is never kept on the phone. A copy of your card details (with the ID number hidden) and your recent history is kept so you can see them offline. Logging out removes all of it except your settings (language, text size and contrast).'**
  String get privacyPhoneBody;

  /// No description provided for @privacyRightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your rights'**
  String get privacyRightsTitle;

  /// No description provided for @privacyRightsBody.
  ///
  /// In en, this message translates to:
  /// **'Under the Data Privacy Act of 2012 (RA 10173) you may ask to see, correct or delete your information. Contact OSCA if you are a senior citizen, or PDAO if you are a person with disability.'**
  String get privacyRightsBody;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navMyCard.
  ///
  /// In en, this message translates to:
  /// **'My Card'**
  String get navMyCard;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @homeWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome,'**
  String get homeWelcome;

  /// No description provided for @homeMyCard.
  ///
  /// In en, this message translates to:
  /// **'My card'**
  String get homeMyCard;

  /// No description provided for @homeViewMyCard.
  ///
  /// In en, this message translates to:
  /// **'View My Card'**
  String get homeViewMyCard;

  /// No description provided for @homeMyDiscounts.
  ///
  /// In en, this message translates to:
  /// **'My discounts'**
  String get homeMyDiscounts;

  /// No description provided for @homeTotalDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Total discounts received'**
  String get homeTotalDiscounts;

  /// No description provided for @homeFromPurchases.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No purchases yet} =1{from 1 purchase} other{from {count} purchases}}'**
  String homeFromPurchases(int count);

  /// No description provided for @homeLatestDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Latest discounts'**
  String get homeLatestDiscounts;

  /// No description provided for @homeNoDiscounts.
  ///
  /// In en, this message translates to:
  /// **'No discounts yet. They will appear here after you show your card at a participating store.'**
  String get homeNoDiscounts;

  /// No description provided for @homeSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {amount}'**
  String homeSaved(String amount);

  /// No description provided for @homeDiscountNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Discount not yet confirmed'**
  String get homeDiscountNotConfirmed;

  /// No description provided for @homeViewTransactionSemantics.
  ///
  /// In en, this message translates to:
  /// **'View the purchase at {store} on {date}'**
  String homeViewTransactionSemantics(String store, String date);

  /// No description provided for @homeSeeAllTransactions.
  ///
  /// In en, this message translates to:
  /// **'See all transactions'**
  String get homeSeeAllTransactions;

  /// No description provided for @homeAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get homeAnnouncements;

  /// No description provided for @homeNoAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'No announcements for you right now.'**
  String get homeNoAnnouncements;

  /// No description provided for @homeSeeAllAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'See all announcements'**
  String get homeSeeAllAnnouncements;

  /// No description provided for @homeStoresTitle.
  ///
  /// In en, this message translates to:
  /// **'Where to use your card'**
  String get homeStoresTitle;

  /// No description provided for @homeStoresBody.
  ///
  /// In en, this message translates to:
  /// **'See the stores that record discounts with ALALAY.'**
  String get homeStoresBody;

  /// No description provided for @homeStoresButton.
  ///
  /// In en, this message translates to:
  /// **'Participating stores'**
  String get homeStoresButton;

  /// No description provided for @homeLoadingCard.
  ///
  /// In en, this message translates to:
  /// **'Loading your card'**
  String get homeLoadingCard;

  /// No description provided for @homeSavingsError.
  ///
  /// In en, this message translates to:
  /// **'Your total could not be loaded.'**
  String get homeSavingsError;

  /// No description provided for @homeTransactionsError.
  ///
  /// In en, this message translates to:
  /// **'Your latest discounts could not be loaded.'**
  String get homeTransactionsError;

  /// No description provided for @homeAnnouncementsError.
  ///
  /// In en, this message translates to:
  /// **'Announcements could not be loaded.'**
  String get homeAnnouncementsError;

  /// No description provided for @cardValidTitle.
  ///
  /// In en, this message translates to:
  /// **'Your card is valid'**
  String get cardValidTitle;

  /// No description provided for @cardValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String cardValidUntil(String date);

  /// No description provided for @cardNoExpiryLine.
  ///
  /// In en, this message translates to:
  /// **'This card has no expiry date.'**
  String get cardNoExpiryLine;

  /// No description provided for @cardExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Your card has expired'**
  String get cardExpiredTitle;

  /// No description provided for @cardExpiredOn.
  ///
  /// In en, this message translates to:
  /// **'Expired on {date}'**
  String cardExpiredOn(String date);

  /// No description provided for @cardExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'Renew it at {office} to keep getting discounts.'**
  String cardExpiredBody(String office);

  /// No description provided for @cardInactiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Your card is inactive'**
  String get cardInactiveTitle;

  /// No description provided for @cardInactiveBody.
  ///
  /// In en, this message translates to:
  /// **'Stores cannot give your discount through ALALAY. Contact {office}.'**
  String cardInactiveBody(String office);

  /// No description provided for @cardRevokedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your card was revoked'**
  String get cardRevokedTitle;

  /// No description provided for @cardRevokedBody.
  ///
  /// In en, this message translates to:
  /// **'Stores can no longer give your discount with this card. Contact {office}.'**
  String cardRevokedBody(String office);

  /// No description provided for @bnpcTitle.
  ///
  /// In en, this message translates to:
  /// **'BNPC discount this week'**
  String get bnpcTitle;

  /// No description provided for @bnpcLeftOf.
  ///
  /// In en, this message translates to:
  /// **'left of {cap}'**
  String bnpcLeftOf(String cap);

  /// No description provided for @bnpcRemainingSemantics.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {cap} left this week'**
  String bnpcRemainingSemantics(String remaining, String cap);

  /// No description provided for @bnpcUsedLabel.
  ///
  /// In en, this message translates to:
  /// **'Weekly BNPC discount used'**
  String get bnpcUsedLabel;

  /// No description provided for @bnpcUsedValue.
  ///
  /// In en, this message translates to:
  /// **'{used} of {cap}'**
  String bnpcUsedValue(String used, String cap);

  /// No description provided for @bnpcUsedIn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Not used yet this week} =1{Used {used} in 1 purchase} other{Used {used} in {count} purchases}}'**
  String bnpcUsedIn(int count, String used);

  /// No description provided for @bnpcCapReached.
  ///
  /// In en, this message translates to:
  /// **'You have reached this week\'s BNPC limit. The 20% discount still applies where it is allowed.'**
  String get bnpcCapReached;

  /// No description provided for @bnpcResets.
  ///
  /// In en, this message translates to:
  /// **'Resets on {date}.'**
  String bnpcResets(String date);

  /// No description provided for @bnpcLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading this week\'s balance'**
  String get bnpcLoading;

  /// No description provided for @bnpcError.
  ///
  /// In en, this message translates to:
  /// **'This week\'s balance could not be loaded.'**
  String get bnpcError;

  /// No description provided for @cardNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'ID number'**
  String get cardNumberLabel;

  /// Read by a screen reader after "ID number".
  ///
  /// In en, this message translates to:
  /// **'ends in {digits}, the rest is hidden'**
  String cardNumberSemantics(String digits);

  /// No description provided for @cardValidUntilLabel.
  ///
  /// In en, this message translates to:
  /// **'Valid until'**
  String get cardValidUntilLabel;

  /// No description provided for @cardExpiredOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Expired on'**
  String get cardExpiredOnLabel;

  /// No description provided for @cardExpiryLabel.
  ///
  /// In en, this message translates to:
  /// **'Expiry date'**
  String get cardExpiryLabel;

  /// No description provided for @cardNoExpiry.
  ///
  /// In en, this message translates to:
  /// **'No expiry'**
  String get cardNoExpiry;

  /// No description provided for @cardStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Card status'**
  String get cardStatusLabel;

  /// No description provided for @statusValid.
  ///
  /// In en, this message translates to:
  /// **'Valid'**
  String get statusValid;

  /// No description provided for @statusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statusExpired;

  /// No description provided for @statusInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get statusInactive;

  /// No description provided for @statusRevoked.
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get statusRevoked;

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

  /// No description provided for @officeOsca.
  ///
  /// In en, this message translates to:
  /// **'OSCA'**
  String get officeOsca;

  /// No description provided for @officePdao.
  ///
  /// In en, this message translates to:
  /// **'PDAO'**
  String get officePdao;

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

  /// No description provided for @receiptRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get receiptRecorded;

  /// No description provided for @receiptUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get receiptUnderReview;

  /// In place of an amount, a discount type or items that staff still have to read from the receipt photo.
  ///
  /// In en, this message translates to:
  /// **'Not yet confirmed'**
  String get notConfirmed;

  /// No description provided for @totalLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} purchase under review is not in this total.} other{{count} purchases under review are not in this total.}}'**
  String totalLeftOut(int count);

  /// No description provided for @sourceLgu.
  ///
  /// In en, this message translates to:
  /// **'Quezon City LGU'**
  String get sourceLgu;

  /// No description provided for @sourceOsca.
  ///
  /// In en, this message translates to:
  /// **'OSCA'**
  String get sourceOsca;

  /// No description provided for @sourcePdao.
  ///
  /// In en, this message translates to:
  /// **'PDAO'**
  String get sourcePdao;

  /// No description provided for @historyTotalTitle.
  ///
  /// In en, this message translates to:
  /// **'Total discounts received'**
  String get historyTotalTitle;

  /// No description provided for @historyTotalCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No purchases} =1{1 purchase} other{{count} purchases}}'**
  String historyTotalCount(int count);

  /// No description provided for @historyTotalNoteDates.
  ///
  /// In en, this message translates to:
  /// **'This total counts only the dates you chose, not the other filters.'**
  String get historyTotalNoteDates;

  /// No description provided for @historyTotalNoteDatesAndType.
  ///
  /// In en, this message translates to:
  /// **'This total counts only the dates and discount type you chose, not the other filters.'**
  String get historyTotalNoteDatesAndType;

  /// No description provided for @historyTotalNoteAll.
  ///
  /// In en, this message translates to:
  /// **'The filters do not change this total.'**
  String get historyTotalNoteAll;

  /// No description provided for @historyTotalNoteType.
  ///
  /// In en, this message translates to:
  /// **'This total counts only the discount type you chose, not the other filters.'**
  String get historyTotalNoteType;

  /// No description provided for @historyClearDates.
  ///
  /// In en, this message translates to:
  /// **'Clear dates'**
  String get historyClearDates;

  /// No description provided for @historyClearStore.
  ///
  /// In en, this message translates to:
  /// **'Clear store'**
  String get historyClearStore;

  /// No description provided for @historyTotalError.
  ///
  /// In en, this message translates to:
  /// **'The total could not be loaded.'**
  String get historyTotalError;

  /// No description provided for @historyFiltersTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get historyFiltersTitle;

  /// No description provided for @historyFiltersOn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None on} =1{1 on} other{{count} on}}'**
  String historyFiltersOn(int count);

  /// No description provided for @historyFiltersShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get historyFiltersShow;

  /// No description provided for @historyFiltersHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get historyFiltersHide;

  /// No description provided for @historySearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search by store or reference number'**
  String get historySearchLabel;

  /// No description provided for @historySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Store name or ALY-…'**
  String get historySearchHint;

  /// No description provided for @historyDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get historyDateLabel;

  /// No description provided for @historyAllDates.
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get historyAllDates;

  /// No description provided for @historyDatePickerHelp.
  ///
  /// In en, this message translates to:
  /// **'Show purchases from'**
  String get historyDatePickerHelp;

  /// No description provided for @historyStoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get historyStoreLabel;

  /// No description provided for @historyAllStores.
  ///
  /// In en, this message translates to:
  /// **'All stores'**
  String get historyAllStores;

  /// No description provided for @historyStorePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a store'**
  String get historyStorePickerTitle;

  /// No description provided for @historyStoresLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your stores'**
  String get historyStoresLoading;

  /// No description provided for @historyNoStores.
  ///
  /// In en, this message translates to:
  /// **'No stores in your history yet.'**
  String get historyNoStores;

  /// No description provided for @historyDiscountTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount type'**
  String get historyDiscountTypeLabel;

  /// No description provided for @historyStoreTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Store type'**
  String get historyStoreTypeLabel;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @historyClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear all filters'**
  String get historyClearFilters;

  /// No description provided for @historyShowing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No transactions} =1{Showing 1 transaction} other{Showing {count} transactions}}'**
  String historyShowing(int count);

  /// No description provided for @historySavedTotal.
  ///
  /// In en, this message translates to:
  /// **'{amount} saved'**
  String historySavedTotal(String amount);

  /// No description provided for @historyDiscountReceived.
  ///
  /// In en, this message translates to:
  /// **'Discount received'**
  String get historyDiscountReceived;

  /// No description provided for @historyViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get historyViewDetails;

  /// No description provided for @historyViewDetailsSemantics.
  ///
  /// In en, this message translates to:
  /// **'View details of the purchase at {store} on {date}'**
  String historyViewDetailsSemantics(String store, String date);

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No purchases yet'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Discounts recorded when you show your card at a participating store will appear here.'**
  String get historyEmptyBody;

  /// No description provided for @historyNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No purchases match'**
  String get historyNoMatchTitle;

  /// No description provided for @historyNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Try other filters or dates.'**
  String get historyNoMatchBody;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @loadingMore.
  ///
  /// In en, this message translates to:
  /// **'Loading more'**
  String get loadingMore;

  /// No description provided for @historyLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your history'**
  String get historyLoading;

  /// No description provided for @historySearchCapped.
  ///
  /// In en, this message translates to:
  /// **'Search covers your latest {count} purchases.'**
  String historySearchCapped(int count);

  /// No description provided for @historyLoadingAll.
  ///
  /// In en, this message translates to:
  /// **'Loading your whole history for the search'**
  String get historyLoadingAll;

  /// No description provided for @detailsBranch.
  ///
  /// In en, this message translates to:
  /// **'{branch} branch'**
  String detailsBranch(String branch);

  /// No description provided for @detailsAmounts.
  ///
  /// In en, this message translates to:
  /// **'Amounts'**
  String get detailsAmounts;

  /// No description provided for @detailsPurchaseAmount.
  ///
  /// In en, this message translates to:
  /// **'Purchase amount'**
  String get detailsPurchaseAmount;

  /// No description provided for @detailsDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount ({type})'**
  String detailsDiscount(String type);

  /// No description provided for @detailsViewReceipt.
  ///
  /// In en, this message translates to:
  /// **'View Receipt'**
  String get detailsViewReceipt;

  /// No description provided for @detailsRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get detailsRecord;

  /// No description provided for @detailsReference.
  ///
  /// In en, this message translates to:
  /// **'Reference number'**
  String get detailsReference;

  /// No description provided for @detailsStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get detailsStatus;

  /// No description provided for @detailsDiscountType.
  ///
  /// In en, this message translates to:
  /// **'Discount type'**
  String get detailsDiscountType;

  /// No description provided for @detailsItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get detailsItems;

  /// No description provided for @detailsCardUsed.
  ///
  /// In en, this message translates to:
  /// **'Card used'**
  String get detailsCardUsed;

  /// No description provided for @detailsStoreType.
  ///
  /// In en, this message translates to:
  /// **'Store type'**
  String get detailsStoreType;

  /// No description provided for @detailsHelp.
  ///
  /// In en, this message translates to:
  /// **'Something wrong? Contact {office} and give them the reference number.'**
  String detailsHelp(String office);

  /// No description provided for @detailsUnderReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get detailsUnderReviewTitle;

  /// No description provided for @detailsUnderReviewBody.
  ///
  /// In en, this message translates to:
  /// **'OSCA or PDAO staff will check this receipt. Your discount stays recorded.'**
  String get detailsUnderReviewBody;

  /// No description provided for @detailsUnderReviewNoAmount.
  ///
  /// In en, this message translates to:
  /// **'OSCA or PDAO staff will read the amounts from the photo of the receipt. Until then they are not in your totals.'**
  String get detailsUnderReviewNoAmount;

  /// No description provided for @detailsBackToHistory.
  ///
  /// In en, this message translates to:
  /// **'Go Back to History'**
  String get detailsBackToHistory;

  /// No description provided for @detailsBackToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get detailsBackToHome;

  /// No description provided for @detailsMissing.
  ///
  /// In en, this message translates to:
  /// **'Open this purchase from your history.'**
  String get detailsMissing;

  /// No description provided for @storeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Store not available'**
  String get storeUnknown;

  /// No description provided for @receiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Digital receipt'**
  String get receiptTitle;

  /// No description provided for @receiptNotOfficial.
  ///
  /// In en, this message translates to:
  /// **'This is not an official receipt.'**
  String get receiptNotOfficial;

  /// No description provided for @receiptDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get receiptDateTime;

  /// No description provided for @receiptItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get receiptItems;

  /// No description provided for @receiptNoItems.
  ///
  /// In en, this message translates to:
  /// **'No item types recorded'**
  String get receiptNoItems;

  /// No description provided for @receiptCardType.
  ///
  /// In en, this message translates to:
  /// **'Card type'**
  String get receiptCardType;

  /// No description provided for @receiptReference.
  ///
  /// In en, this message translates to:
  /// **'ALALAY reference'**
  String get receiptReference;

  /// No description provided for @receiptMadeFrom.
  ///
  /// In en, this message translates to:
  /// **'Made by the ALALAY app from the saved transaction.'**
  String get receiptMadeFrom;

  /// No description provided for @profilePersonalInfo.
  ///
  /// In en, this message translates to:
  /// **'My Personal Information'**
  String get profilePersonalInfo;

  /// No description provided for @profileCardType.
  ///
  /// In en, this message translates to:
  /// **'Card type'**
  String get profileCardType;

  /// No description provided for @profileBarangay.
  ///
  /// In en, this message translates to:
  /// **'Barangay'**
  String get profileBarangay;

  /// No description provided for @profileActivated.
  ///
  /// In en, this message translates to:
  /// **'Account activated'**
  String get profileActivated;

  /// No description provided for @profileKeptBy.
  ///
  /// In en, this message translates to:
  /// **'Your details are kept by {office}. To correct them, contact {office}.'**
  String profileKeptBy(String office);

  /// No description provided for @profileSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get profileSettings;

  /// No description provided for @profileSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Language, text size, help and log out'**
  String get profileSettingsSubtitle;

  /// No description provided for @profilePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice'**
  String get profilePrivacy;

  /// No description provided for @profilePrivacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'What ALALAY keeps and who can see it'**
  String get profilePrivacySubtitle;

  /// No description provided for @profileLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your profile'**
  String get profileLoading;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsPersonalInfo.
  ///
  /// In en, this message translates to:
  /// **'My Personal Information'**
  String get settingsPersonalInfo;

  /// No description provided for @settingsPersonalInfoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'See your details'**
  String get settingsPersonalInfoSubtitle;

  /// No description provided for @settingsMyCard.
  ///
  /// In en, this message translates to:
  /// **'My Beneficiary Card'**
  String get settingsMyCard;

  /// No description provided for @settingsMyCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'See its status and expiry'**
  String get settingsMyCardSubtitle;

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

  /// No description provided for @settingsTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get settingsTextSize;

  /// No description provided for @textSizeStandard.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get textSizeStandard;

  /// No description provided for @textSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get textSizeLarge;

  /// No description provided for @textSizeLargest.
  ///
  /// In en, this message translates to:
  /// **'Largest'**
  String get textSizeLargest;

  /// No description provided for @settingsTextSizePreview.
  ///
  /// In en, this message translates to:
  /// **'This is how big the text will be.'**
  String get settingsTextSizePreview;

  /// No description provided for @settingsHighContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get settingsHighContrast;

  /// No description provided for @settingsHighContrastSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Darker text and stronger borders'**
  String get settingsHighContrastSubtitle;

  /// No description provided for @settingsSavedOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Your choices are saved on this phone.'**
  String get settingsSavedOnPhone;

  /// No description provided for @settingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Help and Support'**
  String get settingsHelp;

  /// No description provided for @settingsHelpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Common questions and where to get help'**
  String get settingsHelpSubtitle;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About ALALAY'**
  String get settingsAbout;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What this app is for'**
  String get settingsAboutSubtitle;

  /// No description provided for @settingsLogout.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get settingsLogout;

  /// No description provided for @logoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logoutTitle;

  /// No description provided for @logoutBody.
  ///
  /// In en, this message translates to:
  /// **'Your card details and history will be removed from this phone. To use the app again, scan your printed card and make a new PIN.'**
  String get logoutBody;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logoutConfirm;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help and Support'**
  String get helpTitle;

  /// No description provided for @helpUseCardQ.
  ///
  /// In en, this message translates to:
  /// **'How do I get my discount?'**
  String get helpUseCardQ;

  /// No description provided for @helpUseCardA.
  ///
  /// In en, this message translates to:
  /// **'At a participating store, show the cashier your printed card. The cashier scans it and records your discount. This app is not a card and cannot be scanned.'**
  String get helpUseCardA;

  /// No description provided for @helpMissingQ.
  ///
  /// In en, this message translates to:
  /// **'A purchase is missing from my history'**
  String get helpMissingQ;

  /// No description provided for @helpMissingA.
  ///
  /// In en, this message translates to:
  /// **'Only discounts recorded with ALALAY at participating stores appear. Keep your receipt and contact OSCA or PDAO.'**
  String get helpMissingA;

  /// No description provided for @helpExpiredQ.
  ///
  /// In en, this message translates to:
  /// **'My card has expired'**
  String get helpExpiredQ;

  /// No description provided for @helpExpiredA.
  ///
  /// In en, this message translates to:
  /// **'Renew your card at OSCA (senior citizens) or PDAO (persons with disability). Until then, stores cannot record your discount with ALALAY, but you can still see your history.'**
  String get helpExpiredA;

  /// No description provided for @helpPinA.
  ///
  /// In en, this message translates to:
  /// **'When the app asks for your PIN, tap \"I forgot my PIN\". Then scan your printed card and make a new PIN.'**
  String get helpPinA;

  /// No description provided for @helpNewPhoneQ.
  ///
  /// In en, this message translates to:
  /// **'I have a new phone'**
  String get helpNewPhoneQ;

  /// No description provided for @helpNewPhoneA.
  ///
  /// In en, this message translates to:
  /// **'Install ALALAY on the new phone and scan your printed card. The old phone will be logged out.'**
  String get helpNewPhoneA;

  /// No description provided for @helpDetailsQ.
  ///
  /// In en, this message translates to:
  /// **'My details are wrong'**
  String get helpDetailsQ;

  /// No description provided for @helpDetailsA.
  ///
  /// In en, this message translates to:
  /// **'Your card details come from the ALALAY registry. Contact OSCA or PDAO to correct them.'**
  String get helpDetailsA;

  /// No description provided for @helpWhoQ.
  ///
  /// In en, this message translates to:
  /// **'Who can help me?'**
  String get helpWhoQ;

  /// No description provided for @helpWhoA.
  ///
  /// In en, this message translates to:
  /// **'Senior citizens: the Office of Senior Citizens Affairs (OSCA). Persons with disability: the Persons with Disability Affairs Office (PDAO).'**
  String get helpWhoA;

  /// No description provided for @helpTextQ.
  ///
  /// In en, this message translates to:
  /// **'The text is too small'**
  String get helpTextQ;

  /// No description provided for @helpTextA.
  ///
  /// In en, this message translates to:
  /// **'Go to Profile, then Settings, then Text size. You can also turn on High contrast.'**
  String get helpTextA;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About ALALAY'**
  String get aboutTitle;

  /// No description provided for @aboutWhat.
  ///
  /// In en, this message translates to:
  /// **'ALALAY helps senior citizens and persons with disability check the status of their card and see the discounts recorded at participating stores.'**
  String get aboutWhat;

  /// No description provided for @aboutWho.
  ///
  /// In en, this message translates to:
  /// **'ALALAY is a capstone project of students of National University, Quezon City.'**
  String get aboutWho;

  /// No description provided for @aboutPoc.
  ///
  /// In en, this message translates to:
  /// **'This version is a proof of concept. It uses sample data only.'**
  String get aboutPoc;

  /// No description provided for @aboutNoTracking.
  ///
  /// In en, this message translates to:
  /// **'The app has no advertising and no tracking.'**
  String get aboutNoTracking;

  /// No description provided for @readPrivacyNotice.
  ///
  /// In en, this message translates to:
  /// **'Read the privacy notice'**
  String get readPrivacyNotice;

  /// No description provided for @announcementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get announcementsTitle;

  /// No description provided for @announcementsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No announcements'**
  String get announcementsEmptyTitle;

  /// No description provided for @announcementsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'News from the city, OSCA and PDAO for your card and barangay will appear here.'**
  String get announcementsEmptyBody;

  /// No description provided for @announcementsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading announcements'**
  String get announcementsLoading;

  /// No description provided for @announcementTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get announcementTitle;

  /// No description provided for @announcementForBarangay.
  ///
  /// In en, this message translates to:
  /// **'For Barangay {barangay}'**
  String announcementForBarangay(String barangay);

  /// No description provided for @announcementMissing.
  ///
  /// In en, this message translates to:
  /// **'Open this announcement from the list.'**
  String get announcementMissing;

  /// No description provided for @storesTitle.
  ///
  /// In en, this message translates to:
  /// **'Participating stores'**
  String get storesTitle;

  /// No description provided for @storesIntro.
  ///
  /// In en, this message translates to:
  /// **'Stores where cashiers record discounts with ALALAY. Only active stores are listed.'**
  String get storesIntro;

  /// No description provided for @storesSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search by store name'**
  String get storesSearchLabel;

  /// No description provided for @storesTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Store type'**
  String get storesTypeLabel;

  /// No description provided for @storesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No stores} =1{1 store} other{{count} stores}}'**
  String storesCount(int count);

  /// No description provided for @storesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No stores found'**
  String get storesEmptyTitle;

  /// No description provided for @storesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try another name or store type.'**
  String get storesEmptyBody;

  /// No description provided for @storesNoneYetBody.
  ///
  /// In en, this message translates to:
  /// **'No store has joined yet. Check again later.'**
  String get storesNoneYetBody;

  /// No description provided for @storesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading stores'**
  String get storesLoading;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;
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
