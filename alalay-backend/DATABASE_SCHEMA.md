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
| Masking | Anything shown outside the card check shows ID numbers masked: `SC-DEMO-0187-2041` → `SC-****-****-*041` (prefix, separators and last 3 characters kept). The API returns the unmasked value only in the cashier's card check (`GET /cards/verify/:idNumber`) and to the holder for their own QR code (`GET /beneficiary/card-qr`). |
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
| `birthdate` | Date | yes | Date only, stored as UTC midnight. Used **only** to verify a claim. Never returned by the API. |
| `status` | String enum `active` \| `inactive` | no | Default `active`. Inactive cards fail verification. |
| `expiryDate` | Date | no | Date only (UTC midnight). The card is valid **through the end of this day, Asia/Manila**, and expired from 00:00 the next day. **Leave it out for a card with no expiry** (some PWD IDs are valid for life). An expired card fails the card check (`reason: "expired"`) and cannot get new transactions; the cardholder can still sign in and see their history. |
| `qrPayload` | String | no | Text encoded in the card's QR code. Defaults to `idNumber`. Must contain the ID number: the Establishment App reads the first `SC-…`/`PWD-…` match from the QR and checks it. The Beneficiary App draws its QR from this value. |
| `userId` | ObjectId → `users` | no | Absent until the cardholder claims the account. **Leave the field out; do not set it to `null`.** |
| `claimedAt` | Date | no | Set together with `userId`. |
| `createdAt`, `updatedAt` | Date | yes | |

Indexes:

| Index | Options |
|---|---|
| `{ idNumber: 1 }` | unique |
| `{ userId: 1 }` | unique, partial: only documents where `userId` is an ObjectId |
| `{ barangay: 1, cardType: 1 }` | |

### 2.2 `users`

Beneficiary App logins. Created by the API when a cardholder claims their card.

| Field | Type | Required | Notes |
|---|---|---|---|
| `_id` | ObjectId | yes | |
| `cardholderId` | ObjectId → `cardholders` | yes | |
| `role` | String enum `cardholder` | no | Default `cardholder`, the only value. There are no companion or caregiver accounts. |
| `passwordHash` | String | yes | bcrypt. Never returned by the API. |
| `status` | String enum `active` \| `disabled` | no | Default `active`. Disabled users cannot log in. |
| `consentAt` | Date | yes | When the privacy notice was accepted at activation. |
| `fcmTokens` | [String] | no | Push notification tokens, at most 5 (most recent first). |
| `lastLoginAt` | Date | no | |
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
| `pinHash` | String | yes | bcrypt of a 4 to 6 digit PIN that guards cashier-list edits. Never returned. |
| `status` | String enum `active` \| `suspended` | no | Default `active`. Suspended stores cannot sign in. |
| `failedPinAttempts` | Number | no | Default 0. Server-side PIN lockout counter. |
| `pinLockedUntil` | Date | no | PIN entry is refused until this time. |
| `lastLoginAt` | Date | no | |
| `createdAt`, `updatedAt` | Date | yes | |

Indexes:

| Index | Options |
|---|---|
| `{ username: 1 }` | unique |
| `{ branchCode: 1 }` | unique |

### 2.4 `cashiers`

Names of the cashiers of a store. Managed in the Establishment App behind the store PIN.

| Field | Type | Required | Notes |
|---|---|---|---|
| `_id` | ObjectId | yes | |
| `establishmentId` | ObjectId → `establishments` | yes | |
| `name` | String | yes | Trimmed, 1 to 60 characters, inner spaces collapsed to one. |
| `nameKey` | String | yes | Set automatically: lowercased `name`. Used for the duplicate check. |
| `active` | Boolean | no | Default `true`. Deleting sets `false` (soft delete) so history keeps the name. |
| `createdAt`, `updatedAt` | Date | yes | |

Indexes:

| Index | Options |
|---|---|
| `{ establishmentId: 1, nameKey: 1 }` | unique, partial: `{ active: true }` (a removed name can be added again) |

Cashier-list edits are **not** audit-logged (OPEN Q13).

### 2.5 `transactions`

One document per recorded discount. **Only created after a valid card check.**

| Field | Type | Required | Notes |
|---|---|---|---|
| `_id` | ObjectId | yes | |
| `reference` | String | yes | Format `ALY-YY-#######`, e.g. `ALY-26-0000042`. **Unique.** Generated from `counters`. |
| `cardholderId` | ObjectId → `cardholders` | yes | |
| `establishmentId` | ObjectId → `establishments` | yes | |
| `cashierName` | String | yes | Snapshot of the cashier selected in the app. |
| `cardType` | String enum `sc` \| `pwd` | yes | Snapshot from the cardholder at save time. |
| `totalCentavos` | Integer ≥ 0 | yes | Receipt total. |
| `discountCentavos` | Integer ≥ 0 | yes | Must be ≤ `totalCentavos`. |
| `discountType` | String enum `twenty` \| `five` \| `mixed` | yes | `twenty` = SC/PWD 20%, `five` = BNPC 5%, `mixed` = both on one receipt. |
| `itemCategories` | [String] | no | e.g. `medicine`, `bnpc`, `food`, `general`. Vocabulary is OPEN. |
| `receiptStatus` | String enum `ok` \| `needsReview` | yes | Forced to `needsReview` when `discountType` is `mixed`. |
| `cashierCorrected` | Boolean | no | Default `false`. The cashier edited the values read from the photo. |
| `flags` | [String] | no | Default `[]`. Set by the server or the Web Portal only. Known flags: `overBnpcWeeklyCap` (section 4), `unusualFrequency` (section 4b). Flags never block saving. |
| `clientRequestId` | String | no | Lowercase UUID the Establishment App makes once per save and repeats on retries. A repeat from the same store returns the saved transaction instead of creating another. Optional until the app sends it. |
| `receiptNumber` | String | no | Present only when the duplicate-receipt check is on. |
| `receiptImageUrl` | String | no | API path of the photo, e.g. `/v1/transactions/ALY-26-0000042/receipt-image`. The bytes live in GridFS (see 2.9). |
| `reviewedBy` | ObjectId → `admins` | no | Web Portal review. |
| `reviewedAt` | Date | no | Web Portal review. "Resolved" means this is set. |
| `reviewNotes` | String | no | Web Portal review. Max 1000 characters. |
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

**Resolving a review (Web Portal):** set `reviewedBy`, `reviewedAt`, optional `reviewNotes`, and `receiptStatus: "ok"` in one update.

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

The year rolls over at **00:00 on 1 January, Manila time**, starting a new counter document.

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

- `filename` = the transaction `reference`. A new upload replaces the earlier one.
- `metadata.contentType` = `image/jpeg` or `image/png`.
- Max size 5 MB (env `RECEIPT_IMAGE_MAX_BYTES`). Uploads can be turned off with `STORE_RECEIPT_IMAGES=false`.

### There is **no** `weeklyBnpcUsage` collection

Weekly BNPC usage is always computed from `transactions` (section 4). Do not create or maintain a running total.

---

## 3. Relationships

```
establishments 1 ──── * cashiers
establishments 1 ──── * transactions * ──── 1 cardholders
cardholders    1 ──── 0..1 users (role cardholder)       users.cardholderId / cardholders.userId
transactions   * ──── 0..1 admins                        transactions.reviewedBy
transactions   1 ──── 0..1 receiptImages file            filename = reference
counters       (one document per Manila year)            feeds transactions.reference
announcements  (no foreign keys; matched by cardType and barangay)
```

| From | Field | To | Notes |
|---|---|---|---|
| `users` | `cardholderId` | `cardholders._id` | Required. |
| `cardholders` | `userId` | `users._id` | Back-link set at claim time. |
| `cashiers` | `establishmentId` | `establishments._id` | |
| `transactions` | `establishmentId` | `establishments._id` | |
| `transactions` | `cardholderId` | `cardholders._id` | |
| `transactions` | `reviewedBy` | `admins._id` | Optional. |

Snapshots: `transactions.cashierName` and `transactions.cardType` are copied at save time, so renaming a cashier or editing a card never rewrites history.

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

- **`mixed` receipts are not counted.** They are already `needsReview`, and their BNPC share is checked by a reviewer.
- On save, if a `five` transaction pushes the week past the cap, the transaction **is still saved** and gets the flag `overBnpcWeeklyCap`. The cashier sees a soft warning before saving.

## 4b. Unusual frequency flag (FR-08)

On save, the API counts the card's transactions **at every store** in the current period, Asia/Manila. If that count, the new transaction included, is **more than** the limit, the transaction **is still saved** and gets the flag `unusualFrequency`. The flag is for Web Portal reviewers; the cardholder never sees flags.

| Setting | Default | Notes |
|---|---|---|
| `UNUSUAL_FREQUENCY_MAX_TRANSACTIONS` | `3` | **SAMPLE value.** OSCA/PDAO will set the real one. |
| `UNUSUAL_FREQUENCY_PERIOD` | `day` | `day` = Manila calendar day; `week` = the business week of section 4; `month` = Manila calendar month. |

With the defaults, the 4th and later transactions of one card on one Manila day are flagged.

---

## 5. Beneficiary claim flow (activation)

1. Staff pre-register the card in `cardholders` on the Web Portal. `userId` is absent.
2. The Beneficiary App sends `idNumber`, `birthdate` (`YYYY-MM-DD`), `password` (min 8 characters) and `consent: true`.
3. The API finds the cardholder by `idNumber` and requires `status: "active"` and a matching `birthdate` (date only). A wrong ID, a wrong birthdate and an inactive card all return the same `400 CLAIM_MISMATCH` ("We could not match those details."), so ID numbers cannot be probed. `expiryDate` is not checked: an expired card can still be activated and signed into.
4. If the card is already claimed: `409 ALREADY_CLAIMED`.
5. The API creates the `users` document, then links it with a conditional update:
   ```js
   db.cardholders.updateOne(
     { _id: cardholderId, userId: { $exists: false } },
     { $set: { userId: newUserId, claimedAt: now } }
   )
   ```
   If no document was modified (a parallel claim won), the new user is deleted and `409 ALREADY_CLAIMED` is returned. On success the API returns a session token.

To **reset a claim** from the Web Portal (e.g. a lost account): delete the `users` document and `$unset` both `userId` and `claimedAt` on the cardholder.

---

## 6. What each client writes

| Collection | Web Portal | Establishment App (via API) | Beneficiary App (via API) |
|---|---|---|---|
| `cardholders` | **Creates and edits** `idNumber`, `cardType`, `displayName`, `barangay`, `birthdate`, `status`, `expiryDate`, `qrPayload`. Resets claims. | Read only (card check) | Claim sets `userId`, `claimedAt` |
| `users` | May set `status: "disabled"`; deletes to reset a claim | — | Creates at claim; updates `lastLoginAt`, `fcmTokens` |
| `establishments` | **Creates** accounts (bcrypt `passwordHash` and `pinHash`), edits details, sets `status`, resets password/PIN, may clear `failedPinAttempts`/`pinLockedUntil` | Updates `lastLoginAt`, `failedPinAttempts`, `pinLockedUntil` | — |
| `cashiers` | Read only | **Creates, renames, soft-deletes** (PIN required) | — |
| `transactions` | Review fields only: `reviewedBy`, `reviewedAt`, `reviewNotes`, `receiptStatus: "ok"`; may add `flags` | **Creates**; uploads the receipt photo (`receiptImageUrl`) | Read only |
| `announcements` | **Creates, edits, deletes** | — | Read only |
| `counters` | **Never writes** | Incremented by the API on every save | — |
| `admins` | **Owns** | — | — |
| `receiptImages` (GridFS) | Read only | Uploads | Reads own receipts through the API |

Rules for direct writes from the Web Portal:

- Store `idNumber` and `branchCode` uppercase, `username` lowercase.
- Hash passwords and PINs with bcrypt (cost 12). Never store them in plain text.
- Store `birthdate` as UTC midnight.
- Store `expiryDate` as a Date at UTC midnight of the last valid day. For a card with no expiry, leave the field out (`null` also means no expiry).
- Keep money as integer centavos.
- Never write `clientRequestId`; it belongs to the Establishment App.
- Never set `cardholders.userId` to `null`; `$unset` it instead.
- Never write a document for an invalid card check.
