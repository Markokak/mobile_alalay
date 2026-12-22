# Filipino text: review needed

Every Filipino message in `app_fil.arb` (317 messages) is a first draft. No fluent speaker has checked it yet. Until someone does, the file keeps this marker:

```json
"@@x-review": "Every Filipino string here still needs a check by a fluent speaker. See FILIPINO_REVIEW.md."
```

## How to review

1. Open `app_en.arb` and `app_fil.arb` side by side. Each message has the same key in both files.
2. Leave the placeholders as they are: `{count}`, `{amount}`, `{date}`, `{name}`, `{reference}`, `{cap}`, `{used}`, `{days}` and the rest. Do not translate them.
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
| transaction | transaksyon | Spelled with -syon throughout (also koneksyon, limitasyon). |
| photo | larawan | |
| receipt | resibo | |
| Valid card | May bisang card | |
| Expired card | Expired na card | Kept in English. Another option is "Lipas na". |
| Inactive card | Hindi aktibong card | |
| Needs review | Kailangang suriin | Same meaning as the review status on the Web Portal. |
| Recorded | Naitala | |
| Person with Disability | Taong may Kapansanan | |
| Basic necessities (BNPC) | Pangunahing bilihin (BNPC) | |
| Pharmacy | Botika | |
| Grocery | Grocery | Kept in English. |
| Restaurant | Restawran | |
| Other store | Ibang tindahan | |
| Who is on duty? | Sino ang naka-duty? | |
| Type the values | I-type ang mga halaga | |
| Display language | Wika ng app | |
| A save was not confirmed | May save na hindi nakumpirma | "Save" is kept in English, as in "I-save". |

These stay in English on purpose:

- Home, Settings, Cashier, PIN, QR code, OR number and Senior Citizen.
- Office names: OSCA and PDAO.
- The words on the receipt itself (SUBTOTAL, TOTAL, LESS SC DISC): the app reads them, it does not show them.

## Check these first

The meaning of these must stay exact:

- **Card results:** every `result...` message. A cashier refuses a discount because of them.
- **Saving rules:** every `rule...`, `check...` and `save...` message, above all `saveOfflineBody` (tapping Save again does not save the receipt twice) and `checkBnpcBody` (the weekly BNPC limit never blocks saving).
- **Unclear photo:** every `unclear...` message, and `checkTypedBody` (typed values are saved for review).
- **Flags:** every `flag...` message. They inform; they never block.
- **Privacy:** every `settingsPrivacy...` message.
- **PIN:** every `pin...` message, including the tries left and the lockout.
- **Plurals:** `transactionCount`, `receiptCount`, `pinWrongTriesLeft`.
- **Errors:** every `error...` message.

## Review log

Not reviewed yet.
