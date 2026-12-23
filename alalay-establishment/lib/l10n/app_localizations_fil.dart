// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Filipino Pilipino (`fil`).
class AppLocalizationsFil extends AppLocalizations {
  AppLocalizationsFil([String locale = 'fil']) : super(locale);

  @override
  String get appName => 'ALALAY';

  @override
  String get back => 'Bumalik';

  @override
  String get close => 'Isara';

  @override
  String get cancel => 'Kanselahin';

  @override
  String get tryAgain => 'Subukang muli';

  @override
  String get loading => 'Naglo-load';

  @override
  String get notSet => 'Wala pa';

  @override
  String get errorOfflineTitle => 'Walang koneksyon sa internet';

  @override
  String get errorTitle => 'May nangyaring problema';

  @override
  String get errorNetwork =>
      'Hindi maabot ang ALALAY. Tingnan ang koneksyon sa internet at subukang muli.';

  @override
  String get errorTimeout =>
      'Masyadong natagalan ang sagot ng ALALAY. Subukang muli.';

  @override
  String get errorSessionEnded =>
      'Natapos na ang iyong session. Mag-sign in muli.';

  @override
  String get errorNotAllowed => 'Hindi ito magagawa ng account na ito.';

  @override
  String get errorNotFound => 'Hindi makita ang record.';

  @override
  String get errorInvalid =>
      'May mga detalyeng hindi tinanggap. Suriin ang mga ito at subukang muli.';

  @override
  String get errorRateLimited =>
      'Masyadong maraming request. Maghintay sandali at subukang muli.';

  @override
  String get errorServer => 'Nagkaproblema ang ALALAY. Subukang muli mamaya.';

  @override
  String get errorGeneric => 'May nangyaring problema. Subukang muli.';

  @override
  String get staleOfflineTitle => 'Walang internet';

  @override
  String get staleErrorTitle => 'Hindi ma-refresh';

  @override
  String staleSavedOn(String date) {
    return 'Ipinapakita ang na-save noong $date.';
  }

  @override
  String get staleSaved => 'Ipinapakita ang naka-save sa teleponong ito.';

  @override
  String get navHome => 'Home';

  @override
  String get navVerify => 'I-verify';

  @override
  String get navTransactions => 'Transaksyon';

  @override
  String get navSettings => 'Settings';

  @override
  String get cardTypeSc => 'Senior Citizen';

  @override
  String get cardTypePwd => 'PWD';

  @override
  String get cardTypePwdLong => 'Taong may Kapansanan';

  @override
  String cardTypeSemantics(String type) {
    return '$type na card';
  }

  @override
  String get discountTwenty => '20%';

  @override
  String get discountFive => '5% BNPC';

  @override
  String get discountMixed => '20% at 5%';

  @override
  String get discountTwentyLong => '20% discount para sa senior citizen o PWD';

  @override
  String get discountFiveLong => '5% BNPC discount';

  @override
  String get discountMixedLong => '20% at 5% sa iisang resibo';

  @override
  String get receiptRecorded => 'Naitala';

  @override
  String get receiptNeedsReview => 'Kailangang suriin';

  @override
  String get businessPharmacy => 'Botika';

  @override
  String get businessGrocery => 'Grocery';

  @override
  String get businessRestaurant => 'Restawran';

  @override
  String get businessOther => 'Ibang tindahan';

  @override
  String get categoryMedicine => 'Gamot';

  @override
  String get categoryBnpc => 'Pangunahing bilihin (BNPC)';

  @override
  String get categoryFood => 'Pagkain';

  @override
  String get categoryGeneral => 'Pangkalahatang paninda';

  @override
  String get ok => 'OK';

  @override
  String signInStep(int step, int total) {
    return 'Hakbang $step sa $total';
  }

  @override
  String get signInTitle => 'Mag-sign in sa iyong tindahan';

  @override
  String get signInIntro =>
      'Gamitin ang account ng tindahan mula sa iyong ALALAY administrator.';

  @override
  String get demoModeNotice =>
      'DEMO MODE · Sample na data lamang. Gagana ang kahit anong username at password na hindi blangko.';

  @override
  String get usernameLabel => 'Username';

  @override
  String get usernameHint => 'Username ng tindahan';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'Ilagay ang password';

  @override
  String get showPassword => 'Ipakita ang password';

  @override
  String get hidePassword => 'Itago ang password';

  @override
  String get rememberMe => 'Manatiling naka-sign in sa teleponong ito';

  @override
  String get forgotPassword => 'Nakalimutan ang password?';

  @override
  String get forgotPasswordBody =>
      'Makipag-ugnayan sa iyong ALALAY administrator para ma-reset ang password ng tindahan.';

  @override
  String get signInButton => 'Mag-sign in';

  @override
  String get usernameRequired => 'Ilagay ang username.';

  @override
  String get passwordRequired => 'Ilagay ang password.';

  @override
  String get signInFailedTitle => 'Hindi maka-sign in';

  @override
  String get signInWrong => 'Mali ang username o password.';

  @override
  String get signInSuspended =>
      'Naka-suspend ang account ng tindahang ito. Makipag-ugnayan sa iyong ALALAY administrator.';

  @override
  String get dutyTitle => 'Sino ang naka-duty?';

  @override
  String get dutyIntro =>
      'I-type ang iyong buong pangalan. Ise-save ito kasama ng bawat discount na itatala mo.';

  @override
  String dutyNow(String name) {
    return 'Naka-duty ngayon: $name';
  }

  @override
  String get dutyProceed => 'Magpatuloy';

  @override
  String get dutySignOut => 'Gumamit ng ibang account ng tindahan';

  @override
  String get cashierNameLabel => 'Ilagay ang iyong buong pangalan';

  @override
  String get cashierNameRequired => 'Ilagay ang iyong buong pangalan.';

  @override
  String cashierNameTooLong(int max) {
    return 'Gumamit ng $max na character o mas kaunti.';
  }

  @override
  String get verifyTitle => 'I-verify ang card';

  @override
  String get verifyTabScan => 'I-scan ang ID';

  @override
  String get verifyTabType => 'Ilagay ang numero ng ID';

  @override
  String get scanCameraSemantics => 'Camera para i-scan ang QR code sa card';

  @override
  String get scanChecking => 'Sinusuri ang card…';

  @override
  String get scanTorch => 'Flashlight';

  @override
  String get scanStep1 => 'Hingin ang Senior Citizen o PWD card.';

  @override
  String get scanStep2 => 'Itapat ang camera sa QR code.';

  @override
  String get scanStep3 => 'Huwag gumalaw hanggang lumabas ang resulta.';

  @override
  String get scanPermissionDenied =>
      'Naka-off ang access sa camera. Payagan ang camera para sa ALALAY sa settings ng telepono, o ilagay na lang ang numero ng ID.';

  @override
  String get scanUnsupported =>
      'Hindi makapag-scan ng QR code ang teleponong ito. Ilagay na lang ang numero ng ID.';

  @override
  String get scanCameraFailed =>
      'Hindi mabuksan ang camera. Ilagay na lang ang numero ng ID.';

  @override
  String get typeTitle => 'I-type ang numero ng ID';

  @override
  String get typeIntro =>
      'Gamitin ito kapag ayaw ma-scan ang QR code. Ang SC- o PWD- sa simula ang nagsasabi ng uri ng card.';

  @override
  String get idNumberLabel => 'Numero ng ID';

  @override
  String get idNumberRequired => 'Ilagay ang numero ng ID.';

  @override
  String idNumberFormat(String sc, String pwd) {
    return 'Gamitin ang format na $sc o $pwd.';
  }

  @override
  String get verifyIdButton => 'I-verify ang ID';

  @override
  String get verifyChecking => 'Sinusuri ang card';

  @override
  String get resultTitle => 'Pagsuri ng card';

  @override
  String get resultValidTitle => 'May bisang card';

  @override
  String get resultValidBody => 'Maaari nang ituloy ang transaksyon.';

  @override
  String get resultNotValidTitle => 'Walang bisa';

  @override
  String get reasonNotRegistered =>
      'Hindi nakarehistro sa ALALAY ang numerong ito.';

  @override
  String get reasonInactive => 'Hindi aktibo ang card na ito.';

  @override
  String get reasonRevoked => 'Binawi na ang card na ito.';

  @override
  String get reasonExpired => 'Expired na ang card na ito.';

  @override
  String reasonExpiredOn(String date) {
    return 'Nag-expire ang card na ito noong $date.';
  }

  @override
  String get resultUnreadableTitle => 'Hindi mabasa ang QR code';

  @override
  String get resultUnreadableBody =>
      'Walang numero ng ID ng ALALAY ang QR code. I-scan muli ang QR code o i-type ang numero ng ID.';

  @override
  String get resultNetworkTitle => 'Hindi masuri ang card';

  @override
  String get resultCardholder => 'Cardholder';

  @override
  String get resultCardType => 'Uri ng card';

  @override
  String get resultCardNumber => 'Numero ng card';

  @override
  String maskedNumberSemantics(String last) {
    return 'bahagyang nakatago, nagtatapos sa $last';
  }

  @override
  String get resultValidUntil => 'May bisa hanggang';

  @override
  String get resultNoExpiry => 'Walang petsa ng pag-expire';

  @override
  String get resultNumberChecked => 'Numerong sinuri';

  @override
  String get resultContinue => 'Ituloy ang transaksyon';

  @override
  String get resultVerifyAnother => 'Mag-verify ng ibang card';

  @override
  String get resultScanAgain => 'I-scan muli';

  @override
  String get resultEnterId => 'Ilagay ang ID';

  @override
  String get labelReference => 'Reference';

  @override
  String get labelPurchase => 'Halaga ng binili';

  @override
  String get labelDiscount => 'Discount';

  @override
  String get labelDiscountType => 'Uri ng discount';

  @override
  String get labelCategories => 'Kategorya ng mga item';

  @override
  String get labelStatus => 'Status';

  @override
  String get labelDateTime => 'Petsa at oras';

  @override
  String get labelCashier => 'Cashier';

  @override
  String get labelEstablishment => 'Establisimyento';

  @override
  String get labelOrNumber => 'Numero ng OR';

  @override
  String get valueNotRead => 'Hindi nabasa';

  @override
  String get valueForReview => 'Susuriin pa';

  @override
  String get captureTitle => 'Larawan ng resibo';

  @override
  String get captureFrameHint => 'Ipasok ang buong resibo sa loob ng frame';

  @override
  String get captureTips =>
      'Ilapag ito nang patag sa maliwanag na lugar. Dapat mabasa ang total at discount.';

  @override
  String get captureTakePhoto => 'Kumuha ng larawan';

  @override
  String get captureCameraDenied =>
      'Naka-off ang access sa camera. Payagan ang camera para sa ALALAY sa settings ng telepono.';

  @override
  String get captureCameraFailed => 'Hindi mabuksan ang camera. Subukang muli.';

  @override
  String get captureCameraTitle => 'Hindi magamit ang camera';

  @override
  String get previewTitle => 'Silipin ang resibo';

  @override
  String get previewPhotoSemantics =>
      'Larawan ng resibo. I-pinch para mag-zoom.';

  @override
  String get previewRetake => 'Kunan muli';

  @override
  String get previewRead => 'Basahin ang resibo';

  @override
  String get previewReading => 'Binabasa ang resibo…';

  @override
  String get previewOnDevice => 'Sa teleponong ito binabasa ang resibo.';

  @override
  String get unclearTitle => 'Hindi malinaw ang larawan';

  @override
  String get unclearAgainTitle => 'Hindi pa rin malinaw ang larawan';

  @override
  String get unclearRetakeBody => 'Kumuha ng isa pang larawan.';

  @override
  String get rescanReceipt => 'I-scan muli ang resibo';

  @override
  String get unclearAgainBody =>
      'I-scan muli ang resibo, o magpatuloy gamit ang larawang ito at i-save para suriin.';

  @override
  String get unclearContinue => 'Ituloy gamit ang larawang ito';

  @override
  String get unclearTooDark =>
      'Masyadong madilim. Lumipat sa mas maliwanag na lugar.';

  @override
  String get unclearTooBright =>
      'Masyadong maliwanag o may silaw. Iwasan ang direktang ilaw sa resibo.';

  @override
  String get unclearTooSmall =>
      'Masyadong maliit ang larawan. Lumapit para mapuno ng resibo ang frame.';

  @override
  String get unclearUnreadable => 'Hindi mabuksan ang larawan.';

  @override
  String get unclearNotEnoughText =>
      'Kulang ang nabasang text. Ipasok ang buong resibo sa frame at huwag gumalaw.';

  @override
  String get unclearValuesMissing =>
      'Hindi makita ang total, ang discount o kung ito ay 5% o 20%. Siguraduhing kasama sa larawan ang mga linyang ito.';

  @override
  String get unclearDiscountAboveTotal =>
      'Hindi tugma ang mga nabasang halaga. Kunan muli ng larawan.';

  @override
  String get checkTitle => 'Suriin bago i-save';

  @override
  String get checkBody =>
      'Ihambing ang mga halagang ito sa papel na resibo. Kung may mali, i-scan muli ang resibo.';

  @override
  String get checkPurchaseHelper =>
      'Ang halaga ng binili ay ang total bago ibawas ang discount.';

  @override
  String get checkCategoriesSuggested =>
      'Walang nakilalang pangalan ng item, kaya batay ang kategorya sa uri ng tindahan.';

  @override
  String get checkPhotoAttached =>
      'Ise-save ang larawan kasama ng record na ito.';

  @override
  String get checkViewPhoto => 'Tingnan ang larawan';

  @override
  String get checkSave => 'I-save ang Transaksyon';

  @override
  String get checkSaving => 'Sine-save';

  @override
  String get checkNeedsReviewTitle => 'Ise-save para suriin';

  @override
  String get checkUnclearBody =>
      'Hindi pa rin malinaw ang larawan. Babasahin ng review team ang mga halaga mula sa larawan. Hanggang doon, hindi muna ipapakita o bibilangin ang mga ito.';

  @override
  String get checkSaveForReview => 'I-save para suriin';

  @override
  String get checkStillWrong => 'Mali pa rin? I-save para suriin';

  @override
  String get checkWrongTitle => 'I-save para suriin?';

  @override
  String get checkWrongBody =>
      'Gawin lang ito kung mali pa rin ang mga halaga pagkatapos i-scan muli. Babasahin ng review team ang mga halaga mula sa larawan. Hanggang doon, hindi muna ipapakita o bibilangin ang mga ito.';

  @override
  String get reviewMixed => 'May 5% at 20% discount ang resibong ito.';

  @override
  String get reviewUnclear => 'Hindi malinaw ang larawan.';

  @override
  String get reviewWrongValues =>
      'Iniulat ng cashier na mali ang nabasang mga halaga.';

  @override
  String get reviewNext =>
      'Susuriin ng review team ang record na ito gamit ang larawan.';

  @override
  String get saveFailedTitle => 'Hindi na-save';

  @override
  String get saveOfflineBody =>
      'Naputol ang koneksyon. I-save muli kapag may koneksyon na. Hindi mase-save nang dalawang beses ang resibo.';

  @override
  String get saveCardExpired =>
      'Nag-expire ang card bago ma-save. Walang na-save.';

  @override
  String get saveCardNotValid =>
      'Wala nang bisa ang card sa ALALAY. Walang na-save.';

  @override
  String get saveDuplicateReceipt =>
      'Naitala na sa tindahang ito ang numero ng resibong ito.';

  @override
  String get savePhotoProblem =>
      'Hindi maipadala ang larawan ng resibo. I-scan muli ang resibo, saka i-save.';

  @override
  String get changeCashier => 'Palitan ang cashier';

  @override
  String get savedTitle => 'Na-save';

  @override
  String savedReference(String reference) {
    return 'Reference $reference';
  }

  @override
  String get savedSummary => 'Buod';

  @override
  String get viewDetails => 'Tingnan ang detalye';

  @override
  String get captureLostPhotoTitle => 'Kumuha ulit ng larawan';

  @override
  String get captureLostPhotoBody =>
      'Nagsara ang ALALAY habang bukas ang camera. Hindi itinabi ang larawang iyon dahil hindi ito maitutugma sa card check na ito.';

  @override
  String get checkPhotoTitle => 'Larawan ng resibo';

  @override
  String get homeOnDuty => 'Cashier na naka-duty';

  @override
  String get homeTodayCount => 'Mga transaksyon ngayong araw';

  @override
  String get homeTodayDiscount => 'Kabuuang discount na naibigay';

  @override
  String get homeToday => 'Ngayong araw';

  @override
  String get homeVerifyCard => 'I-verify ang card';

  @override
  String get homeTodayEmpty => 'Wala pang transaksyon ngayong araw.';

  @override
  String get homeTodayError =>
      'Hindi ma-load ang mga transaksyon ngayong araw.';

  @override
  String homeChartTitle(int days) {
    return 'Discount bawat araw, nakaraang $days araw';
  }

  @override
  String homeChartEmpty(int days) {
    return 'Walang naitalang discount sa nakaraang $days araw.';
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
      other: '$count na transaksyon',
      one: '$count transaksyon',
    );
    return '$_temp0';
  }

  @override
  String receiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count na resibo',
      one: '$count resibo',
    );
    return '$_temp0';
  }

  @override
  String totalLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wala pa sa kabuuang ito ang $count resibong susuriin.',
      one: 'Wala pa sa kabuuang ito ang $count resibong susuriin.',
    );
    return '$_temp0';
  }

  @override
  String get historyTabReceipts => 'Mga resibo';

  @override
  String get historyTabDiscounts => 'Kasaysayan ng discount';

  @override
  String get historySearchReceipts => 'Reference, OR o pangalan';

  @override
  String get historySearchDiscounts => 'Pangalan, ID o reference';

  @override
  String get clearSearch => 'Burahin ang hinahanap';

  @override
  String get historyDateRange => 'Saklaw ng petsa';

  @override
  String get historyCardType => 'Uri ng card';

  @override
  String get historyStatus => 'Status';

  @override
  String get filterAll => 'Lahat';

  @override
  String get filterToday => 'Ngayong araw';

  @override
  String get filterLast7 => 'Nakaraang 7 araw';

  @override
  String get filterLast30 => 'Nakaraang 30 araw';

  @override
  String get filterCustom => 'Pumili ng petsa';

  @override
  String get filterClear => 'Alisin ang mga filter';

  @override
  String get filterDatesTitle => 'Ipakita ang mga petsa';

  @override
  String get historyYesterday => 'Kahapon';

  @override
  String historyDayTotal(String amount) {
    return '$amount na discount';
  }

  @override
  String get historyEmpty =>
      'Wala pang transaksyon. Dito lalabas ang mga naitalang discount.';

  @override
  String get historyNoMatch =>
      'Walang transaksyong tugma sa hinahanap o sa mga filter.';

  @override
  String get receiptsEmpty => 'Wala pang larawan ng resibo.';

  @override
  String get receiptsNoMatch =>
      'Walang resibong tugma sa hinahanap o sa mga petsa.';

  @override
  String receiptOrNumber(String number) {
    return 'OR $number';
  }

  @override
  String historyWindowNote(int days) {
    return 'Ipinapakita ang nakaraang $days araw.';
  }

  @override
  String get detailsTitle => 'Detalye ng transaksyon';

  @override
  String get detailsNotFoundTitle => 'Hindi nakita ang transaksyon';

  @override
  String get detailsNotFoundBody =>
      'Walang record ang iyong tindahan na may ganitong reference number.';

  @override
  String get detailsViewReceipt => 'Tingnan ang larawan ng resibo';

  @override
  String get receiptTitle => 'Digital na resibo';

  @override
  String get receiptLinked => 'Kaugnay na transaksyon';

  @override
  String get receiptPhotoError => 'Hindi ma-load ang larawan ng resibo.';

  @override
  String get receiptPhotoMissing =>
      'Walang larawan ng resibo ang record na ito.';

  @override
  String get receiptPhotoLoading => 'Nilo-load ang larawan ng resibo';

  @override
  String get settingsCashierAccount => 'Account ng cashier';

  @override
  String get settingsEstablishment => 'Detalye ng establisimyento';

  @override
  String get settingsName => 'Pangalan';

  @override
  String get settingsBranch => 'Sangay';

  @override
  String get settingsBranchCode => 'Code ng sangay';

  @override
  String get settingsType => 'Uri';

  @override
  String get settingsLanguage => 'Wika ng app';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFilipino => 'Filipino';

  @override
  String get settingsLanguageNote => 'Naka-save sa teleponong ito.';

  @override
  String get settingsChangeCashierBody =>
      'I-type ang pangalan ng cashier na naka-duty ngayon.';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsPrivacyMasked =>
      'Laging bahagyang nakatago ang mga numero ng card. Ginagamit lang ang buong numero para i-check ang card at i-save ang discount, at hindi ito itinatabi sa teleponong ito.';

  @override
  String get settingsPrivacyPhotoKept =>
      'Sine-save ang larawan ng resibo kasama ng record para ma-check ito ng review team.';

  @override
  String get settingsPrivacyOnDevice =>
      'Binabasa ang resibo sa teleponong ito. Hindi sine-save ang mga card check na hindi pumasa.';

  @override
  String get logoutButton => 'Mag-log out';

  @override
  String get logoutTitle => 'Mag-log out?';

  @override
  String get logoutBody =>
      'Kailangan mong mag-sign in ulit para magamit ang ALALAY.';

  @override
  String get unconfirmedTitle => 'May save na hindi nakumpirma';

  @override
  String get unconfirmedBody =>
      'Walang natanggap na sagot ang huling save para sa card na ito. Tapusin muna ito para isang beses lang maitala ang resibo.';

  @override
  String get unconfirmedFinish => 'Tapusin ang pag-save';

  @override
  String get unconfirmedRemove => 'Alisin ang save na ito';

  @override
  String get unconfirmedRemoveTitle => 'Alisin ang save na ito?';

  @override
  String get unconfirmedRemoveBody =>
      'Alisin lang ito kung hindi natuloy ang benta. Kung naitala na ito ng ALALAY, mananatili ito sa Transaksyon.';

  @override
  String get unconfirmedRemoveConfirm => 'Alisin';

  @override
  String get unconfirmedOffline =>
      'Naputol muli ang koneksyon. I-tap ang Tapusin ang pag-save kapag may koneksyon na. Hindi mase-save nang dalawang beses ang resibo.';

  @override
  String get unconfirmedPhotoGone =>
      'Hindi nakarating sa ALALAY ang save na iyon, at wala na sa teleponong ito ang larawan nito. Ituloy ang transaksyon para itala muli ang resibo.';
}
