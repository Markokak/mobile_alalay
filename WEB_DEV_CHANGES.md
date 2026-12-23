# Changes for the Web Portal (paper v7.2)

For the web developer. Written on 23 December 2026.

The backend and the two mobile apps now follow the paper v7.2. The Web Portal uses the same database, so some of these changes affect it too. This page lists every database and API change compared with the branch `new-ui`.

- **Nothing in the database was renamed or deleted.** Fields that are no longer used are still there.
- **No old data needs to be converted.**
- **Nothing is live yet.** The work is on the branch `align-v7.2`. It was tested only with a local test database.

The full, current description of every field is in [`alalay-backend/DATABASE_SCHEMA.md`](alalay-backend/DATABASE_SCHEMA.md). If your copy of the project is older than `new-ui`, read that file first.

---

## 1. What the Web Portal needs to do

| # | To do | Why |
|---|---|---|
| 1 | Add **Revoked** as a third card status (`active`, `inactive`, `revoked`). | The apps show a different message for each. |
| 2 | Expect **empty amounts** (`null`) in transactions. Show a word such as "Not read", never ₱0.00. | A receipt that could not be read is saved without amounts. |
| 3 | Leave **unchecked receipts out of totals and charts** (section 2). | Their amounts can be missing or wrong. |
| 4 | Let staff **correct and confirm** a receipt that needs review (section 3). | The amounts appear in the apps only after that. |
| 5 | Count the **weekly 5% total** the same way as the API (section 4). | Otherwise the portal and the apps show different numbers. |
| 6 | **Stop using flags** (`overBnpcWeeklyCap`, `unusualFrequency`) for new work. | The backend does not set them anymore. |
| 7 | Create a store **without a PIN and without a cashier list**. | The cashier app has neither. The cashier types his or her name. |
| 8 | Let the office **deactivate** a cardholder's account and turn it on again (section 5). | The app then signs out and says why. |
| 9 | Print cards with a QR code that **contains the ID number**. | The cardholder activates the app by scanning the printed card. Stores scan the same code. |

---

## 2. Empty amounts

`totalCentavos`, `discountCentavos` and `discountType` can now be `null`. This happens only when `receiptStatus` is `needsReview`. An amount that could not be read is never saved as 0.

**Watch out in JavaScript:** `null / 100` is `0`, so a page can show ₱0.00 by mistake. Check for `null` first:

```js
const peso = (centavos) =>
  centavos === null || centavos === undefined ? 'Not read' : `₱${(centavos / 100).toFixed(2)}`;
```

There is a new field, `reviewReasons`, that says why staff must check the receipt. A receipt can have more than one reason.

| Reason | What it means | The amounts in the database |
|---|---|---|
| `mixed` | The receipt has both a 5% and a 20% discount. | Read from the photo. You can show and add them. |
| `unclear` | The photo was still not clear after a second try. | Only what could be read. The rest is `null`. |
| `wrongValues` | The cashier said that an amount, the discount type or a category was still wrong after a second try. | Read from the photo, but **at least one value is wrong**. |

Until staff have checked them, `unclear` and `wrongValues` receipts are not added up anywhere. Use the same rule for totals and charts:

```js
// Discounts that can be added up
const countable = {
  discountCentavos: { $type: 'number' },
  $nor: [{ receiptStatus: 'needsReview', reviewReasons: { $in: ['unclear', 'wrongValues'] } }],
};

db.transactions.aggregate([
  { $match: countable },
  { $group: { _id: '$discountType', discountCentavos: { $sum: '$discountCentavos' }, count: { $sum: 1 } } },
]);
```

Older transactions can be `needsReview` without a reason. Their amounts can be shown and added as before.

---

## 3. Checking a receipt that needs review

1. Open the photo. It is in the GridFS bucket `receiptImages`, and its `filename` is the transaction's `reference`. Every new transaction has one.
2. Correct the values, or fill in the empty ones.
3. Save everything in **one update**:

```js
db.transactions.updateOne(
  { _id: transactionId },
  { $set: {
      totalCentavos: 47000,          // ₱470.00
      discountCentavos: 8393,        // ₱83.93
      discountType: 'twenty',        // 'twenty', 'five' or 'mixed'
      itemCategories: ['medicine'],
      receiptStatus: 'ok',
      reviewedBy: adminId,
      reviewedAt: new Date(),
      reviewNotes: 'Read from the photo.',
      updatedAt: new Date(),
  } },
);
```

The apps show the amounts right after this. Leave `reviewReasons` as they are, so everyone can see why the receipt was checked.

**If even staff cannot read the photo:** set only `reviewedBy`, `reviewedAt` and `reviewNotes`, and leave `receiptStatus: 'needsReview'`. Do not write 0 or a guess.

---

## 4. Weekly 5% (BNPC) total

The limit (₱125.00 a week) and the week (Monday to Sunday, Manila time) did not change. What counts did:

- Only receipts with `discountType: 'five'` **and** `receiptStatus: 'ok'` count.
- A 5% receipt that needs review starts to count after staff have confirmed it, in the week when it was bought.
- `mixed` receipts do not count, also after a review, because their 5% part is not saved separately.
- Going over the limit does not stop the sale, and it no longer sets a flag. To find weeks over the limit, compare the total with 12,500 centavos.

The query is in [`DATABASE_SCHEMA.md`, section 4](alalay-backend/DATABASE_SCHEMA.md#4-weekly-bnpc-cap-aggregation).

---

## 5. Cardholder accounts

Cardholders no longer use a birthdate and a password. They scan the printed card, accept the privacy notice and make a 6-digit PIN. They stay signed in on one phone.

| The office wants to | What to change |
|---|---|
| Stop one account from using the app | `users.status: 'disabled'`. The phone is signed out on its next request, and the card cannot be activated again. |
| Turn it on again | `users.status: 'active'`. The cardholder scans the card and makes a new PIN. |
| Take back a card | `cardholders.status: 'revoked'`. Stores refuse the card. The cardholder can still open the app and see "Your card was revoked". |
| Help with a lost phone, a new phone or a forgotten PIN | Nothing. The cardholder scans the card again. The old phone is signed out. |

A `users` document exists only after the first activation. To block a card that was never activated, change the card's status.

Never write `pinHash`, `sessionId` or `clientRequestId`. They belong to the apps.

---

## 6. All database changes

| Collection | Field | Change |
|---|---|---|
| `cardholders` | `status` | New value: `revoked`. |
| | `birthdate` | Not required anymore. The API and the apps do not use it. |
| | `qrPayload` | The API does not read it anymore. You can keep it for your own use. |
| | `userId`, `claimedAt` | Same meaning: the account, and when it was activated for the first time. |
| `users` | `pinHash`, `pinVerifiedAt`, `failedPinAttempts`, `pinLockedUntil` | **New.** The cardholder's PIN (hashed), when it was last entered, and the lock after 5 wrong tries. |
| | `sessionId` | **New.** The one phone that is signed in. |
| | `consentAt`, `lastLoginAt` | Set again at every activation. |
| | `fcmTokens` | Emptied at every activation. Push notifications are not built yet. |
| | `passwordHash` | Not required anymore, and not used. |
| | `status` | `disabled` now also signs out a phone that is already signed in. |
| `establishments` | `pinHash`, `failedPinAttempts`, `pinLockedUntil` | Not used anymore. `pinHash` is not required. |
| `cashiers` | the whole collection | Not used anymore. Old documents stay. |
| `transactions` | `totalCentavos`, `discountCentavos` | Can be `null` while the receipt needs review. The smallest amount is now 1 centavo, never 0. |
| | `discountType` | Can be `null` while the receipt needs review. |
| | `reviewReasons` | **New.** A list with `mixed`, `unclear`, `wrongValues`, or an empty list. |
| | `cashierName` | Now typed by the cashier (1 to 60 characters). The same person can appear with different spellings. |
| | `receiptImageUrl` | Every new transaction has a photo. Older ones can be without. |
| | `flags`, `cashierCorrected` | Not used anymore. New transactions have an empty list and `false`. |
| `receiptImages` (GridFS) | | A photo is saved together with its transaction and is not replaced later. |

`announcements`, `counters` and `admins` did not change. No index was added or removed.

---

## 7. All API changes

You need this part only if the Web Portal calls this API. There are no portal endpoints in it.

**Removed**

| Endpoint | Instead |
|---|---|
| `GET`, `POST /establishments/:id/cashiers` and `PATCH`, `DELETE /establishments/:id/cashiers/:cashierId` | The cashier types the name. It comes with each transaction. |
| `POST /establishments/:id/verify-pin` | None. Stores have no PIN. |
| `PUT /transactions/:reference/receipt-image` | The photo is sent with `POST /transactions`. |
| `POST /auth/claim`, `POST /auth/beneficiary/login` | `POST /auth/activation` |
| `GET /beneficiary/card-qr` | None. The app does not show a QR code. |

**New**

| Endpoint | What it does |
|---|---|
| `POST /auth/activation/check` | Says whether a scanned card can be activated. It returns nothing about the person. |
| `POST /auth/activation` | Records the consent, sets the PIN and signs in the phone. |
| `POST /beneficiary/pin` | Checks the PIN. The app asks for it once every 7 days. |

**Changed**

| Endpoint | Change |
|---|---|
| `POST /transactions` | The values and the photo are sent in one request (`multipart/form-data`), and the photo is required. The cashier's name can be any name. Amounts can be empty only when the receipt needs review. The server decides `receiptStatus` and ignores `flags`, `receiptStatus` and `cashierCorrected` from the app. A revoked card is refused with `CARD_NOT_VALID`, the same as an inactive one. |
| `GET /transactions`, `GET /transactions/:reference` | New: `reviewReasons`. Removed: `flags`, `cashierCorrected`. Amounts and type can be `null`. For `unclear` and `wrongValues` receipts they stay `null` until staff have confirmed them, also when the database has values. |
| `GET /beneficiary/transactions` | The same `null` values. The `discountType` filter leaves unconfirmed receipts out. |
| `GET /beneficiary/savings-summary` | Adds up only known discounts. New: `withoutAmountCount`, the number of receipts left out. |
| `GET /beneficiary/bnpc-usage`, `GET /cards/:idNumber/bnpc-usage`, and `bnpcWeek` in other answers | Count only confirmed 5% receipts (section 4). |
| `GET /beneficiary/profile` | `status` can be `revoked`. |
| `GET /cards/verify/:idNumber` | New reason: `revoked`. The answer no longer has the barangay and the weekly 5% numbers. |
| Every request of a cardholder | The server now checks the account, the phone and the PIN date each time. The token has no end date. |
| Sign-in with `ALLOW_BYPASS_AUTH=true` (development only) | Works only for stores now (`POST /auth/login`). It no longer makes test cardholders or test cashiers. |

**Error codes**

- Removed: `UNKNOWN_CASHIER`, `CASHIER_NOT_FOUND`, `DUPLICATE_CASHIER`, `PIN_TOKEN_INVALID`, `IMAGES_DISABLED`, `CLAIM_MISMATCH`, `ALREADY_CLAIMED`, `ACCOUNT_DISABLED`.
- New: `CARD_NOT_REGISTERED`, `CARD_REVOKED`, `CARD_INACTIVE`, `ACCOUNT_DEACTIVATED`, `SIGNED_OUT_OTHER_PHONE`.
- Same name, new meaning: `PIN_REQUIRED`, `PIN_INVALID` and `PIN_LOCKED` are now about the cardholder's PIN, not the store's.

**Settings in `.env`**

- New, all with a default: `CARDHOLDER_PIN_LENGTH` (6, a sample value), `CARDHOLDER_PIN_VALID_DAYS` (7), `CARDHOLDER_PIN_MAX_ATTEMPTS` (5), `CARDHOLDER_PIN_LOCK_SECONDS` (900).
- Not used anymore: `PIN_TOKEN_EXPIRES_IN`, `BYPASS_DEFAULT_PIN`, `STORE_RECEIPT_IMAGES`, `PIN_MAX_ATTEMPTS`, `PIN_LOCK_SECONDS`, `UNUSUAL_FREQUENCY_MAX_TRANSACTIONS`, `UNUSUAL_FREQUENCY_PERIOD`, `SEED_ESTABLISHMENT_PIN`. They can stay in your file; nothing reads them.

**Sample data (`npm run seed`)**

New sample cards and transactions show the new cases: a revoked card (`SC-DEMO-9960-5512`), a receipt without amounts, and a receipt with a wrong value. The seed never changes data that is already there, so use an empty test database to see them.

---

## 8. When this goes live

1. First make the portal ready for `revoked` and for empty amounts.
2. Then update the backend and both mobile apps **at the same time**. An older app cannot save a transaction or sign in a cardholder with the new backend.
3. Cardholders who used the earlier version scan their card once and make a PIN.

---

## 9. To decide with the group

1. **Birthdate:** nothing uses it anymore. Should the portal stop asking for it?
2. **PIN length:** 6 digits is a sample value. Is it final?
3. **Card status `inactive` or `revoked`:** when should the office use which one? The apps refuse both.
