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

## Review log

Not reviewed yet.
