# Filipino text: review needed

Every Filipino message in `app_fil.arb` (326 messages) is a first draft. No fluent speaker has checked it yet. Until someone does, the file keeps this marker:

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

| English | Filipino used now | Note |
|---|---|---|
| discount | discount | Kept in English. Stores and receipts use it. |
| History (tab) | Kasaysayan | |
| Valid | May bisa | |
| Expired | Expired | Kept in English. Another option is "Lipas na". |
| Inactive | Hindi aktibo | |
| Person with Disability | Taong may Kapansanan | |
| Pharmacy | Botika | |
| Grocery | Grocery | Kept in English. |
| Restaurant | Restawran | |
| Other store | Ibang tindahan | |
| Log In | Mag-log In | |
| Activate your Account | I-activate ang iyong Account | |
| ID number | numero ng ID | |
| Digital receipt | Digital na resibo | |
| High contrast | Mataas na contrast | |
| Largest (text size) | Pinakamalaki | |

These stay in English on purpose:

- Home, Profile, Card and Account.
- Office names: OSCA, PDAO, Office of Senior Citizens Affairs, Persons with Disability Affairs Office.
- Law references: RA 9994, RA 7277, RA 10754, JAO 24-02.

## Check these first

The meaning of these must stay exact:

- **Privacy notice:** every `privacy...` message. `privacyWhoSeesBody` lists what a store sees when it checks a card, including the expiry date.
- **Consent at activation:** `claimConsentText`, `claimConsentRequired`, `claimReadNotice`.
- **Discount rules:** `rulesSpecialSc`, `rulesSpecialPwd`, `rulesBnpc`.
- **Not official:** `cardSampleNote` (the card is not a government ID) and `receiptNotOfficial` (the receipt is not an official receipt).
- **Password help:** `forgotPasswordBody`. The holder must contact OSCA or PDAO.
- **Plurals:** `homeFromPurchases`, `bnpcUsedIn`, `historyTotalCount`, `historyFiltersOn`, `historyShowing`, `storesCount`.
- **Errors:** every `error...` message.

## Review log

Not reviewed yet.
