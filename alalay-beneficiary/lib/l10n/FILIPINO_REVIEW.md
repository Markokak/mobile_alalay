# Filipino text: review needed

Every Filipino message in `app_fil.arb` (319 messages) is a first draft. No fluent speaker has checked it yet. Until someone does, the file keeps this marker:

```json
"@@x-review": "Every Filipino string here still needs a check by a fluent speaker. See FILIPINO_REVIEW.md."
```

## How to review

1. Open `app_en.arb` and `app_fil.arb` side by side. Each message has the same key in both files.
2. Leave the placeholders as they are: `{count}`, `{office}`, `{date}`, `{amount}`, `{store}` and the rest. Do not translate them.
3. In plural messages, keep `{count}` in the `=1{...}` part too. The Filipino plural rule counts many numbers (2, 3, 5 and more) as "one", so `=1` is used for them as well.
4. After editing, run:

   ```bash
   flutter gen-l10n
   flutter test test/l10n_test.dart
   ```

   The test checks that both files have the same messages and the same placeholders.
5. When the whole file has been checked, delete the `@@x-review` line and note the date and the reviewer at the end of this page.

## Word choices to confirm

Mostly the same choices as the Establishment App. One known difference: this app writes -siyon (transaksiyon, koneksiyon) and the Establishment App writes -syon (transaksyon, koneksyon). Choose one spelling for both apps.

| English | Filipino used now | Note |
|---|---|---|
| discount | discount | Kept in English. Stores and receipts use it. |
| History (tab) | Kasaysayan | |
| Valid | May bisa | |
| Expired | Expired | Kept in English. Another option is "Lipas na". |
| Inactive | Hindi aktibo | |
| Revoked | Binawi na | The office took the card back. The Establishment App uses the same word. |
| Not yet confirmed (in place of an amount) | Hindi pa kumpirmado | |
| Under review | Sinusuri | The Establishment App says "Kailangang suriin" and "Susuriin pa" for the same receipts. |
| Person with Disability | Taong may Kapansanan | |
| Pharmacy | Botika | |
| Grocery | Grocery | Kept in English. |
| Restaurant | Restawran | |
| Other store | Ibang tindahan | |
| Scan my card | I-scan ang aking card | |
| Activate my account | I-activate ang aking account | |
| PIN | PIN | Kept in English. |
| I forgot my PIN | Nakalimutan ko ang aking PIN | `helpPinA` repeats these words in quotation marks. Change both together. |
| try (1 try left) | subok | |
| log out | mag-log out, na-log out | Kept in English with Filipino prefixes. |
| Deactivated (account) | Naka-deactivate | Another option is "Isinara ng opisina". |
| ID number | numero ng ID | |
| Digital receipt | Digital na resibo | |
| High contrast | Mataas na contrast | |
| Largest (text size) | Pinakamalaki | |

These stay in English on purpose:

- Home, Profile, Card and Account.
- Office names: OSCA, PDAO, Office of Senior Citizens Affairs, Persons with Disability Affairs Office.

## Check these first

The meaning of these must stay exact:

- **Privacy notice:** every `privacy...` message. `privacyWhoSeesBody` lists what the store's app receives when it checks a card, and what it shows.
- **Consent at activation:** every `consent...` message, above all `consentAccept`.
- **Refused cards:** `activateNotRegisteredBody`, `activateCardBody`, `accountDeactivatedBody`, `cardRevokedBody`. They tell the cardholder which office to contact.
- **PIN:** every `pin...` and `unlock...` message, above all `unlockLocked` (how long to wait) and `unlockForgotBody` (the phone is logged out; the printed card is needed).
- **Signed out:** `signedOutOtherPhoneBody` and `logoutBody`.
- **Receipts under review:** `totalLeftOut` and `detailsUnderReviewNoAmount` (the amounts are not in the totals until staff have read them).
- **Not official:** `receiptNotOfficial` (the receipt is not an official receipt).
- **Plurals:** `homeFromPurchases`, `bnpcUsedIn`, `historyTotalCount`, `historyFiltersOn`, `historyShowing`, `storesCount`, `totalLeftOut`, `unlockWrong`, `unlockLocked`.
- **Errors:** every `error...` message.

## New text for the paper v7.2

These 79 messages are new or changed (23 December 2026). This list is only for reading: to correct a text, change it in `app_fil.arb`. Words in braces, such as `{count}`, are filled in by the app.

### Start page

| Message | English | Filipino |
|---|---|---|
| `errorSessionEnded` | You were logged out. Scan your printed card to use the app again. | Na-log out ka. I-scan ang iyong nakalimbag na card para magamit muli ang app. |
| `startTitle` | Welcome to ALALAY | Maligayang pagdating sa ALALAY |
| `startBody` | See the status of your card, your discounts and announcements. To start, scan the QR code on your printed senior citizen or PWD card. | Makikita mo rito ang status ng iyong card, ang iyong mga discount at ang mga anunsiyo. Para magsimula, i-scan ang QR code sa iyong nakalimbag na senior citizen o PWD card. |
| `startScanButton` | Scan my card | I-scan ang aking card |
| `startNoCard` | No card, or lost your card? Contact OSCA if you are a senior citizen, or PDAO if you are a person with disability. | Walang card, o nawala ang iyong card? Makipag-ugnayan sa OSCA kung ikaw ay senior citizen, o sa PDAO kung ikaw ay taong may kapansanan. |
| `signedOutOtherPhoneTitle` | This phone was logged out | Na-log out ang teleponong ito |
| `signedOutOtherPhoneBody` | Your account was activated on another phone. It works on one phone at a time. If you did not do this, contact OSCA if you are a senior citizen, or PDAO if you are a person with disability. | Na-activate ang iyong account sa ibang telepono. Sa isang telepono lang ito gumagana. Kung hindi ikaw ang gumawa nito, makipag-ugnayan sa OSCA kung ikaw ay senior citizen, o sa PDAO kung ikaw ay taong may kapansanan. |
| `accountDeactivatedTitle` | Your account is deactivated | Naka-deactivate ang iyong account |
| `accountDeactivatedBody` | The office turned off your account, so you cannot use this app. Contact OSCA if you are a senior citizen, or PDAO if you are a person with disability. | In-off ng opisina ang iyong account kaya hindi mo magagamit ang app na ito. Makipag-ugnayan sa OSCA kung ikaw ay senior citizen, o sa PDAO kung ikaw ay taong may kapansanan. |
| `signedOutEndedTitle` | You were logged out | Na-log out ka |
| `signedOutEndedBody` | Scan your printed card to use the app again. | I-scan ang iyong nakalimbag na card para magamit muli ang app. |

### Scanning the card

| Message | English | Filipino |
|---|---|---|
| `activateStep` | Step {step} of {total} | Hakbang {step} sa {total} |
| `scanTitle` | Scan your card | I-scan ang iyong card |
| `scanCameraSemantics` | Camera for scanning the QR code on your card | Camera para i-scan ang QR code sa iyong card |
| `scanChecking` | Checking the card… | Sinusuri ang card… |
| `scanTorch` | Flashlight | Flashlight |
| `scanStep1` | Get your printed senior citizen or PWD card. | Kunin ang iyong nakalimbag na senior citizen o PWD card. |
| `scanStep2` | Point the camera at the QR code. | Itapat ang camera sa QR code. |
| `scanStep3` | Hold still until the next page opens. | Huwag gumalaw hanggang bumukas ang susunod na pahina. |
| `scanAgain` | Scan again | I-scan muli |
| `scanPermissionTitle` | The camera is not allowed | Hindi pinapayagan ang camera |
| `scanPermissionBody` | ALALAY needs the camera to scan your card. Tap Try again and allow it. If nothing happens, open the phone settings, find ALALAY Card and allow the camera. | Kailangan ng ALALAY ang camera para ma-scan ang iyong card. Pindutin ang Subukang muli at payagan ito. Kung walang mangyari, buksan ang settings ng telepono, hanapin ang ALALAY Card at payagan ang camera. |
| `scanCameraTitle` | The camera could not start | Hindi mabuksan ang camera |
| `scanCameraBody` | Close other apps that use the camera, then try again. | Isara ang ibang app na gumagamit ng camera, saka subukang muli. |
| `scanWrongCodeTitle` | This is not the QR code of a card | Hindi ito QR code ng isang card |
| `scanWrongCodeBody` | Scan the QR code on your printed senior citizen or PWD card. | I-scan ang QR code sa iyong nakalimbag na senior citizen o PWD card. |
| `activateNotRegisteredTitle` | This card is not registered | Hindi nakarehistro ang card na ito |
| `activateNotRegisteredBody` | Check that you scanned your own card. If you did, contact {office}. | Tiyaking ang sarili mong card ang na-scan mo. Kung oo, makipag-ugnayan sa {office}. |
| `activateCardBody` | You can start using this app only with an active card. Contact {office}. | Aktibong card lang ang magagamit para makapagsimula sa app na ito. Makipag-ugnayan sa {office}. |

### Privacy and consent

| Message | English | Filipino |
|---|---|---|
| `consentTitle` | Your privacy | Ang iyong privacy |
| `consentKeeps` | ALALAY keeps your card details, your barangay and the discounts recorded when you use your card. | Itinatago ng ALALAY ang mga detalye ng iyong card, ang iyong barangay at ang mga discount na naitatala kapag ginagamit mo ang iyong card. |
| `consentWhoSees` | You and authorized OSCA and PDAO staff can see them. A store sees only what it needs to check your card. | Ikaw at ang mga awtorisadong kawani ng OSCA at PDAO ang nakakakita ng mga ito. Ang nakikita lang ng tindahan ay ang kailangan nito para masuri ang iyong card. |
| `consentOnePhone` | Your account works on one phone at a time. If you already use it on another phone, that phone will be logged out. | Sa isang telepono lang gumagana ang iyong account. Kung ginagamit mo na ito sa ibang telepono, malo-log out ang teleponong iyon. |
| `consentAccept` | I have read and I accept the ALALAY privacy notice. | Nabasa ko at tinatanggap ko ang abiso sa privacy ng ALALAY. |
| `consentRequired` | Read and accept the privacy notice to continue. | Basahin at tanggapin ang abiso sa privacy para makapagpatuloy. |
| `continueButton` | Continue | Magpatuloy |
| `privacyKeepsBody` | • Your card ID number, your name as printed on the card, your card type, the status of the card, and its expiry date if it has one.<br>• Your barangay. ALALAY never keeps your full address.<br>• Your birthdate, if the office recorded it. The apps do not use it or show it.<br>• Your PIN, kept only in a form that cannot be read back, and the date you accepted this notice.<br>• The discounts recorded when you show your card at a participating store: store, branch, date, amounts, discount type, reference number and a photo of the receipt. | • Ang numero ng ID ng iyong card, ang iyong pangalan gaya ng nakalimbag sa card, ang uri ng card, ang status ng card, at ang petsa ng pag-expire nito kung mayroon.<br>• Ang iyong barangay. Hindi kailanman itinatago ng ALALAY ang buo mong address.<br>• Ang iyong petsa ng kapanganakan, kung itinala ito ng opisina. Hindi ito ginagamit o ipinapakita ng mga app.<br>• Ang iyong PIN, na itinatago lamang sa anyong hindi na mababasa pabalik, at ang petsa kung kailan mo tinanggap ang abisong ito.<br>• Ang mga discount na naitala kapag ipinakita mo ang iyong card sa isang kalahok na tindahan: tindahan, branch, petsa, mga halaga, uri ng discount, reference number at litrato ng resibo. |
| `privacyNotCollectBody` | Your location, contacts or files. This app uses the camera only to scan the QR code on your card and keeps no picture of it. There is no advertising or analytics tracking in this app. Card checks that fail are not recorded. | Ang iyong lokasyon, contacts o file. Ginagamit lang ng app na ito ang camera para i-scan ang QR code sa iyong card at hindi ito nagtatago ng litrato nito. Walang advertising o analytics tracking sa app na ito. Hindi itinatala ang mga pagsusuri ng card na hindi pumasa. |
| `privacyWhyBody` | To show the status of your card, your weekly BNPC discount balance, your savings and your discount history, and to show announcements from the city, OSCA and PDAO for your card type and barangay. | Para ipakita ang status ng iyong card, ang natitira sa iyong lingguhang BNPC discount, ang iyong natipid at ang kasaysayan ng iyong mga discount, at para ipakita ang mga anunsiyo mula sa lungsod, OSCA at PDAO para sa uri ng iyong card at sa iyong barangay. |
| `privacyWhoSeesBody` | You. When a cashier at a participating store checks your card, the store's app receives your ID number, name, card type, card status and expiry date. It shows only the last 3 digits of the ID number. A store also sees the discounts that it recorded for you. Authorized OSCA and PDAO staff can review records through the ALALAY web portal. | Ikaw. Kapag sinuri ng cashier sa isang kalahok na tindahan ang iyong card, matatanggap ng app ng tindahan ang iyong numero ng ID, pangalan, uri ng card, status ng card at petsa ng pag-expire. Ang huling 3 digit lang ng numero ng ID ang ipinapakita nito. Nakikita rin ng tindahan ang mga discount na itinala nito para sa iyo. Maaaring suriin ng awtorisadong kawani ng OSCA at PDAO ang mga record sa ALALAY web portal. |
| `privacyPhoneBody` | This phone stays logged in, and the login is kept in the phone's secure storage. Your PIN is never kept on the phone. A copy of your card details (with the ID number hidden) and your recent history is kept so you can see them offline. Logging out removes all of it except your settings (language, text size and contrast). | Mananatiling naka-log in ang teleponong ito, at ang login ay itinatago sa secure storage ng telepono. Hindi kailanman itinatago sa telepono ang iyong PIN. May kopya ng mga detalye ng iyong card (nakatago ang numero ng ID) at ng iyong mga huling transaksiyon para makita mo ang mga ito kahit walang internet. Kapag nag-log out ka, buburahin ang lahat ng ito maliban sa iyong mga setting (wika, laki ng teksto at contrast). |
| `readPrivacyNotice` | Read the privacy notice | Basahin ang abiso sa privacy |

### PIN

| Message | English | Filipino |
|---|---|---|
| `pinCreateTitle` | Make your PIN | Gumawa ng PIN |
| `pinCreateBody` | Choose {length} numbers that only you know. The app asks for this PIN once every {days} days. | Pumili ng {length} numero na ikaw lang ang nakaaalam. Hihingin ng app ang PIN na ito minsan tuwing {days} araw. |
| `pinNewLabel` | New PIN | Bagong PIN |
| `pinAgainLabel` | Type the PIN again | I-type muli ang PIN |
| `pinLengthError` | Type all {length} numbers of the PIN. | I-type ang lahat ng {length} numero ng PIN. |
| `pinMismatch` | The two PINs are not the same. | Hindi magkapareho ang dalawang PIN. |
| `pinShow` | Show the PIN | Ipakita ang PIN |
| `pinHide` | Hide the PIN | Itago ang PIN |
| `activateButton` | Activate my account | I-activate ang aking account |
| `unlockTitle` | Enter your PIN | Ilagay ang iyong PIN |
| `unlockBody` | The app asks for your PIN once every {days} days. | Hinihingi ng app ang iyong PIN minsan tuwing {days} araw. |
| `unlockPinLabel` | PIN | PIN |
| `unlockButton` | Open ALALAY | Buksan ang ALALAY |
| `unlockWrong` | Wrong PIN. You have 1 try left.<br>Wrong PIN. You have {count} tries left. | Mali ang PIN. {count} subok na lang ang natitira. |
| `unlockLocked` | Too many wrong tries. Try again in 1 minute.<br>Too many wrong tries. Try again in {minutes} minutes. | Masyadong maraming maling subok. Subukang muli pagkalipas ng {minutes} minuto. |
| `unlockForgot` | I forgot my PIN | Nakalimutan ko ang aking PIN |
| `unlockForgotTitle` | Forgot your PIN? | Nakalimutan ang iyong PIN? |
| `unlockForgotBody` | This phone will be logged out. Then scan your printed card again and make a new PIN. Have your card ready. | Malo-log out ang teleponong ito. Pagkatapos, i-scan muli ang iyong nakalimbag na card at gumawa ng bagong PIN. Ihanda ang iyong card. |

### My Card

| Message | English | Filipino |
|---|---|---|
| `cardRevokedTitle` | Your card was revoked | Binawi na ang iyong card |
| `cardRevokedBody` | Stores can no longer give your discount with this card. Contact {office}. | Hindi na maibibigay ng mga tindahan ang iyong discount gamit ang card na ito. Makipag-ugnayan sa {office}. |
| `cardNumberLabel` | ID number | Numero ng ID |
| `cardNumberSemantics` | ends in {digits}, the rest is hidden | nagtatapos sa {digits}, nakatago ang iba |
| `cardExpiryLabel` | Expiry date | Petsa ng pag-expire |
| `cardStatusLabel` | Card status | Status ng card |
| `statusRevoked` | Revoked | Binawi na |
| `settingsMyCardSubtitle` | See its status and expiry | Tingnan ang status at petsa ng pag-expire |

### Receipts under review

| Message | English | Filipino |
|---|---|---|
| `homeDiscountNotConfirmed` | Discount not yet confirmed | Hindi pa kumpirmado ang discount |
| `notConfirmed` | Not yet confirmed | Hindi pa kumpirmado |
| `totalLeftOut` | {count} purchase under review is not in this total.<br>{count} purchases under review are not in this total. | Hindi pa kasama sa kabuuang ito ang {count} pagbiling sinusuri. |
| `historyTotalNoteAll` | The filters do not change this total. | Hindi nababago ng mga filter ang kabuuang ito. |
| `detailsUnderReviewNoAmount` | OSCA or PDAO staff will read the amounts from the photo of the receipt. Until then they are not in your totals. | Babasahin ng kawani ng OSCA o PDAO ang mga halaga mula sa larawan ng resibo. Hanggang doon, hindi muna kasama ang mga ito sa iyong kabuuan. |

### Help, About and logging out

| Message | English | Filipino |
|---|---|---|
| `logoutBody` | Your card details and history will be removed from this phone. To use the app again, scan your printed card and make a new PIN. | Buburahin sa teleponong ito ang mga detalye ng iyong card at ang iyong kasaysayan. Para magamit muli ang app, i-scan ang iyong nakalimbag na card at gumawa ng bagong PIN. |
| `helpUseCardA` | At a participating store, show the cashier your printed card. The cashier scans it and records your discount. This app is not a card and cannot be scanned. | Sa isang kalahok na tindahan, ipakita sa cashier ang iyong nakalimbag na card. Ang cashier ang mag-i-scan nito at magtatala ng iyong discount. Hindi card ang app na ito at hindi ito maaaring i-scan. |
| `helpPinA` | When the app asks for your PIN, tap "I forgot my PIN". Then scan your printed card and make a new PIN. | Kapag hiningi ng app ang iyong PIN, pindutin ang "Nakalimutan ko ang aking PIN". Pagkatapos, i-scan ang iyong nakalimbag na card at gumawa ng bagong PIN. |
| `helpNewPhoneQ` | I have a new phone | May bago akong telepono |
| `helpNewPhoneA` | Install ALALAY on the new phone and scan your printed card. The old phone will be logged out. | I-install ang ALALAY sa bagong telepono at i-scan ang iyong nakalimbag na card. Malo-log out ang lumang telepono. |
| `aboutWhat` | ALALAY helps senior citizens and persons with disability check the status of their card and see the discounts recorded at participating stores. | Tinutulungan ng ALALAY ang mga senior citizen at taong may kapansanan na tingnan ang status ng kanilang card at ang mga discount na naitala sa mga kalahok na tindahan. |

## Review log

Not reviewed yet.
