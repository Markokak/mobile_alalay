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
  String get ok => 'OK';

  @override
  String get tryAgain => 'Subukang muli';

  @override
  String get loading => 'Naglo-load';

  @override
  String get seeAll => 'Tingnan lahat';

  @override
  String get view => 'Tingnan';

  @override
  String get errorOfflineTitle => 'Walang koneksiyon sa internet';

  @override
  String get errorTitle => 'May nangyaring problema';

  @override
  String get errorNetwork =>
      'Hindi maabot ang ALALAY. Tingnan ang iyong koneksiyon sa internet at subukang muli.';

  @override
  String get errorTimeout =>
      'Masyadong natagalan ang sagot ng ALALAY. Subukang muli.';

  @override
  String get errorSessionEnded =>
      'Natapos na ang iyong session. Mag-log in muli.';

  @override
  String get errorNotAllowed => 'Hindi ito mabubuksan ng iyong account.';

  @override
  String get errorNotFound => 'Hindi namin makita ang record na ito.';

  @override
  String get errorInvalid =>
      'May mga detalyeng hindi tinanggap. Suriin ang mga ito at subukang muli.';

  @override
  String get errorLocked =>
      'Masyadong maraming subok. Maghintay muna bago subukang muli.';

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
  String get loginIdLabel => 'Numero ng ID';

  @override
  String loginIdHint(String example) {
    return 'Gaya ng nakalimbag sa iyong card, hal. $example';
  }

  @override
  String get loginPasswordLabel => 'Password';

  @override
  String get loginPasswordHint => 'Ilagay ang iyong password';

  @override
  String get showPassword => 'Ipakita ang password';

  @override
  String get hidePassword => 'Itago ang password';

  @override
  String get loginRememberMe => 'Tandaan ang aking numero ng ID';

  @override
  String get loginRememberedTitle => 'Ang iyong numero ng ID';

  @override
  String loginRememberedSemantics(String maskedId) {
    return 'Ang naka-save mong numero ng ID, bahagyang nakatago: $maskedId';
  }

  @override
  String get loginUseAnotherId => 'Gumamit ng ibang numero ng ID';

  @override
  String get loginForgotPassword => 'Nakalimutan ang password?';

  @override
  String get loginButton => 'Mag-log In';

  @override
  String get loginFirstTime => 'Unang beses gamitin ang ALALAY?';

  @override
  String get loginActivateButton => 'I-activate ang iyong Account';

  @override
  String get loginIdRequired => 'Ilagay ang iyong numero ng ID.';

  @override
  String get loginPasswordRequired => 'Ilagay ang iyong password.';

  @override
  String get loginInvalidCredentials => 'Mali ang numero ng ID o password.';

  @override
  String get loginAccountDisabled =>
      'Naka-off ang account na ito. Makipag-ugnayan sa OSCA kung ikaw ay senior citizen, o sa PDAO kung ikaw ay taong may kapansanan.';

  @override
  String get forgotPasswordTitle => 'Nakalimutan ang password?';

  @override
  String get forgotPasswordBody =>
      'Hindi pa maaaring i-reset ang password sa app. Makipag-ugnayan sa OSCA kung ikaw ay senior citizen, o sa PDAO kung ikaw ay taong may kapansanan. Tutulungan ka nilang makapasok muli sa iyong account.';

  @override
  String get claimTitle => 'I-activate ang iyong account';

  @override
  String get claimIntro =>
      'Gamitin ang numero ng ID at petsa ng kapanganakan na nakalimbag sa iyong senior citizen o PWD card. Pagkatapos, pumili ng password.';

  @override
  String get claimBirthdateLabel => 'Petsa ng kapanganakan';

  @override
  String get claimBirthdatePickerHelp => 'Petsa ng kapanganakan sa iyong card';

  @override
  String get claimBirthdateChoose => 'Piliin ang iyong petsa ng kapanganakan';

  @override
  String claimBirthdateSemantics(String date) {
    return 'Petsa ng kapanganakan: $date';
  }

  @override
  String get claimBirthdateNotChosenSemantics =>
      'Petsa ng kapanganakan, hindi pa napipili';

  @override
  String get claimNewPasswordLabel => 'Bagong password';

  @override
  String claimPasswordHelper(int min) {
    return 'Hindi bababa sa $min na character';
  }

  @override
  String get claimConfirmPasswordLabel => 'I-type muli ang password';

  @override
  String claimIdFormatError(String example) {
    return 'Suriin ang numero ng ID. Ganito ang itsura nito: $example.';
  }

  @override
  String get claimBirthdateRequired =>
      'Piliin ang iyong petsa ng kapanganakan.';

  @override
  String claimPasswordTooShort(int min) {
    return 'Gumamit ng hindi bababa sa $min na character.';
  }

  @override
  String get claimPasswordMismatch => 'Hindi magkapareho ang mga password.';

  @override
  String get claimConsentRequired =>
      'Basahin at tanggapin ang abiso sa privacy para makapagpatuloy.';

  @override
  String get claimConsentText =>
      'Nabasa ko at tinatanggap ko ang abiso sa privacy ng ALALAY.';

  @override
  String get claimReadNotice => 'Basahin ang abiso sa privacy';

  @override
  String get claimButton => 'I-activate at mag-log in';

  @override
  String get claimMismatch =>
      'Hindi namin maitugma ang mga detalyeng ito sa isang aktibong card. Suriin ang numero ng ID at petsa ng kapanganakan na nakalimbag sa iyong card.';

  @override
  String get claimAlreadyClaimed =>
      'May account na ang card na ito. Mag-log in gamit ang iyong password.';

  @override
  String get claimGoToLogin => 'Pumunta sa log in';

  @override
  String get privacyTitle => 'Abiso sa privacy';

  @override
  String get privacyPocTitle => 'Subok na bersyon lang';

  @override
  String get privacyPocBody =>
      'Sample data lamang ang gamitin. Huwag maglagay ng totoong personal na impormasyon.';

  @override
  String get privacyWhoRunsTitle => 'Sino ang nagpapatakbo ng ALALAY';

  @override
  String get privacyWhoRunsBody =>
      'Ang ALALAY ay capstone project ng mga estudyante ng National University, Quezon City. Ang bersiyong ito ay proof of concept na gumagamit lamang ng sample data.';

  @override
  String get privacyKeepsTitle => 'Ano ang itinatago ng ALALAY tungkol sa iyo';

  @override
  String get privacyKeepsBody =>
      '• Ang numero ng ID ng iyong card, ang iyong pangalan gaya ng nakalimbag sa card, ang uri ng card, kung aktibo ang card, at ang petsa ng pag-expire nito kung mayroon.\n• Ang iyong barangay. Hindi kailanman itinatago ng ALALAY ang buo mong address.\n• Ang iyong petsa ng kapanganakan, na ginagamit lamang para matiyak na sa iyo ang card kapag ina-activate mo ito. Hindi ito kailanman ipinapakita o ibinabalik sa anumang app.\n• Ang iyong password, na itinatago lamang sa anyong hindi na mababasa pabalik.\n• Ang mga discount na naitala kapag ipinakita mo ang iyong card sa isang kalahok na tindahan: tindahan, branch, petsa, mga halaga, uri ng discount at reference number.';

  @override
  String get privacyNotCollectTitle => 'Ano ang hindi kinokolekta ng ALALAY';

  @override
  String get privacyNotCollectBody =>
      'Ang iyong lokasyon, contacts, litrato o file. Walang advertising o analytics tracking sa app na ito. Hindi itinatala ang mga pagsusuri ng card na hindi pumasa.';

  @override
  String get privacyWhyTitle => 'Bakit';

  @override
  String get privacyWhyBody =>
      'Para ipakita ang iyong digital card at ang QR code nito, ang natitira sa iyong lingguhang BNPC discount, ang iyong natipid at ang kasaysayan ng iyong mga discount, at para ipakita ang mga anunsiyo mula sa lungsod, OSCA at PDAO para sa uri ng iyong card at sa iyong barangay.';

  @override
  String get privacyWhoSeesTitle => 'Sino ang nakakakita nito';

  @override
  String get privacyWhoSeesBody =>
      'Ikaw. Kapag sinuri ng cashier sa isang kalahok na tindahan ang iyong card, makikita ng tindahan ang iyong numero ng ID, pangalan, uri ng card, barangay, status ng card, petsa ng pag-expire, at kung magkano na ang nagamit mo sa iyong lingguhang BNPC discount. Maaaring suriin ng awtorisadong kawani ng OSCA at PDAO ang mga record sa ALALAY web portal.';

  @override
  String get privacyPhoneTitle => 'Sa teleponong ito';

  @override
  String get privacyPhoneBody =>
      'Ang iyong login session at ang teksto ng iyong QR code ay itinatago sa secure storage ng telepono. Kung pipiliin mo ang \"Tandaan ang aking numero ng ID\", doon din itatago ang iyong numero ng ID, pero hindi kailanman ang iyong password. May kopya ng mga detalye ng iyong card (nakatago ang numero ng ID) at ng iyong mga huling transaksiyon para makita mo ang mga ito kahit walang internet. Kapag nag-log out ka, buburahin ang lahat ng ito maliban sa natandaang numero ng ID at sa iyong mga setting (wika, laki ng teksto at contrast).';

  @override
  String get privacyRightsTitle => 'Ang iyong mga karapatan';

  @override
  String get privacyRightsBody =>
      'Sa ilalim ng Data Privacy Act of 2012 (RA 10173), maaari mong hilinging makita, itama o burahin ang iyong impormasyon. Makipag-ugnayan sa OSCA kung ikaw ay senior citizen, o sa PDAO kung ikaw ay taong may kapansanan.';

  @override
  String get navHome => 'Home';

  @override
  String get navMyCard => 'Aking Card';

  @override
  String get navHistory => 'Kasaysayan';

  @override
  String get navProfile => 'Profile';

  @override
  String get homeWelcome => 'Maligayang pagdating,';

  @override
  String get homeMyCard => 'Aking card';

  @override
  String get homeViewMyCard => 'Tingnan ang Aking Card';

  @override
  String get homeMyDiscounts => 'Aking mga discount';

  @override
  String get homeTotalDiscounts => 'Kabuuang discount na natanggap';

  @override
  String homeFromPurchases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mula sa $count pagbili',
      one: 'mula sa $count pagbili',
      zero: 'Wala pang pagbili',
    );
    return '$_temp0';
  }

  @override
  String get homeLatestDiscounts => 'Mga pinakabagong discount';

  @override
  String get homeNoDiscounts =>
      'Wala pang discount. Lalabas ang mga ito dito kapag ipinakita mo ang iyong card sa isang kalahok na tindahan.';

  @override
  String homeSaved(String amount) {
    return 'Natipid: $amount';
  }

  @override
  String get homeDiscountNotConfirmed => 'Hindi pa kumpirmado ang discount';

  @override
  String homeViewTransactionSemantics(String store, String date) {
    return 'Tingnan ang pagbili sa $store noong $date';
  }

  @override
  String get homeSeeAllTransactions => 'Tingnan lahat ng transaksiyon';

  @override
  String get homeAnnouncements => 'Mga anunsiyo';

  @override
  String get homeNoAnnouncements => 'Walang anunsiyo para sa iyo sa ngayon.';

  @override
  String get homeSeeAllAnnouncements => 'Tingnan lahat ng anunsiyo';

  @override
  String get homeStoresTitle => 'Saan magagamit ang iyong card';

  @override
  String get homeStoresBody =>
      'Tingnan ang mga tindahang nagtatala ng discount gamit ang ALALAY.';

  @override
  String get homeStoresButton => 'Mga kalahok na tindahan';

  @override
  String get homeLoadingCard => 'Nilo-load ang iyong card';

  @override
  String get homeSavingsError => 'Hindi ma-load ang iyong kabuuan.';

  @override
  String get homeTransactionsError =>
      'Hindi ma-load ang mga pinakabago mong discount.';

  @override
  String get homeAnnouncementsError => 'Hindi ma-load ang mga anunsiyo.';

  @override
  String get cardValidTitle => 'May bisa ang iyong card';

  @override
  String cardValidUntil(String date) {
    return 'May bisa hanggang $date';
  }

  @override
  String get cardNoExpiryLine => 'Walang petsa ng pag-expire ang card na ito.';

  @override
  String get cardExpiredTitle => 'Expired na ang iyong card';

  @override
  String cardExpiredOn(String date) {
    return 'Nag-expire noong $date';
  }

  @override
  String cardExpiredBody(String office) {
    return 'I-renew ito sa $office para patuloy kang makakuha ng discount.';
  }

  @override
  String get cardInactiveTitle => 'Hindi aktibo ang iyong card';

  @override
  String cardInactiveBody(String office) {
    return 'Hindi maibibigay ng mga tindahan ang iyong discount sa pamamagitan ng ALALAY. Makipag-ugnayan sa $office.';
  }

  @override
  String get bnpcTitle => 'BNPC discount ngayong linggo';

  @override
  String bnpcLeftOf(String cap) {
    return 'natitira sa $cap';
  }

  @override
  String bnpcRemainingSemantics(String remaining, String cap) {
    return '$remaining ang natitira sa $cap ngayong linggo';
  }

  @override
  String get bnpcUsedLabel => 'Nagamit na lingguhang BNPC discount';

  @override
  String bnpcUsedValue(String used, String cap) {
    return '$used sa $cap';
  }

  @override
  String bnpcUsedIn(int count, String used) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nagamit ang $used sa $count pagbili',
      one: 'Nagamit ang $used sa $count pagbili',
      zero: 'Hindi pa nagagamit ngayong linggo',
    );
    return '$_temp0';
  }

  @override
  String get bnpcCapReached =>
      'Naabot mo na ang BNPC limit ngayong linggo. Makukuha mo pa rin ang 20% discount kung saan ito pinapayagan.';

  @override
  String bnpcResets(String date) {
    return 'Magre-reset sa $date.';
  }

  @override
  String get bnpcLoading => 'Nilo-load ang natitira ngayong linggo';

  @override
  String get bnpcError => 'Hindi ma-load ang natitira ngayong linggo.';

  @override
  String get rulesTitle => 'Ang iyong mga discount';

  @override
  String get rulesSpecialSc =>
      '20% discount at VAT exemption sa mga kwalipikadong produkto at serbisyo (RA 9994).';

  @override
  String get rulesSpecialPwd =>
      '20% discount at VAT exemption sa mga kwalipikadong produkto at serbisyo (RA 7277, inamyendahan ng RA 10754).';

  @override
  String rulesBnpc(String cap, String purchases) {
    return '5% discount sa mga pangunahing bilihin (BNPC), hanggang $cap na discount bawat linggo sa $purchases na halaga ng pinamili (JAO 24-02).';
  }

  @override
  String get cardTitle => 'ALALAY Beneficiary Card';

  @override
  String get cardSampleBadge => 'Sample na card';

  @override
  String get cardSampleNote =>
      'Sample na card para sa isang school project. Hindi ito government ID.';

  @override
  String get cardNumberLabel => 'Numero ng card';

  @override
  String cardNumberSemantics(String masked) {
    return 'Numero ng card, bahagyang nakatago: $masked';
  }

  @override
  String get cardValidUntilLabel => 'May bisa hanggang';

  @override
  String get cardExpiredOnLabel => 'Nag-expire noong';

  @override
  String get cardNoExpiry => 'Walang expiry';

  @override
  String get cardStatusLabel => 'Status';

  @override
  String get cardIssuedByLabel => 'Inisyu ng';

  @override
  String get cardShowToCashier => 'Ipakita ang QR code na ito sa cashier.';

  @override
  String get cardShowFullScreen => 'Ipakita nang full screen';

  @override
  String get cardQrSemantics =>
      'QR code ng iyong card. Ipakita ito sa cashier.';

  @override
  String get cardQrLoading => 'Nilo-load ang iyong QR code';

  @override
  String get cardQrOffline =>
      'Kumonekta sa internet kahit minsan para ma-load ang iyong QR code. Pagkatapos noon, gagana na rin ito kahit walang internet.';

  @override
  String get cardQrError => 'Hindi ma-load ang iyong QR code.';

  @override
  String cardExpiredNotice(String office) {
    return 'Expired na ang card na ito. I-renew ito sa $office para patuloy kang makakuha ng discount. Makikita ng mga tindahan na expired na ito.';
  }

  @override
  String cardInactiveNotice(String office) {
    return 'Hindi aktibo ang card na ito, kaya hindi maibibigay ng mga tindahan ang discount sa pamamagitan ng ALALAY. Makipag-ugnayan sa $office.';
  }

  @override
  String get qrHoldSteady =>
      'Hawakan nang matatag ang iyong telepono habang ini-scan ng cashier.';

  @override
  String get statusValid => 'May bisa';

  @override
  String get statusExpired => 'Expired';

  @override
  String get statusInactive => 'Hindi aktibo';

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
  String get discountMixed => '20% at 5%';

  @override
  String get discountTwentyLong => '20% discount para sa senior citizen o PWD';

  @override
  String get discountFiveLong => '5% BNPC discount';

  @override
  String get discountMixedLong => '20% at 5% sa iisang resibo';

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
  String get receiptRecorded => 'Naitala';

  @override
  String get receiptUnderReview => 'Sinusuri';

  @override
  String get notConfirmed => 'Hindi pa kumpirmado';

  @override
  String totalLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hindi pa kasama sa kabuuang ito ang $count pagbiling sinusuri.',
      one: 'Hindi pa kasama sa kabuuang ito ang $count pagbiling sinusuri.',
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
    return 'Mula $date';
  }

  @override
  String dateUntil(String date) {
    return 'Hanggang $date';
  }

  @override
  String get historyTotalTitle => 'Kabuuang discount na natanggap';

  @override
  String historyTotalCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagbili',
      one: '$count pagbili',
      zero: 'Walang pagbili',
    );
    return '$_temp0';
  }

  @override
  String get historyTotalNoteDates =>
      'Ang kabuuang ito ay para lamang sa mga petsang pinili mo, hindi sa ibang filter.';

  @override
  String get historyTotalNoteDatesAndType =>
      'Ang kabuuang ito ay para lamang sa mga petsa at uri ng discount na pinili mo, hindi sa ibang filter.';

  @override
  String get historyTotalNoteAll =>
      'Hindi nababago ng mga filter ang kabuuang ito.';

  @override
  String get historyTotalNoteType =>
      'Ang kabuuang ito ay para lamang sa uri ng discount na pinili mo, hindi sa ibang filter.';

  @override
  String get historyClearDates => 'Alisin ang petsa';

  @override
  String get historyClearStore => 'Alisin ang tindahan';

  @override
  String get historyTotalError => 'Hindi ma-load ang kabuuan.';

  @override
  String get historyFiltersTitle => 'Mga filter';

  @override
  String historyFiltersOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ang naka-on',
      one: '$count ang naka-on',
      zero: 'Walang naka-on',
    );
    return '$_temp0';
  }

  @override
  String get historyFiltersShow => 'Ipakita';

  @override
  String get historyFiltersHide => 'Itago';

  @override
  String get historySearchLabel =>
      'Maghanap ayon sa tindahan o reference number';

  @override
  String get historySearchHint => 'Pangalan ng tindahan o ALY-…';

  @override
  String get historyDateLabel => 'Petsa';

  @override
  String get historyAllDates => 'Lahat ng petsa';

  @override
  String get historyDatePickerHelp => 'Ipakita ang mga pagbili mula';

  @override
  String get historyStoreLabel => 'Tindahan';

  @override
  String get historyAllStores => 'Lahat ng tindahan';

  @override
  String get historyStorePickerTitle => 'Pumili ng tindahan';

  @override
  String get historyStoresLoading => 'Nilo-load ang iyong mga tindahan';

  @override
  String get historyNoStores => 'Wala pang tindahan sa iyong kasaysayan.';

  @override
  String get historyDiscountTypeLabel => 'Uri ng discount';

  @override
  String get historyStoreTypeLabel => 'Uri ng tindahan';

  @override
  String get filterAll => 'Lahat';

  @override
  String get historyClearFilters => 'Alisin lahat ng filter';

  @override
  String historyShowing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ipinapakita ang $count transaksiyon',
      one: 'Ipinapakita ang $count transaksiyon',
      zero: 'Walang transaksiyon',
    );
    return '$_temp0';
  }

  @override
  String historySavedTotal(String amount) {
    return '$amount ang natipid';
  }

  @override
  String get historyDiscountReceived => 'Natanggap na discount';

  @override
  String get historyViewDetails => 'Tingnan';

  @override
  String historyViewDetailsSemantics(String store, String date) {
    return 'Tingnan ang detalye ng pagbili sa $store noong $date';
  }

  @override
  String get historyEmptyTitle => 'Wala pang pagbili';

  @override
  String get historyEmptyBody =>
      'Lalabas dito ang mga discount na naitala kapag ipinakita mo ang iyong card sa isang kalahok na tindahan.';

  @override
  String get historyNoMatchTitle => 'Walang tugmang pagbili';

  @override
  String get historyNoMatchBody => 'Subukan ang ibang filter o petsa.';

  @override
  String get loadMore => 'Mag-load pa';

  @override
  String get loadingMore => 'Naglo-load pa';

  @override
  String get historyLoading => 'Nilo-load ang iyong kasaysayan';

  @override
  String historySearchCapped(int count) {
    return 'Sakop ng paghahanap ang iyong pinakabagong $count pagbili.';
  }

  @override
  String get historyLoadingAll =>
      'Nilo-load ang buo mong kasaysayan para sa paghahanap';

  @override
  String detailsBranch(String branch) {
    return 'Sangay sa $branch';
  }

  @override
  String get detailsAmounts => 'Mga halaga';

  @override
  String get detailsPurchaseAmount => 'Halaga ng pinamili';

  @override
  String detailsDiscount(String type) {
    return 'Discount ($type)';
  }

  @override
  String get detailsViewReceipt => 'Tingnan ang Resibo';

  @override
  String get detailsRecord => 'Talaan';

  @override
  String get detailsReference => 'Reference number';

  @override
  String get detailsStatus => 'Status';

  @override
  String get detailsDiscountType => 'Uri ng discount';

  @override
  String get detailsItems => 'Mga binili';

  @override
  String get detailsCardUsed => 'Card na ginamit';

  @override
  String get detailsStoreType => 'Uri ng tindahan';

  @override
  String detailsHelp(String office) {
    return 'May mali ba? Makipag-ugnayan sa $office at ibigay ang reference number.';
  }

  @override
  String get detailsUnderReviewTitle => 'Sinusuri';

  @override
  String get detailsUnderReviewBody =>
      'Susuriin ng kawani ng OSCA o PDAO ang resibong ito. Mananatiling nakatala ang iyong discount.';

  @override
  String get detailsUnderReviewNoAmount =>
      'Babasahin ng kawani ng OSCA o PDAO ang mga halaga mula sa larawan ng resibo. Hanggang doon, hindi muna kasama ang mga ito sa iyong kabuuan.';

  @override
  String get detailsBackToHistory => 'Bumalik sa Kasaysayan';

  @override
  String get detailsBackToHome => 'Bumalik sa Home';

  @override
  String get detailsMissing =>
      'Buksan ang pagbiling ito mula sa iyong kasaysayan.';

  @override
  String get storeUnknown => 'Walang impormasyon ng tindahan';

  @override
  String get receiptTitle => 'Digital na resibo';

  @override
  String get receiptNotOfficial => 'Hindi ito opisyal na resibo.';

  @override
  String get receiptDateTime => 'Petsa at oras';

  @override
  String get receiptItems => 'Mga binili';

  @override
  String get receiptNoItems => 'Walang naitalang uri ng binili';

  @override
  String get receiptCardType => 'Uri ng card';

  @override
  String get receiptReference => 'ALALAY reference';

  @override
  String get receiptMadeFrom =>
      'Ginawa ng ALALAY app mula sa naka-save na transaksiyon.';

  @override
  String get profilePersonalInfo => 'Aking Personal na Impormasyon';

  @override
  String get profileBeneficiaryId => 'Beneficiary ID';

  @override
  String get profileCardType => 'Uri ng card';

  @override
  String get profileBarangay => 'Barangay';

  @override
  String get profileCardStatus => 'Status ng card';

  @override
  String get profileValidUntil => 'May bisa hanggang';

  @override
  String get profileActivated => 'Na-activate ang account';

  @override
  String profileKeptBy(String office) {
    return 'Ang iyong mga detalye ay hawak ng $office. Para itama ang mga ito, makipag-ugnayan sa $office.';
  }

  @override
  String get profileSettings => 'Mga Setting';

  @override
  String get profileSettingsSubtitle =>
      'Wika, laki ng teksto, tulong at pag-log out';

  @override
  String get profilePrivacy => 'Abiso sa privacy';

  @override
  String get profilePrivacySubtitle =>
      'Ano ang itinatago ng ALALAY at sino ang nakakakita nito';

  @override
  String get profileDevSignInTitle => 'Pansamantalang pag-sign in';

  @override
  String get profileDevSignInBody =>
      'Gumagamit ang server ng pansamantalang login, kaya hindi nasuri ang iyong password.';

  @override
  String get profileLoading => 'Nilo-load ang iyong profile';

  @override
  String get settingsTitle => 'Mga Setting';

  @override
  String get settingsPersonalInfo => 'Aking Personal na Impormasyon';

  @override
  String get settingsPersonalInfoSubtitle => 'Tingnan ang iyong mga detalye';

  @override
  String get settingsMyCard => 'Aking Beneficiary Card';

  @override
  String get settingsMyCardSubtitle => 'Ipakita ang iyong card at QR code';

  @override
  String get settingsLanguage => 'Wika';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFilipino => 'Filipino';

  @override
  String get settingsTextSize => 'Laki ng teksto';

  @override
  String get textSizeStandard => 'Karaniwan';

  @override
  String get textSizeLarge => 'Malaki';

  @override
  String get textSizeLargest => 'Pinakamalaki';

  @override
  String get settingsTextSizePreview => 'Ganito kalaki ang teksto.';

  @override
  String get settingsHighContrast => 'Mataas na contrast';

  @override
  String get settingsHighContrastSubtitle =>
      'Mas maitim na teksto at mas makapal na border';

  @override
  String get settingsSavedOnPhone =>
      'Naka-save sa teleponong ito ang iyong mga pinili.';

  @override
  String get settingsHelp => 'Tulong at Suporta';

  @override
  String get settingsHelpSubtitle =>
      'Mga karaniwang tanong at kung saan hihingi ng tulong';

  @override
  String get settingsAbout => 'Tungkol sa ALALAY';

  @override
  String get settingsAboutSubtitle => 'Para saan ang app na ito';

  @override
  String get settingsLogout => 'Mag-log Out';

  @override
  String get logoutTitle => 'Mag-log out?';

  @override
  String get logoutBody =>
      'Buburahin sa teleponong ito ang iyong card, QR code at kasaysayan. Mag-log in muli para makita ang mga ito.';

  @override
  String get logoutConfirm => 'Mag-log Out';

  @override
  String get helpTitle => 'Tulong at Suporta';

  @override
  String get helpUseCardQ => 'Paano ko makukuha ang aking discount?';

  @override
  String get helpUseCardA =>
      'Sa isang kalahok na tindahan, ipakita sa cashier ang iyong card o ang QR code sa app na ito (Aking Card). Susuriin ng cashier ang iyong card at itatala ang discount.';

  @override
  String get helpMissingQ => 'Wala sa aking kasaysayan ang isang pagbili';

  @override
  String get helpMissingA =>
      'Ang mga discount lamang na naitala gamit ang ALALAY sa mga kalahok na tindahan ang lumalabas. Itago ang iyong resibo at makipag-ugnayan sa OSCA o PDAO.';

  @override
  String get helpExpiredQ => 'Expired na ang aking card';

  @override
  String get helpExpiredA =>
      'I-renew ang iyong card sa OSCA (para sa senior citizen) o sa PDAO (para sa taong may kapansanan). Habang hindi pa ito nare-renew, hindi maitatala ng mga tindahan ang iyong discount gamit ang ALALAY, pero makikita mo pa rin ang iyong kasaysayan.';

  @override
  String get helpPasswordQ => 'Nakalimutan ko ang aking password';

  @override
  String get helpPasswordA =>
      'Makipag-ugnayan sa OSCA o PDAO. Hindi pa maaaring i-reset ang password sa app.';

  @override
  String get helpDetailsQ => 'Mali ang aking mga detalye';

  @override
  String get helpDetailsA =>
      'Ang mga detalye ng iyong card ay galing sa registry ng ALALAY. Makipag-ugnayan sa OSCA o PDAO para itama ang mga ito.';

  @override
  String get helpWhoQ => 'Sino ang makatutulong sa akin?';

  @override
  String get helpWhoA =>
      'Senior citizen: ang Office of Senior Citizens Affairs (OSCA). Taong may kapansanan: ang Persons with Disability Affairs Office (PDAO).';

  @override
  String get helpTextQ => 'Masyadong maliit ang teksto';

  @override
  String get helpTextA =>
      'Pumunta sa Profile, pagkatapos sa Mga Setting, pagkatapos sa Laki ng teksto. Maaari mo ring i-on ang Mataas na contrast.';

  @override
  String get aboutTitle => 'Tungkol sa ALALAY';

  @override
  String get aboutWhat =>
      'Tinutulungan ng ALALAY ang mga senior citizen at taong may kapansanan na ipakita ang kanilang digital card sa cashier at makita ang mga discount na naitala sa mga kalahok na tindahan.';

  @override
  String get aboutWho =>
      'Ang ALALAY ay capstone project ng mga estudyante ng National University, Quezon City.';

  @override
  String get aboutPoc =>
      'Ang bersiyong ito ay proof of concept. Sample data lamang ang ginagamit nito.';

  @override
  String get aboutNoTracking =>
      'Walang advertising at walang tracking ang app.';

  @override
  String get aboutPrivacyButton => 'Basahin ang abiso sa privacy';

  @override
  String get announcementsTitle => 'Mga Anunsiyo';

  @override
  String get announcementsEmptyTitle => 'Walang anunsiyo';

  @override
  String get announcementsEmptyBody =>
      'Lalabas dito ang mga balita mula sa lungsod, OSCA at PDAO para sa iyong card at barangay.';

  @override
  String get announcementsLoading => 'Nilo-load ang mga anunsiyo';

  @override
  String get announcementTitle => 'Anunsiyo';

  @override
  String announcementForBarangay(String barangay) {
    return 'Para sa Barangay $barangay';
  }

  @override
  String get announcementMissing =>
      'Buksan ang anunsiyong ito mula sa listahan.';

  @override
  String get storesTitle => 'Mga kalahok na tindahan';

  @override
  String get storesIntro =>
      'Mga tindahan kung saan itinatala ng cashier ang discount gamit ang ALALAY. Ang mga aktibong tindahan lamang ang nakalista.';

  @override
  String get storesSearchLabel => 'Maghanap ayon sa pangalan ng tindahan';

  @override
  String get storesTypeLabel => 'Uri ng tindahan';

  @override
  String storesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tindahan',
      one: '$count tindahan',
      zero: 'Walang tindahan',
    );
    return '$_temp0';
  }

  @override
  String get storesEmptyTitle => 'Walang nakitang tindahan';

  @override
  String get storesEmptyBody => 'Subukan ang ibang pangalan o uri ng tindahan.';

  @override
  String get storesNoneYetBody =>
      'Wala pang kalahok na tindahan. Tingnan ulit mamaya.';

  @override
  String get storesLoading => 'Nilo-load ang mga tindahan';

  @override
  String get clearSearch => 'Burahin ang hinahanap';
}
