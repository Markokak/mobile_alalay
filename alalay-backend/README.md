# ALALAY API (`alalay-backend`)

REST API for ALALAY, a capstone system (National University, Quezon City) that records Senior Citizen (SC) and PWD discount transactions. It serves the Establishment App and the Beneficiary App (Flutter) and shares one MongoDB Atlas database with the Web Portal (React).

**Proof of concept with synthetic data only.** Do not load real personal data.

- Database contract: [`DATABASE_SCHEMA.md`](DATABASE_SCHEMA.md)
- Stack: Node.js ≥ 20 (ESM), Express 5, Mongoose 9, zod, JWT, bcryptjs, multer, GridFS

---

## 1. Setup

```bash
cd alalay-backend
npm install
cp .env.example .env      # Windows PowerShell: Copy-Item .env.example .env
```

Fill in `.env` as described below.

### 1.1 MongoDB Atlas connection string

**With the Atlas CLI**

```bash
atlas auth login
atlas clusters list
atlas clusters connectionStrings describe <cluster-name>
```

The last command prints a `mongodb+srv://<cluster-host>/` address. Build the URI as:

```
MONGODB_URI=mongodb+srv://<db-user>:<db-password>@<cluster-host>/?retryWrites=true&w=majority&appName=alalay
```

**With the Atlas UI:** open the cluster, click **Connect → Drivers → Node.js**, and copy the connection string.

**Database user:** Atlas → *Security → Database Access → Add New Database User*. Use password authentication and the built-in role *Read and write to any database* (or scope it to the `alalay` database).

**Network access:** Atlas → *Security → Network Access → Add IP Address*. Add your current IP for development. For a hosted API, add the host's outbound IPs. Avoid `0.0.0.0/0` outside short tests.

**Special characters in the password** must be URL-encoded in the URI:

| Character | Encoded |
|---|---|
| `@` | `%40` |
| `:` | `%3A` |
| `/` | `%2F` |
| `?` | `%3F` |
| `#` | `%23` |
| `%` | `%25` |

`MONGODB_DB_NAME` (default `alalay`) selects the database; it does not need to be in the URI.

### 1.2 JWT secret

```bash
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```

Put the output in `JWT_SECRET`. The server refuses to start with fewer than 32 characters.

### 1.3 Sample store password

Set `SEED_ESTABLISHMENT_PASSWORD` (8+ characters) before seeding.

---

## 2. Run

```bash
npm run seed     # SAMPLE data; safe to run again, never deletes
npm run dev      # restarts on file changes
# or: npm start
```

Check it:

```bash
curl http://localhost:3000/v1/health
# {"status":"ok","db":"connected","authMode":"bypass","time":"2026-..."}
```

Other scripts:

| Script | What it does |
|---|---|
| `npm test` | Unit tests (ID masking and pattern, Manila day/week/month boundaries, card expiry, reference year, date parsing, log redaction) and route tests. Route tests run the real API against an **in-memory MongoDB** (`mongodb-memory-server`) and never connect to Atlas; the test settings override any `.env`. The first run downloads a MongoDB server binary into `node_modules/.cache`, so it needs internet once. |
| `npm run sync-indexes` | Builds the indexes declared in the models. **Also drops indexes not declared in a model.** Run it in production, where automatic index building is off. |

### What the seed creates (all labelled SAMPLE)

| Data | Details |
|---|---|
| 13 cardholders | Across QC barangays: active, expired, inactive (`SC-DEMO-3310-7781`, `PWD-DEMO-3320-7788`) and revoked (`SC-DEMO-9960-5512`) cards. `SC-DEMO-0000-0000` does not exist (use it to test "not registered"). Expiry dates are counted from the day the seed runs (see below). |
| Establishment | "Botika Demo", pharmacy, username `botika.demo`, password from `SEED_ESTABLISHMENT_PASSWORD` |
| 15 transactions | 14 in the last 7 days, plus one 45 days ago for the expired card `SC-DEMO-8850-1029`. Three need review: one with both discounts, one unclear photo without amounts, and one with a wrong value. All use the same sample receipt picture. Only added if the store has none. |
| 3 announcements | SC only; PWD only in Bagong Silangan; everyone |

The seed creates no Beneficiary App account: activate one in the app with a printed mock card. [`../alalay-beneficiary/tool/mock_card_qr`](../alalay-beneficiary/tool/mock_card_qr) makes the QR codes for the seed cards.

Sample card expiry (active cards):

| State | Cards |
|---|---|
| Valid, with an expiry date | `SC-DEMO-0187-2041` (3 years), `SC-DEMO-5521-0093` (2 years), `SC-DEMO-7740-2268` (1 year), `PWD-DEMO-1201-3344` (3 years), `PWD-DEMO-4430-9900` (5 years) |
| Valid, no expiry date | `SC-DEMO-4402-1150`, `SC-DEMO-6630-4417`, `PWD-DEMO-2210-5566` |
| Expired | `SC-DEMO-8850-1029` (30 days ago), `PWD-DEMO-5540-2201` (yesterday) |

The seed never updates existing documents, so a database seeded with an older version keeps its old sample cards and transactions. Seed an empty database to get everything above.

---

## 3. Point the Flutter apps at the API

Run these from the app folder, e.g. `../alalay-establishment`.

| Device | Command |
|---|---|
| Android emulator | `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/v1` |
| Physical phone (same Wi-Fi) | `flutter run --dart-define=API_BASE_URL=http://<your-computer-LAN-IP>:3000/v1` |
| iOS simulator | `flutter run --dart-define=API_BASE_URL=http://localhost:3000/v1` |

Find the LAN IP with `ipconfig` (Windows) or `ipconfig getifaddr en0` (macOS). Allow port 3000 through the computer's firewall. Plain `http://` works in Android **debug** builds only (`alalay-establishment/android/app/src/debug/AndroidManifest.xml` sets `usesCleartextTraffic`); release builds need HTTPS. On iOS, `NSAllowsLocalNetworking` permits `http://localhost` and local-network addresses.

---

## 4. Signing in

Send `Authorization: Bearer <token>`. Tokens are JWT (HS256), issuer `alalay-api`, audience `alalay-apps`.

| | Store (Establishment App) | Cardholder (Beneficiary App) |
|---|---|---|
| Sign in | `POST /auth/login` with username and password | `POST /auth/activation` with the scanned card, the consent and a new PIN |
| Token holds | `{ sub, role: 'establishment', establishmentId, bypass? }` | `{ sub, role: 'cardholder', cardholderId, sid }` |
| Ends | After `JWT_EXPIRES_IN` (default 12 h) | No end date: the cardholder stays signed in |
| Checked on every request | The token | The token, the account, the phone and the PIN date, in the database |

**Rules for cardholders**

- **The activation check is in one place:** `src/services/activationCheck.js`. Today the card must be registered and `active`. If the group adds another check, it goes there.
- **Consent first:** `POST /auth/activation/check` says only whether the card can be used. Personal information is sent for the first time in the answer that also records the consent.
- **One phone per account:** every activation makes a new `users.sessionId`, which is the `sid` in that phone's token. The phone before it gets `401 SIGNED_OUT_OTHER_PHONE`.
- **PIN once every 7 days** (`CARDHOLDER_PIN_VALID_DAYS`): after that every request gets `403 PIN_REQUIRED` until `POST /beneficiary/pin` succeeds. The PIN is kept as a bcrypt hash. After 5 wrong tries in a row (`CARDHOLDER_PIN_MAX_ATTEMPTS`) it is locked for 15 minutes (`CARDHOLDER_PIN_LOCK_SECONDS`).
- **PIN length:** 6 digits is a SAMPLE value (`CARDHOLDER_PIN_LENGTH`). Change it together with `AppConfig.pinLength` in the app.
- **Forgotten PIN:** the cardholder scans the card again and makes a new one.
- **Deactivated account** (`users.status: 'disabled'`, set by the office): `401 ACCOUNT_DEACTIVATED` on the next request, and the card cannot be activated again until the office sets it back to `active`.

### `ALLOW_BYPASS_AUTH=true` (development only)

Lets the Establishment App be tested before store accounts exist. `POST /auth/login` then accepts any non-empty username and password: it uses the establishment with that username, or creates `DEV <username>` (branch "Development", branch code `DEV-<random>`, pharmacy, unusable password). Everything after sign-in uses the real code. The Beneficiary App has no bypass: activate it with a sample card.

The server prints a large warning at start while bypass is on. To turn it off, set `ALLOW_BYPASS_AUTH=false` and restart. With `NODE_ENV=production` the server **refuses to start** if bypass is on.

Rate limits: `/auth/*` 30 requests per 15 minutes per IP (300 while bypass is on); everything else 300 per minute.

---

## 5. Endpoints

Base path `/v1` (`API_BASE_PATH`). Money is always integer centavos. All errors use:

```json
{ "error": { "code": "PIN_INVALID", "message": "Wrong PIN.", "details": { "attemptsRemaining": 3 } } }
```

### 5.1 General

| Method and path | Auth | Response |
|---|---|---|
| `GET /health` | none | `200 { status: 'ok', db: 'connected', authMode, time }` or `503` with `status: 'degraded'` |

### 5.2 Establishment App (role `establishment`)

`/establishments/:id` must be the establishment in the token, otherwise `403 FORBIDDEN`.

| Method and path | Request | Success | Errors |
|---|---|---|---|
| `POST /auth/login` | `{ username, password }` | `200 { token, tokenType, expiresAt, authMode, establishment: { id, name, branch, branchCode, businessType } }` | `401 INVALID_CREDENTIALS`, `401 ACCOUNT_SUSPENDED`, `400 VALIDATION_ERROR`, `429 RATE_LIMITED` |
| `GET /establishments/:id` | – | `200 { establishment }` | `403 FORBIDDEN`, `404 ESTABLISHMENT_NOT_FOUND` |
| `GET /cards/verify/:idNumber` | – | Always `200`, `Cache-Control: no-store`. Valid: `{ result: 'valid', cardholder: { idNumber, cardType, displayName, status, expiryDate } }` (`expiryDate` is `YYYY-MM-DD` or `null`). Not valid: `{ result: 'invalid', reason: 'unreadable' \| 'notFound' \| 'revoked' \| 'inactive' \| 'expired', maskedId }`, checked in that order, plus `expiryDate` when the reason is `expired`. **Invalid checks are never stored or logged.** | |
| `GET /cards/:idNumber/bnpc-usage` | – | `200 { maskedId, weekStart, weekEnd, usedCentavos, capCentavos, remainingCentavos, transactionCount }` (not used by the app) | `404 CARD_NOT_FOUND`, `422 CARD_EXPIRED` |
| `POST /transactions` | multipart: field `data` (JSON, see below) and file `image` (JPEG or PNG, ≤ 5 MB) | `201 { transaction, bnpcWeek }`. A repeated `clientRequestId` from the same store: `200` with the saved transaction and the header `Idempotent-Replayed: true`. | see below |
| `GET /transactions?from&to&cardType&receiptStatus&q&page&limit` | `from`/`to`: `YYYY-MM-DD` (whole Manila day) or ISO date-time; `limit` ≤ 200 (default 50) | `200 { items: [transaction], page, limit, total }`, newest first | |
| `GET /transactions/:reference` | – | `200 { transaction }` | `404 TRANSACTION_NOT_FOUND` (also for other stores' references) |
| `GET /transactions/:reference/receipt-image` | store or cardholder of the transaction | image bytes, `Cache-Control: private, no-store` | `404 TRANSACTION_NOT_FOUND`, `404 IMAGE_NOT_FOUND` |

**Saving a transaction** (`POST /transactions`). The values and the receipt photo are one request, so a transaction never exists without its photo. The `data` field:

| Field | Value |
|---|---|
| `idNumber` | The card's ID number. The card is checked again. |
| `cashierName` | Typed by the cashier on duty: trimmed, 1 to 60 characters |
| `totalCentavos`, `discountCentavos` | Whole centavos, more than 0, or `null` when the photo could not be read |
| `discountType` | `twenty`, `five`, `mixed` or `null` |
| `itemCategories` | Up to 20 words, for example `medicine` |
| `reviewReasons` | Why staff must check the receipt: `mixed`, `unclear`, `wrongValues`. Empty when the cashier found the values right. |
| `clientRequestId` | Optional UUID, new for each receipt and the same on every retry |
| `receiptNumber` | Optional. Used only when `ENABLE_DUPLICATE_RECEIPT_CHECK=true`. |

Rules:

- **Empty values only for "needs review".** Without a review reason (and unless the type is `mixed`), a missing amount or type is refused. An amount is never stored as 0: send `null`.
- The server sets `receiptStatus`: `needsReview` when there is a reason, otherwise `ok`. It adds the reason `mixed` itself.
- **No double saving:** when this store already used the `clientRequestId`, the saved transaction is returned and nothing else is checked or saved. This runs first, so a retry also succeeds when the card changed or the photo is gone. A unique index stops two copies sent at the same moment.
- A card that is not registered, inactive, revoked or expired saves nothing. A card is valid through the end of its `expiryDate`, Asia/Manila. `cardType` comes from the card, never from the app.
- Unknown fields are ignored, also `flags`, `receiptStatus` and `cashierCorrected`. The server sets no flags.

| Status | Codes |
|---|---|
| 400 | `VALIDATION_ERROR`, `INVALID_JSON`, `UPLOAD_ERROR`, `IMAGE_REQUIRED` |
| 409 | `DUPLICATE_RECEIPT` (only when that check is on) |
| 413, 415 | `FILE_TOO_LARGE`, `UNSUPPORTED_IMAGE` |
| 422 | `CARD_NOT_VALID`, `CARD_EXPIRED` |

Transaction as the store gets it:

```json
{
  "id": "…", "reference": "ALY-26-0000042",
  "cardholderIdNumberMasked": "SC-****-****-*041", "cardholderName": "SAMPLE Rosa Dela Cruz",
  "cardType": "sc", "establishmentId": "…", "cashierName": "Marisol Santos",
  "createdAt": "2026-11-25T02:42:00.000Z",
  "totalCentavos": 47000, "discountCentavos": 8393, "discountType": "twenty",
  "itemCategories": ["medicine"], "receiptStatus": "ok", "reviewReasons": [],
  "receiptNumber": null, "receiptImageUrl": "/v1/transactions/ALY-26-0000042/receipt-image"
}
```

**Values nobody has confirmed.** While a receipt needs review because it is `unclear` or has `wrongValues`, both apps get `null` amounts, a `null` type and no categories, and nothing is added up. The database keeps what the photo gave, for the reviewer. A `mixed` receipt was read well, so its values are shown and counted.

### 5.3 Beneficiary App (role `cardholder`)

A cardholder whose card has expired can still activate and use every route below; only the card check and saving refuse the card.

| Method and path | Request | Success | Errors |
|---|---|---|---|
| `POST /auth/activation/check` | `{ idNumber }` (read from the QR code) | `204`, nothing about the person | `422 CARD_NOT_REGISTERED`, `422 CARD_REVOKED`, `422 CARD_INACTIVE`, `403 ACCOUNT_DEACTIVATED`, `400 VALIDATION_ERROR` |
| `POST /auth/activation` | `{ idNumber, consent: true, pin }` | `201 { token, tokenType, expiresAt: null, cardholder }`. The card is checked again, the consent is recorded, the PIN is set and this phone is signed in. | the same |
| `POST /beneficiary/pin` | `{ pin }` | `204`; the PIN is asked again after 7 days | `401 PIN_INVALID` (`details.attemptsRemaining`), `423 PIN_LOCKED` (`details.lockedUntil`, `details.retryAfterSeconds`, `Retry-After`), `400 VALIDATION_ERROR` |
| `GET /beneficiary/profile` | – | `200 { role, cardholder: { idNumberMasked, cardType, displayName, barangay, status, expiryDate, expired, claimedAt, bnpcWeek } }`. `expiryDate` is `YYYY-MM-DD` (Manila date) or `null` (no expiry); `expired` is `true` from the day after `expiryDate`; `claimedAt` is the first activation. | |
| `GET /beneficiary/bnpc-usage` | – | `200 { weekStart, weekEnd, usedCentavos, capCentavos, remainingCentavos, transactionCount }` | |
| `GET /beneficiary/transactions?from&to&discountType&businessType&page&limit` | `discountType`: `twenty`\|`five`\|`mixed`; `businessType` (of the store): `pharmacy`\|`grocery`\|`restaurant`\|`other`; `limit` ≤ 100 (default 20) | `200 { items: [{ id, reference, createdAt, cardType, establishment: { name, branch, businessType }, totalCentavos, discountCentavos, discountType, itemCategories, receiptStatus }], page, limit, total }`. No cashier name. Amounts and type can be `null` (see 5.2). A `discountType` filter leaves those receipts out. | `400 VALIDATION_ERROR` |
| `GET /beneficiary/savings-summary?from&to` | `from`/`to` as for transactions; both optional | `200 { totalDiscountCentavos, transactionCount, withoutAmountCount, byDiscountType: { twenty, five, mixed } }`, each type `{ discountCentavos, transactionCount }` (zeros when none). `withoutAmountCount` receipts wait for review and are in none of the totals. | `400 VALIDATION_ERROR` |
| `GET /beneficiary/establishments?q&businessType&page&limit` | `q`: part of the store name, any case (max 100); `limit` ≤ 100 (default 20) | `200 { items: [{ name, branch, businessType }], page, limit, total }`. Active stores only, sorted by name. Never ids, usernames or hashes. | `400 VALIDATION_ERROR` |
| `POST /beneficiary/devices` | `{ fcmToken }` | `204` (keeps the 5 most recent). Not used yet: push notifications come later. | |
| `GET /announcements?page&limit` | `limit` ≤ 50 (default 20) | `200 { items: [{ id, title, body, targetCardType, barangay, source, createdAt }], page, limit, total }`, only those for the cardholder's card type and barangay | |

Every request with a cardholder token can also get `401 SIGNED_OUT_OTHER_PHONE`, `401 ACCOUNT_DEACTIVATED` or `403 PIN_REQUIRED` (section 4).

### 5.4 Errors used everywhere

| Code | Status | When |
|---|---|---|
| `AUTH_REQUIRED`, `TOKEN_INVALID`, `TOKEN_EXPIRED` | 401 | Missing, bad or old session token |
| `FORBIDDEN` | 403 | Wrong role or another establishment |
| `VALIDATION_ERROR` | 400 | Request fails validation (`details.issues`) |
| `INVALID_JSON` | 400 | Body is not JSON |
| `PAYLOAD_TOO_LARGE` | 413 | JSON body over 100 kb |
| `INVALID_ID` | 400 | Malformed database id |
| `DUPLICATE_KEY` | 409 | Unique index conflict |
| `RATE_LIMITED` | 429 | Too many requests |
| `NOT_FOUND` | 404 | Unknown route |
| `INTERNAL_ERROR` | 500 | Unexpected error (stack logged without request data) |

---

## 6. Establishment App (Flutter) mapping

| Flutter (`alalay-establishment`) | API | Notes |
|---|---|---|
| `AuthRepository.login` | `POST /auth/login` | Always called, also while bypass is on. `token` goes to secure storage; `authMode: "bypass"` marks the session as provisional; `expiresAt` is checked when the app restores a session. |
| `AuthInterceptor` | any `401` | Ends the session only for `AUTH_REQUIRED`, `TOKEN_EXPIRED` and `TOKEN_INVALID`. |
| `CardRegistryRepository.verify` | `GET /cards/verify/:idNumber` | `invalid` + `reason` opens the one "Not valid" screen with a short reason. Connection errors and timeouts are shown as such, not as an invalid card. |
| `TransactionRepository.create` | `POST /transactions` | Sends the raw `idNumber` (in memory only), the cashier's typed name, the values as read and the photo. Nothing is saved without an answer from the server; an unanswered save is kept on the phone and offered again with the same `clientRequestId`. |
| `TransactionRepository.fetchRecent` / `fetchOne` | `GET /transactions`, `GET /transactions/:reference` | Pages of 200 over the last 90 days. Photos load from `receiptImageUrl` with the `Authorization` header. |

The name of the cashier on duty is typed in the app and kept only on that phone; the server gets it with each transaction.

---

## 6b. Beneficiary App (Flutter) mapping

| Flutter (`alalay-beneficiary`) | API | Notes |
|---|---|---|
| `AuthRepository.checkCard` | `POST /auth/activation/check` | Sends only the ID number found in the QR code, never the rest of its text. |
| `AuthRepository.activate` | `POST /auth/activation` | Sent after the consent, with the PIN. The token goes to secure storage. |
| `AuthRepository.enterPin` | `POST /beneficiary/pin` | The PIN is never kept on the phone. |
| `AuthInterceptor` | `401`, `403 PIN_REQUIRED` | Signs out for `AUTH_REQUIRED`, `TOKEN_EXPIRED`, `TOKEN_INVALID`, `SIGNED_OUT_OTHER_PHONE` and `ACCOUNT_DEACTIVATED`, and says why. `PIN_REQUIRED` opens the PIN page. |
| `ProfileRepository` | `GET /beneficiary/profile`, `GET /beneficiary/bnpc-usage` | Masked ID only. The cap and the week come from the server. |
| `TransactionsRepository` | `GET /beneficiary/transactions`, `GET /beneficiary/savings-summary` | Pages of 20 (100 for the search), `from`/`to` as Manila dates. |
| `EstablishmentsRepository` | `GET /beneficiary/establishments` | Pages of 20. |
| `AnnouncementsRepository` | `GET /announcements` | Pages of 20. |

---

## 7. Privacy rules built in

- Invalid card checks are never stored, and the request log redacts card IDs: `/v1/cards/verify/[redacted]`. Query strings and bodies are never logged.
- Passwords and PINs are bcrypt hashes (`BCRYPT_COST`, default 12), never returned. `birthdate` is not used and never returned.
- Activation sends no personal information before the consent is recorded. A card that is refused is not stored or logged.
- Only the barangay is stored, never a full address.
- ID numbers are masked in every response except `GET /cards/verify/:idNumber` (the cashier already holds the card). That answer has only what the cashier needs to confirm the card.
- Error messages never echo submitted values.

---

## 8. Deploy checklist

- [ ] `NODE_ENV=production`
- [ ] `ALLOW_BYPASS_AUTH=false` (the server will not start otherwise)
- [ ] A fresh `JWT_SECRET` for production, never reused from development
- [ ] `TRUST_PROXY=1` when behind a proxy or platform load balancer (Render, Railway, Nginx)
- [ ] `npm run sync-indexes` against the production database (also after updates that add indexes, such as the unique `clientRequestId` index)
- [ ] The PIN length approved by the group (6 digits is a sample), the same in `CARDHOLDER_PIN_LENGTH` and in the app
- [ ] The server and both apps updated together: app versions from before paper v7.2 cannot sign in cardholders or save transactions with this API
- [ ] HTTPS only (terminate TLS at the platform or proxy)
- [ ] Web Portal origin in `CORS_ORIGINS`
- [ ] Atlas Network Access limited to the host's outbound IPs
- [ ] Real establishment accounts created on the Web Portal (bcrypt hashes)
