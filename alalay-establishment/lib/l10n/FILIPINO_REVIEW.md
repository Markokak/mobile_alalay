# Filipino text: review needed

Every Filipino message in `app_fil.arb` (257 messages) is a first draft. No fluent speaker has checked it yet. Until someone does, the file keeps this marker:

```json
"@@x-review": "Every Filipino string here still needs a check by a fluent speaker. See FILIPINO_REVIEW.md."
```

## How to review

1. Open `app_en.arb` and `app_fil.arb` side by side. Each message has the same key in both files.
2. Leave the placeholders as they are: `{count}`, `{amount}`, `{date}`, `{name}`, `{reference}`, `{days}` and the rest. Do not translate them.
3. In plural messages, keep `{count}` in the `=1{...}` part too. The Filipino plural rule counts many numbers (2, 3, 5 and more) as "one", so `=1` is used for them as well.
4. After editing, run:

   ```bash
   flutter gen-l10n
   flutter test test/l10n_test.dart
   ```

   The test checks that both files have the same messages and the same placeholders.
5. When the whole file has been checked, delete the `@@x-review` line and note the date and the reviewer at the end of this page.

## Word choices to confirm

Mostly the same choices as the Beneficiary App. One known difference: this app writes -syon (transaksyon, koneksyon) and the Beneficiary App writes -siyon (transaksiyon, koneksiyon). Choose one spelling for both apps.

| English | Filipino used now | Note |
|---|---|---|
| discount | discount | Kept in English. Stores and receipts use it. |
| transaction | transaksyon | Spelled with -syon throughout (also koneksyon). |
| photo | larawan | |
| receipt | resibo | |
| Valid card | May bisang card | |
| Not valid | Walang bisa | The one screen for a card that is not registered, inactive, revoked or expired. |
| This card has expired | Expired na ang card na ito | "Expired" is kept in English. Another option is "Lipas na". |
| This card is inactive | Hindi aktibo ang card na ito | |
| This card was revoked | Binawi na ang card na ito | |
| Needs review | Kailangang suriin | Same meaning as the review status on the Web Portal. |
| For review (in place of an amount) | Susuriin pa | |
| Not read (in place of an amount) | Hindi nabasa | |
| review team | review team | Kept in English. The staff who check receipts on the Web Portal. |
| Recorded | Naitala | |
| Person with Disability | Taong may Kapansanan | |
| Basic necessities (BNPC) | Pangunahing bilihin (BNPC) | |
| Pharmacy | Botika | |
| Grocery | Grocery | Kept in English. |
| Restaurant | Restawran | |
| Other store | Ibang tindahan | |
| Who is on duty? | Sino ang naka-duty? | |
| Enter your full name | Ilagay ang iyong buong pangalan | |
| Rescan receipt | I-scan muli ang resibo | |
| Still wrong? Save for review | Mali pa rin? I-save para suriin | |
| Display language | Wika ng app | |
| A save was not confirmed | May save na hindi nakumpirma | "Save" is kept in English, as in "I-save". |

These stay in English on purpose:

- Home, Settings, Cashier, QR code, OR number and Senior Citizen.
- The words on the receipt itself (SUBTOTAL, TOTAL, LESS SC DISC): the app reads them, it does not show them.

## Check these first

The meaning of these must stay exact:

- **Card results:** every `result...` and `reason...` message. A cashier refuses a discount because of them.
- **Checking and saving:** every `check...` and `save...` message, above all `checkBody` (compare with the paper receipt, rescan when a value is wrong) and `saveOfflineBody` (saving again does not save the receipt twice).
- **Unclear photo:** every `unclear...` message.
- **Needs review:** every `review...` message, `checkUnclearBody` and `checkWrongBody` (until the review the amounts are not shown or counted).
- **Unconfirmed save:** every `unconfirmed...` message.
- **Privacy:** every `settingsPrivacy...` message.
- **Plurals:** `transactionCount`, `receiptCount`, `totalLeftOut`.
- **Errors:** every `error...` message.

## New text for the paper v7.2

These 34 messages are new or changed (23 December 2026). This list is only for reading: to correct a text, change it in `app_fil.arb`. Words in braces, such as `{count}`, are filled in by the app.

### Cashier on duty

| Message | English | Filipino |
|---|---|---|
| `dutyIntro` | Type your full name. It is saved with every discount you record. | I-type ang iyong buong pangalan. Ise-save ito kasama ng bawat discount na itatala mo. |
| `dutyNow` | On duty now: {name} | Naka-duty ngayon: {name} |
| `cashierNameLabel` | Enter your full name | Ilagay ang iyong buong pangalan |
| `cashierNameRequired` | Enter your full name. | Ilagay ang iyong buong pangalan. |
| `settingsChangeCashierBody` | Type the name of the cashier now on duty. | I-type ang pangalan ng cashier na naka-duty ngayon. |

### Card check

| Message | English | Filipino |
|---|---|---|
| `scanStep1` | Ask for the Senior Citizen or PWD card. | Hingin ang Senior Citizen o PWD card. |
| `resultNotValidTitle` | Not valid | Walang bisa |
| `reasonNotRegistered` | This ID number is not registered in ALALAY. | Hindi nakarehistro sa ALALAY ang numerong ito. |
| `reasonInactive` | This card is inactive. | Hindi aktibo ang card na ito. |
| `reasonRevoked` | This card was revoked. | Binawi na ang card na ito. |
| `reasonExpired` | This card has expired. | Expired na ang card na ito. |
| `reasonExpiredOn` | This card expired on {date}. | Nag-expire ang card na ito noong {date}. |

### Receipts for review

| Message | English | Filipino |
|---|---|---|
| `valueForReview` | For review | Susuriin pa |
| `checkUnclearBody` | The photo is still not clear. The review team will read the values from the photo. Until then they are not shown or counted. | Hindi pa rin malinaw ang larawan. Babasahin ng review team ang mga halaga mula sa larawan. Hanggang doon, hindi muna ipapakita o bibilangin ang mga ito. |
| `checkSaveForReview` | Save for review | I-save para suriin |
| `checkStillWrong` | Still wrong? Save for review | Mali pa rin? I-save para suriin |
| `checkWrongTitle` | Save for review? | I-save para suriin? |
| `checkWrongBody` | Do this only if the values are still wrong after rescanning. The review team will read the amounts from the photo. Until then they are not shown or counted. | Gawin lang ito kung mali pa rin ang mga halaga pagkatapos i-scan muli. Babasahin ng review team ang mga halaga mula sa larawan. Hanggang doon, hindi muna ipapakita o bibilangin ang mga ito. |
| `reviewMixed` | This receipt has both 5% and 20% discounts. | May 5% at 20% discount ang resibong ito. |
| `reviewUnclear` | The photo is not clear. | Hindi malinaw ang larawan. |
| `reviewWrongValues` | The cashier reported that the values were read wrong. | Iniulat ng cashier na mali ang nabasang mga halaga. |
| `reviewNext` | The review team will check this record against the photo. | Susuriin ng review team ang record na ito gamit ang larawan. |
| `totalLeftOut` | {count} receipt for review is not in this total.<br>{count} receipts for review are not in this total. | Wala pa sa kabuuang ito ang {count} resibong susuriin. |

### Checking the receipt

| Message | English | Filipino |
|---|---|---|
| `valueNotRead` | Not read | Hindi nabasa |
| `rescanReceipt` | Rescan receipt | I-scan muli ang resibo |
| `unclearAgainBody` | Rescan the receipt, or continue with this photo and save it for review. | I-scan muli ang resibo, o magpatuloy gamit ang larawang ito at i-save para suriin. |
| `unclearContinue` | Continue with this photo | Ituloy gamit ang larawang ito |
| `unclearValuesMissing` | The total, the discount or its rate (5% or 20%) could not be found. Make sure these lines are in the photo. | Hindi makita ang total, ang discount o kung ito ay 5% o 20%. Siguraduhing kasama sa larawan ang mga linyang ito. |
| `checkBody` | Compare these values with the paper receipt. If one is wrong, rescan the receipt. | Ihambing ang mga halagang ito sa papel na resibo. Kung may mali, i-scan muli ang resibo. |
| `checkPurchaseHelper` | The purchase amount is the total before the discount. | Ang halaga ng binili ay ang total bago ibawas ang discount. |
| `checkCategoriesSuggested` | No item name was recognized, so the category is based on the store type. | Walang nakilalang pangalan ng item, kaya batay ang kategorya sa uri ng tindahan. |

### Saving

| Message | English | Filipino |
|---|---|---|
| `saveOfflineBody` | The connection was lost. Save again when it is back. The receipt will not be saved twice. | Naputol ang koneksyon. I-save muli kapag may koneksyon na. Hindi mase-save nang dalawang beses ang resibo. |
| `savePhotoProblem` | The receipt photo could not be sent. Rescan the receipt, then save again. | Hindi maipadala ang larawan ng resibo. I-scan muli ang resibo, saka i-save. |
| `unconfirmedPhotoGone` | That save did not reach ALALAY, and its photo is no longer on this phone. Continue to transaction to record the receipt again. | Hindi nakarating sa ALALAY ang save na iyon, at wala na sa teleponong ito ang larawan nito. Ituloy ang transaksyon para itala muli ang resibo. |

## Review log

Not reviewed yet.
