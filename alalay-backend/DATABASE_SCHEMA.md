# ALALAY Database Schema

Shared MongoDB Atlas database for the three ALALAY clients:

| Client | Who uses it | How it reaches the data |
|---|---|---|
| Establishment App (Flutter) | Cashiers, one account per store | REST API (`alalay-backend`) |
| Beneficiary App (Flutter) | SC / PWD cardholders | REST API (`alalay-backend`) |
| Web Portal (React) | OSCA / PDAO staff and admins | Reads and writes the database directly (or through its own API) |

**Proof of concept, synthetic data only.** Never load real personal data into this database.

- Database name: `alalay` (env `MONGODB_DB_NAME`).
- Schemas are defined with Mongoose in `alalay-backend/src/models/`. This document is the contract; if the two disagree, tell the backend owner.
- It follows the paper v7.2. What changed from the version before is in [`../WEB_DEV_CHANGES.md`](../WEB_DEV_CHANGES.md).
- **Fields that are no longer used stay in the database.** Do not delete or rename them.

---

## 1. Conventions

| Topic | Rule |
|---|---|
| Field names | camelCase. |
| Primary key | `_id` (ObjectId). The API returns it as `id` (string). |
| Timestamps | Every collection has `createdAt` and `updatedAt` (Mongoose `timestamps: true`). Set both when inserting directly. |
| Dates | Stored in UTC. The business week and the reference year are computed in **Asia/Manila (UTC+8, no DST)**. |
| Date-only fields | `birthdate` and `expiryDate` are stored as **UTC midnight** of that date, e.g. `1955-03-14T00:00:00.000Z`. `expiryDate` is a Manila calendar date (the API also reads a value stored at Manila midnight as the same day). |
| Money | **Integer centavos** everywhere. `totalCentavos: 125050` = ₱1,250.50. Never store floats or peso strings. |
| Enums | Lowercase camelCase strings (`needsReview`, not `NEEDS_REVIEW`). |
| ID numbers | Pattern (configurable, OPEN): `^(SC|PWD)-[A-Z0-9]{4}-\d{4}-\d{4}$`. Stored **uppercase**. |
| Secrets | Passwords and PINs are stored **only as bcrypt hashes** (cost 12). Use `bcrypt` or `bcryptjs`; `$2a$`/`$2b$` hashes are both accepted. |
| Addresses | Store the **barangay only**, never a full address. |
| Masking | Anything shown outside the card check shows ID numbers masked: `SC-DEMO-0187-2041` → `SC-****-****-*041` (prefix, separators and last 3 characters kept). The API returns the unmasked value only in the cashier's card check (`GET /cards/verify/:idNumber`). |
| Invalid card checks | **Never stored or logged.** There is no collection for them. |

---

## 2. Collections

### 2.1 `cardholders`

The registry of Senior Citizen and PWD cards. Pre-registered by staff on the Web Portal.

| Field | Type | Required | Notes |
|---|---|---|---|
| `_id` | ObjectId | yes | |
| `idNumber` | String | yes | Uppercase, matches the ID pattern. **Unique.** |
| `cardType` | String enum `sc` \| `pwd` | yes | Must match the ID prefix (`SC-` → `sc`, `PWD-` → `pwd`). |
| `displayName` | String | yes | Max 120 characters. |
| `barangay` | String | yes | Max 80 characters. Barangay only, never a full address. Use one consistent spelling: announcement targeting compares this value exactly. |
| `birthdate` | Date | no | Date only, stored as UTC midnight. **Not used anymore:** activation no longer asks for it. Never returned by the API. |
| `status` | String enum `active` \| `inactive` \| `revoked` | no | Default `active`. Set by the office. Only an `active` card passes the card check, gets transactions and can be used to activate the Beneficiary App. |
| `expiryDate` | Date | no | Date only (UTC midnight). The card is valid **through the end of this day, Asia/Manila**, and expired from 00:00 the next day. **Leave it out for a card with no expiry** (some PWD IDs are valid for life). An expired card fails the card check (`reason: "expired"`) and cannot get new transactions; the cardholder can still use the Beneficiary App and see their history. |
| `qrPayload` | String | no | For the office only: the text of the card's QR code, when it is not just the ID number. The API does not read it. **The printed QR code must contain the `idNumber`:** both apps take the first `SC-…`/`PWD-…` number in the code and ignore the rest. |
| `userId` | ObjectId → `users` | no | Absent until the cardholder activates the account. **Leave the field out; do not set it to `null`.** |
| `claimedAt` | Date | no | The first activation. Set together with `userId`. |
| `createdAt`, `updatedAt` | Date | yes | |

Indexes:

| Index | Options |
|---|---|
| `{ idNumber: 1 }` | unique |
| `{ userId: 1 }` | unique, partial: only documents where `userId` is an ObjectId |
| `{ barangay: 1, cardType: 1 }` | |

### 2.2 `users`

Beneficiary App accounts. Created by the API when a cardholder activates the app (section 5).

| Field | Type | Required | Notes |
|---|---|---|---|
| `_id` | ObjectId | yes | |
| `cardholderId` | ObjectId → `cardholders` | yes | |
| `role` | String enum `cardholder` | no | Default `cardholder`, the only value. There are no companion or caregiver accounts. |
| `status` | String enum `active` \| `disabled` | no | Default `active`. **`disabled` = the office deactivated the account.** The app signs out on its next request and says why, and the card cannot be activated again. Set it back to `active` to allow a new activation. |
| `consentAt` | Date | yes | When the privacy notice was accepted. Set at every activation. |
| `pinHash` | String | no | bcrypt hash of the PIN (6 digits, SAMPLE length). Set at every activation. Never returned by the API. |
| `pinVerifiedAt` | Date | no | The last time the right PIN was entered. The PIN is asked again 7 days later. |
| `failedPinAttempts` | Number | no | Default 0. Wrong tries in a row. |
| `pinLockedUntil` | Date | no | PIN entry is refused until this time (15 minutes after 5 wrong tries). |
| `sessionId` | String | no | The one phone that is signed in. New at every activation, so the phone before it is signed out. Never returned by the API. |
| `fcmTokens` | [String] | no | Push notification tokens, at most 5 (most recent first). Emptied at every activation. |
| `lastLoginAt` | Date | no | The last activation. |
| `passwordHash` | String | no | **Not used anymore:** from the earlier password login. |
| `createdAt`, `updatedAt` | Date | yes | |

Indexes:

| Index | Options |
|---|---|
| `{ cardholderId: 1, role: 1 }` | unique |

### 2.3 `establishments`

One account per store. Created by an admin on the Web Portal.

| Field | Type | Required | Notes |
|---|---|---|---|
| `_id` | ObjectId | yes | |
| `name` | String | yes | |
| `branch` | String | yes | |
| `branchCode` | String | yes | Uppercase. **Unique.** |
| `businessType` | String enum `pharmacy` \| `grocery` \| `restaurant` \| `other` | yes | Drives the default item categories in the Establishment App. |
| `username` | String | yes | Lowercase. **Unique.** Used to sign in. |
| `passwordHash` | String | yes | bcrypt. Never returned. |
| `status` | String enum `active` \| `suspended` | no | Default `active`. Suspended stores cannot sign in. |
| `lastLoginAt` | Date | no | |
| `pinHash`, `failedPinAttempts`, `pinLockedUntil` | String, Number, Date | no | **Not used anymore:** the store PIN guarded the cashier list. New stores do not need a PIN. |
| `createdAt`, `updatedAt` | Date | yes | |

Indexes:

| Index | Options |
|---|---|
| `{ username: 1 }` | unique |
| `{ branchCode: 1 }` | unique |

### 2.4 `cashiers` (not used anymore)

The Establishment App has no cashier list: the cashier on duty types his or her name, and it is saved with each transaction (`transactions.cashierName`). The API no longer reads or writes this collection. Documents from before stay as they are (`establishmentId`, `name`, `nameKey`, `active`).

### 2.5 `transactions`

One document per recorded discount. **Only created after a valid card check, and always with a receipt photo.**

| Field | Type | Required | Notes |
|---|---|---|---|
| `_id` | ObjectId | yes | |
| `reference` | String | yes | Format `ALY-YY-#######`, e.g. `ALY-26-0000042`. **Unique.** Generated from `counters`. |
| `cardholderId` | ObjectId → `cardholders` | yes | |
| `establishmentId` | ObjectId → `establishments` | yes | |
| `cashierName` | String | yes | Typed by the cashier on duty (trimmed, 1 to 60 characters). It is only a name, not a link to `cashiers`, so the same person can appear with different spellings. |
| `cardType` | String enum `sc` \| `pwd` | yes | Snapshot from the cardholder at save time. |
| `totalCentavos` | Integer ≥ 1 or `null` | unless in review | Purchase amount before the discount. **`null` = the photo could not be read. Never 0.** |
| `discountCentavos` | Integer ≥ 1 or `null` | unless in review | Must be ≤ `totalCentavos`. The same rule for `null`. |
| `discountType` | String enum `twenty` \| `five` \| `mixed`, or `null` | unless in review | `twenty` = SC/PWD 20%, `five` = BNPC 5%, `mixed` = both on one receipt. |
| `itemCategories` | [String] | no | e.g. `medicine`, `bnpc`, `food`, `general`. Vocabulary is OPEN. |
| `receiptStatus` | String enum `ok` \| `needsReview` | yes | Set by the API: `needsReview` when there is a review reason. The Web Portal sets `ok` after a review. |
| `reviewReasons` | [String] of `mixed`, `unclear`, `wrongValues` | no | Default `[]`. Why staff must check the receipt (see below). Kept after the review. |
| `clientRequestId` | String | no | Lowercase UUID the Establishment App makes once per receipt and repeats on retries, so one receipt is never saved twice. |
| `receiptNumber` | String | no | Present only when the duplicate-receipt check is on. |
| `receiptImageUrl` | String | no | API path of the photo, e.g. `/v1/transactions/ALY-26-0000042/receipt-image`. The bytes are in GridFS (see 2.9). |
| `reviewedBy` | ObjectId → `admins` | no | Web Portal review. |
| `reviewedAt` | Date | no | Web Portal review. |
| `reviewNotes` | String | no | Web Portal review. Max 1000 characters. |
| `flags`, `cashierCorrected` | [String], Boolean | no | **Not used anymore.** The API sets no flags, and values cannot be typed in the app. New transactions have the empty defaults (`[]`, `false`); older ones keep what they have. |
| `createdAt`, `updatedAt` | Date | yes | `createdAt` is the transaction time. |

Indexes:

| Index | Options | Used by |
|---|---|---|
| `{ reference: 1 }` | unique | reference lookup |
| `{ establishmentId: 1, createdAt: -1 }` | | store history |
| `{ cardholderId: 1, createdAt: -1 }` | | beneficiary history |
| `{ cardholderId: 1, discountType: 1, createdAt: -1 }` | | weekly BNPC aggregation |
| `{ receiptStatus: 1, createdAt: -1 }` | | Web Portal review queue |
| `{ establishmentId: 1, receiptNumber: 1 }` | partial: `receiptNumber` exists | duplicate-receipt check |
| `{ establishmentId: 1, clientRequestId: 1 }` | **unique**, partial: `clientRequestId` is a string | no double saving (documents without it are not indexed) |

**Review reasons**

| Reason | Meaning | Values in the database | What the apps show |
|---|---|---|---|
| `mixed` | The receipt has both a 5% and a 20% discount | As read from the photo | The values, marked "needs review". They count in the cardholder's savings, not in the weekly 5% total. |
| `unclear` | The photo was still unclear after a rescan | Only what could be read; the rest is `null` | No amounts, no type, no categories. Counted nowhere. |
| `wrongValues` | The cashier said a value was still wrong after a rescan | As read from the photo, **so at least one is wrong** | The same as `unclear` |

A receipt can have more than one reason. Receipts saved before paper v7.2 can be `needsReview` without a reason; the apps show their values.

**Resolving a review (Web Portal):** open the photo, correct or fill in `totalCentavos`, `discountCentavos`, `discountType` and `itemCategories`, and set `reviewedBy`, `reviewedAt`, optional `reviewNotes` and `receiptStatus: "ok"` in the same update. The apps then show the amounts, and a 5% discount starts to count in the weekly total of the week the transaction was made. If the photo cannot be read, set `reviewedAt` and `reviewNotes` and leave `needsReview`; do not write 0 or a guess. Leave `reviewReasons` as they are.

### 2.6 `announcements`

Written by the Web Portal, read by the Beneficiary App.

| Field | Type | Required | Notes |
|---|---|---|---|
| `_id` | ObjectId | yes | |
| `title` | String | yes | Max 150. |
| `body` | String | yes | Max 5000. Plain text. |
| `targetCardType` | String enum `all` \| `sc` \| `pwd` | no | Default `all`. |
| `barangay` | String or `null` | no | `null` or missing = all barangays. Otherwise must equal the cardholder's `barangay` exactly. |
| `source` | String enum `lgu` \| `osca` \| `pdao` | no | |
| `createdAt`, `updatedAt` | Date | yes | Newest first in the app. |

Indexes:

| Index | Options |
|---|---|
| `{ createdAt: -1 }` | |
| `{ targetCardType: 1, barangay: 1, createdAt: -1 }` | |

**Who sees an announcement:** `targetCardType` is `all` or the cardholder's `cardType`, **and** `barangay` is `null`/missing or equals the cardholder's `barangay`.

### 2.7 `counters`

Sequence numbers for transaction references. **Written by the API only.**

| Field | Type | Required | Notes |
|---|---|---|---|
| `_id` | String | yes | `txn-` + 2-digit year in Asia/Manila, e.g. `txn-26`. |
| `seq` | Integer | yes | Last number used that year. |
| `createdAt`, `updatedAt` | Date | yes | |

Reference = `ALY-` + 2-digit Manila year + `-` + `seq` padded to 7 digits. The API increments atomically:

```js
db.counters.findOneAndUpdate(
  { _id: "txn-26" },
  { $inc: { seq: 1 } },
  { upsert: true, returnDocument: "after" }
)
// seq 42 → "ALY-26-0000042"
```

The year rolls over at **00:00 on 1 January, Manila time**, starting a new counter document. A save that fails can leave a gap in the numbers.

### 2.8 `admins` (stub, owned by the Web Portal)

The backend has no model or endpoint for this collection. The only contract is that `transactions.reviewedBy` holds an `admins._id`. Suggested minimum:

| Field | Type | Required | Notes |
|---|---|---|---|
| `_id` | ObjectId | yes | |
| `email` | String | yes | Lowercase. Unique. |
| `passwordHash` | String | yes | bcrypt. |
| `role` | String enum `admin` \| `osca` \| `pdao` | yes | |
| `status` | String enum `active` \| `disabled` | no | Default `active`. |
| `createdAt`, `updatedAt` | Date | yes | |

### 2.9 GridFS bucket `receiptImages`

Receipt photos uploaded by the Establishment App (`receiptImages.files` and `receiptImages.chunks`).

- `filename` = the transaction `reference`. The photo is saved together with its transaction and is not replaced later. Transactions from before paper v7.2 can be without one.
- `metadata.contentType` = `image/jpeg` or `image/png`.
- Max size 5 MB (env `RECEIPT_IMAGE_MAX_BYTES`).

### There is **no** `weeklyBnpcUsage` collection

Weekly BNPC usage is always computed from `transactions` (section 4). Do not create or maintain a running total.

---

## 3. Relationships

```
establishments 1 ──── * transactions * ──── 1 cardholders
cardholders    1 ──── 0..1 users (role cardholder)       users.cardholderId / cardholders.userId
transactions   * ──── 0..1 admins                        transactions.reviewedBy
transactions   1 ──── 0..1 receiptImages file            filename = reference (always one for new transactions)
counters       (one document per Manila year)            feeds transactions.reference
announcements  (no foreign keys; matched by cardType and barangay)
```

| From | Field | To | Notes |
|---|---|---|---|
| `users` | `cardholderId` | `cardholders._id` | Required. |
| `cardholders` | `userId` | `users._id` | Back-link, set at the first activation. |
| `transactions` | `establishmentId` | `establishments._id` | |
| `transactions` | `cardholderId` | `cardholders._id` | |
| `transactions` | `reviewedBy` | `admins._id` | Optional. |

Snapshots: `transactions.cashierName` and `transactions.cardType` are saved with the transaction, so editing a card never rewrites history.

---

## 4. Weekly BNPC cap (aggregation)

Rule (DTI-DA-DOE Joint Administrative Order 24-02): the 5% BNPC discount is capped at **₱125.00 = 12,500 centavos per week** (on up to ₱2,500 of purchases). **No carry-over** of unused cap.

- **Week:** Monday 00:00 to the next Monday 00:00, **Asia/Manila**. In UTC that is Sunday 16:00 to the next Sunday 16:00.
- Configurable: `WEEK_STARTS_ON` (0 = Sunday … 6 = Saturday, default 1), `BUSINESS_TZ_OFFSET_MINUTES` (default 480), `BNPC_WEEKLY_CAP_DISCOUNT_CENTAVOS` (default 12500).

```js
db.transactions.aggregate([
  { $match: {
      cardholderId: ObjectId("<cardholder _id>"),
      discountType: "five",
      receiptStatus: "ok",
      createdAt: { $gte: weekStart, $lt: weekEnd }   // UTC instants of the Manila week
  } },
  { $group: { _id: null, usedCentavos: { $sum: "$discountCentavos" }, transactionCount: { $sum: 1 } } }
])
```

Result returned by the API:

```json
{
  "weekStart": "2026-11-22T16:00:00.000Z",
  "weekEnd": "2026-11-29T16:00:00.000Z",
  "usedCentavos": 6250,
  "capCentavos": 12500,
  "remainingCentavos": 6250,
  "transactionCount": 1
}
```

- **Receipts that need review do not count** until staff have checked them (`receiptStatus: "ok"`).
- **`mixed` receipts are not counted,** also after a review: their 5% part is not stored on its own.
- Passing the cap does not stop a save and sets no flag. The Web Portal can compare `usedCentavos` with the cap to find weeks above it.

---

## 5. Activating the Beneficiary App

1. The office registers the card in `cardholders` on the Web Portal and prints it with a QR code that contains the ID number.
2. The app scans the QR code and sends only the ID number to `POST /auth/activation/check`. The card must be registered with `status: "active"`, and its account must not be `disabled`. The answer says nothing about the person. `expiryDate` is not checked: the holder of an expired card can activate and see the history.
3. The app shows the privacy notice. After the cardholder accepts it and makes a PIN, the app sends the ID number, the consent and the PIN to `POST /auth/activation`. The API checks the card again and writes, in one step:
   ```js
   db.users.findOneAndUpdate(
     { cardholderId, role: "cardholder" },
     {
       $set: {
         consentAt: now, pinHash: "<bcrypt>", pinVerifiedAt: now, failedPinAttempts: 0,
         sessionId: "<new UUID>", lastLoginAt: now, fcmTokens: []
       },
       $unset: { pinLockedUntil: 1 }
     },
     { upsert: true }
   )
   ```
   At the first activation it also sets `cardholders.userId` and `claimedAt`. Only then does it send the cardholder's data.
4. Activating again (new phone, or a forgotten PIN) uses the same steps and the same `users` document. The new `sessionId` signs out the phone before it.

**Deactivate an account (Web Portal):** set `users.status: "disabled"`. **Turn it on again:** set `"active"`; the cardholder then scans the card and makes a PIN again. A lost phone or a forgotten PIN needs no change in the database: the cardholder activates again.

---

## 6. What each client writes

| Collection | Web Portal | Establishment App (via API) | Beneficiary App (via API) |
|---|---|---|---|
| `cardholders` | **Creates and edits** `idNumber`, `cardType`, `displayName`, `barangay`, `status`, `expiryDate`, `qrPayload` | Read only (card check) | The first activation sets `userId`, `claimedAt` |
| `users` | `status` only (`disabled` / `active`) | — | Creates at the first activation; then the consent, PIN, phone and token fields |
| `establishments` | **Creates** accounts (bcrypt `passwordHash`), edits details, sets `status`, resets the password | Updates `lastLoginAt` | — |
| `transactions` | Reviews only: `reviewedBy`, `reviewedAt`, `reviewNotes`, `receiptStatus: "ok"` and the corrected amounts, type and categories (section 2.5) | **Creates**, with the receipt photo | Read only |
| `announcements` | **Creates, edits, deletes** | — | Read only |
| `counters` | **Never writes** | Incremented by the API on every save | — |
| `admins` | **Owns** | — | — |
| `receiptImages` (GridFS) | Read only | Saved with the transaction | The API can serve a cardholder's own receipts |

Rules for direct writes from the Web Portal:

- Store `idNumber` and `branchCode` uppercase, `username` lowercase.
- Hash passwords and PINs with bcrypt (cost 12). Never store them in plain text.
- Store `expiryDate` as a Date at UTC midnight of the last valid day. For a card with no expiry, leave the field out (`null` also means no expiry).
- Keep money as integer centavos. Leave an unknown amount `null`, never 0.
- Never write `clientRequestId`, `users.pinHash` or `users.sessionId`; they belong to the apps.
- Never set `cardholders.userId` to `null`; leave it as it is.
- Never write a document for an invalid card check.
