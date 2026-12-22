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

### 1.3 Sample data password

Set `SEED_ESTABLISHMENT_PASSWORD` (8+ characters) and optionally `SEED_ESTABLISHMENT_PIN` (default `1234`) before seeding.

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
| 12 cardholders | Across QC barangays. `SC-DEMO-0187-2041` active (birthdate 1955-03-14), `SC-DEMO-3310-7781` inactive, `PWD-DEMO-3320-7788` inactive PWD. `SC-DEMO-0000-0000` does not exist (use it to test "not found"). Expiry dates are counted from the day the seed runs (see below). |
| Establishment | "Botika Demo", pharmacy, username `botika.demo`, password from `SEED_ESTABLISHMENT_PASSWORD`, PIN from `SEED_ESTABLISHMENT_PIN` |
| Cashiers | Marisol Santos, Juan Reyes, Ana Cruz |
| 13 transactions | 12 in the last 7 days, including `five` and one `mixed` (needsReview), plus one 45 days ago for the expired card `SC-DEMO-8850-1029`. Only added if the store has none. |
| 3 announcements | SC only; PWD only in Bagong Silangan; everyone |

Sample card expiry (active cards):

| State | Cards |
|---|---|
| Valid, with an expiry date | `SC-DEMO-0187-2041` (3 years), `SC-DEMO-5521-0093` (2 years), `SC-DEMO-7740-2268` (1 year), `PWD-DEMO-1201-3344` (3 years), `PWD-DEMO-4430-9900` (5 years) |
| Valid, no expiry date | `SC-DEMO-4402-1150`, `SC-DEMO-6630-4417`, `PWD-DEMO-2210-5566` |
| Expired | `SC-DEMO-8850-1029` (30 days ago; birthdate 1949-10-21), `PWD-DEMO-5540-2201` (yesterday; birthdate 1993-04-27) |

The seed never updates existing documents. On a database seeded before expiry dates existed, the old sample cards keep no expiry date and only the two expired cards are added. Seed an empty database to get every state above.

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

## 4. Authentication and the temporary bypass

Sessions are JWT (HS256), issuer `alalay-api`, audience `alalay-apps`, expiry `JWT_EXPIRES_IN` (default 12 h). Send `Authorization: Bearer <token>`.

Token payload: `{ sub, role: 'establishment' | 'cardholder', establishmentId?, cardholderId?, bypass? }`.

Login responses: `{ token, tokenType: 'Bearer', expiresAt, authMode: 'bypass' | 'password', establishment }` or `{ ..., user, cardholder }`.

### `ALLOW_BYPASS_AUTH=true` (development only)

Lets both Flutter apps be tested before accounts exist. Only the **login** steps are bypassed; everything after login (cashiers, PIN lockout, card checks, transactions, profile, announcements) uses the real code.

| Endpoint | With bypass on |
|---|---|
| `POST /auth/login` | Any non-empty username and password. Uses the establishment with that username, or creates `DEV <username>` (branch "Development", branch code `DEV-<random>`, pharmacy, unusable password, PIN `BYPASS_DEFAULT_PIN` = `1234`) with one cashier "Dev Cashier". |
| `POST /auth/claim` | Any non-empty `idNumber` and `birthdate`. Uses the existing cardholder; an unknown well-formed ID creates "DEV Cardholder" (barangay "Unassigned"); a malformed ID uses the shared record `SC-DEV0-0000-0001`. Creates and links the user if missing. |
| `POST /auth/beneficiary/login` | Any non-empty `idNumber` and `password`, same cardholder rules. |

The server prints a large warning at start while bypass is on.

**Turning it off:** set `ALLOW_BYPASS_AUTH=false` and restart. Nothing else changes. With `NODE_ENV=production` the server **refuses to start** if bypass is on.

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

`/establishments/:id/*` must be the establishment in the token, otherwise `403 FORBIDDEN`.

| Method and path | Request | Success | Errors |
|---|---|---|---|
| `POST /auth/login` | `{ username, password }` | `200 { token, tokenType, expiresAt, authMode, establishment: { id, name, branch, branchCode, businessType } }` | `401 INVALID_CREDENTIALS`, `401 ACCOUNT_SUSPENDED`, `400 VALIDATION_ERROR`, `429 RATE_LIMITED` |
| `GET /establishments/:id` | – | `200 { establishment }` | `403 FORBIDDEN`, `404 ESTABLISHMENT_NOT_FOUND` |
| `POST /establishments/:id/verify-pin` | `{ pin }` (4–6 digits) | `200 { valid: true, pinToken, expiresAt }` (5 min, scope `cashierEdit`) | `401 PIN_INVALID` (`details.attemptsRemaining`), `423 PIN_LOCKED` (`details.lockedUntil`, `details.retryAfterSeconds`; after 5 wrong tries, 30 s) |
| `GET /establishments/:id/cashiers` | – | `200 { cashiers: [{ id, name }] }` (active, sorted) | |
| `POST /establishments/:id/cashiers` | header `X-Pin-Token`; `{ name }` | `201 { cashier }` | `403 PIN_REQUIRED`/`PIN_TOKEN_INVALID`, `409 DUPLICATE_CASHIER` |
| `PATCH /establishments/:id/cashiers/:cashierId` | header `X-Pin-Token`; `{ name }` | `200 { cashier }` | `404 CASHIER_NOT_FOUND`, `409 DUPLICATE_CASHIER` |
| `DELETE /establishments/:id/cashiers/:cashierId` | header `X-Pin-Token` | `204` (soft delete) | `404 CASHIER_NOT_FOUND` |
| `GET /cards/verify/:idNumber` | – | Always `200`, `Cache-Control: no-store`. Valid: `{ result: 'valid', cardholder: { idNumber, cardType, displayName, barangay, status, expiryDate, currentWeekBnpcDiscountCentavos, bnpcWeeklyCapCentavos } }` (`expiryDate` is `YYYY-MM-DD` or `null`). Invalid: `{ result: 'invalid', reason: 'notFound' \| 'inactive' \| 'expired' \| 'unreadable', maskedId }`, plus `expiryDate` when the reason is `expired`. Checked in that order. **Invalid checks are never stored or logged.** | |
| `GET /cards/:idNumber/bnpc-usage` | – | `200 { maskedId, weekStart, weekEnd, usedCentavos, capCentavos, remainingCentavos, transactionCount }` | `404 CARD_NOT_FOUND`, `422 CARD_EXPIRED` |
| `POST /transactions` | `{ idNumber, cashierName, totalCentavos, discountCentavos, discountType: 'twenty'\|'five'\|'mixed', itemCategories?, cashierCorrected?, receiptStatus?, receiptNumber?, clientRequestId? }` | `201 { transaction, bnpcWeek }`. A repeated `clientRequestId` from the same store: `200` with the saved transaction and the header `Idempotent-Replayed: true`. | `400 VALIDATION_ERROR` (non-integer money, discount > total, `clientRequestId` not a UUID), `422 CARD_NOT_VALID` (inactive or unknown; nothing saved), `422 CARD_EXPIRED` (nothing saved), `422 UNKNOWN_CASHIER`, `409 DUPLICATE_RECEIPT` (only when the check is on) |
| `GET /transactions?from&to&cardType&receiptStatus&q&page&limit` | `from`/`to`: `YYYY-MM-DD` (whole Manila day) or ISO date-time; `limit` ≤ 200 (default 50) | `200 { items: [transaction], page, limit, total }`, newest first | |
| `GET /transactions/:reference` | – | `200 { transaction }` | `404 TRANSACTION_NOT_FOUND` (also for other stores' references) |
| `PUT /transactions/:reference/receipt-image` | multipart field `image`, JPEG or PNG, ≤ 5 MB | `200 { receiptImageUrl: '/v1/transactions/<ref>/receipt-image' }` (replaces an earlier upload) | `409 IMAGES_DISABLED`, `413 FILE_TOO_LARGE`, `415 UNSUPPORTED_IMAGE`, `400 IMAGE_REQUIRED` |
| `GET /transactions/:reference/receipt-image` | establishment or the cardholder | image bytes, `Cache-Control: private, no-store` | `404 TRANSACTION_NOT_FOUND`, `404 IMAGE_NOT_FOUND` |

Server rules on `POST /transactions`:

- **No double saving:** when `clientRequestId` (a UUID, any case) was already used by this store, the saved transaction is returned and nothing else is checked or saved. This runs first, so a retry still succeeds if the card expired or the cashier was removed after the first try. A unique index (store + `clientRequestId`) also stops two copies sent at the same moment. Optional until the Establishment App sends it; without it every request saves.
- The card is checked again; an inactive, unknown or expired card saves nothing. A card is valid through the end of its `expiryDate`, Asia/Manila.
- `cashierName` must be an active cashier of the store (case-insensitive); the stored name is the canonical one.
- `cardType` comes from the cardholder, never from the client.
- `mixed`, or a client `needsReview`, gives `needsReview`. A client cannot downgrade to `ok`.
- A `five` transaction that pushes the cardholder's week past ₱125.00 is **saved** with the flag `overBnpcWeeklyCap`.
- When the card has more than `UNUSUAL_FREQUENCY_MAX_TRANSACTIONS` transactions (new one included, every store) in one `UNUSUAL_FREQUENCY_PERIOD`, the transaction is **saved** with the flag `unusualFrequency`. SAMPLE default: more than 3 in one Manila day; OSCA/PDAO will set the real values. See `DATABASE_SCHEMA.md` §4b.
- Client-sent `flags` and unknown fields are ignored.
- `receiptNumber` is checked and stored only when `ENABLE_DUPLICATE_RECEIPT_CHECK=true`.

Establishment transaction shape:

```json
{
  "id": "…", "reference": "ALY-26-0000042",
  "cardholderIdNumberMasked": "SC-****-****-*041", "cardholderName": "SAMPLE Rosa Dela Cruz",
  "cardType": "sc", "establishmentId": "…", "cashierName": "Marisol Santos",
  "createdAt": "2026-11-25T02:42:00.000Z",
  "totalCentavos": 47000, "discountCentavos": 8393, "discountType": "twenty",
  "itemCategories": ["medicine"], "receiptStatus": "ok", "cashierCorrected": false,
  "flags": [], "receiptNumber": null, "receiptImageUrl": null
}
```

### 5.3 Beneficiary App (role `cardholder` only)

An expired card can still activate, sign in and use every route below; only the card check and saving refuse it.

| Method and path | Request | Success | Errors |
|---|---|---|---|
| `POST /auth/claim` | `{ idNumber, birthdate: 'YYYY-MM-DD', password (8+), consent: true }` | `201 { token, tokenType, expiresAt, authMode, user: { id, role }, cardholder }` | `400 CLAIM_MISMATCH` (wrong ID, wrong birthdate or inactive card: same answer), `409 ALREADY_CLAIMED`, `400 VALIDATION_ERROR` |
| `POST /auth/beneficiary/login` | `{ idNumber, password }` | `200`, same shape | `401 INVALID_CREDENTIALS`, `401 ACCOUNT_DISABLED` |
| `GET /beneficiary/profile` | – | `200 { role, cardholder: { idNumberMasked, cardType, displayName, barangay, status, expiryDate, expired, claimedAt, bnpcWeek } }`. `expiryDate` is `YYYY-MM-DD` (Manila date) or `null` (no expiry); `expired` is `true` from the day after `expiryDate`. Claim and login return the same `cardholder`. | |
| `GET /beneficiary/card-qr` | – | `200 { qrPayload }`, `Cache-Control: no-store`. Text for the holder's own QR code: the ID number unless the registry set another `qrPayload`. | |
| `GET /beneficiary/bnpc-usage` | – | `200 { weekStart, weekEnd, usedCentavos, capCentavos, remainingCentavos, transactionCount }` | |
| `GET /beneficiary/transactions?from&to&discountType&businessType&page&limit` | `discountType`: `twenty`\|`five`\|`mixed`; `businessType` (of the store): `pharmacy`\|`grocery`\|`restaurant`\|`other`; `limit` ≤ 100 (default 20) | `200 { items: [{ id, reference, createdAt, cardType, establishment: { name, branch, businessType }, totalCentavos, discountCentavos, discountType, itemCategories, receiptStatus }], page, limit, total }` (no cashier name, no flags) | `400 VALIDATION_ERROR` |
| `GET /beneficiary/savings-summary?from&to` | `from`/`to` as for transactions; both optional | `200 { totalDiscountCentavos, transactionCount, byDiscountType: { twenty, five, mixed } }`, each type `{ discountCentavos, transactionCount }` (zeros when none). Own transactions only; receipts waiting for review count. | `400 VALIDATION_ERROR` |
| `GET /beneficiary/establishments?q&businessType&page&limit` | `q`: part of the store name, any case (max 100); `limit` ≤ 100 (default 20) | `200 { items: [{ name, branch, businessType }], page, limit, total }`. Active stores only, sorted by name. Never ids, usernames or hashes. | `400 VALIDATION_ERROR` |
| `POST /beneficiary/devices` | `{ fcmToken }` | `204` (keeps the 5 most recent) | |
| `GET /announcements?page&limit` | `limit` ≤ 50 (default 20) | `200 { items: [{ id, title, body, targetCardType, barangay, source, createdAt }], page, limit, total }`, only those for the cardholder's card type and barangay | |

### 5.4 Errors used everywhere

| Code | Status | When |
|---|---|---|
| `AUTH_REQUIRED`, `TOKEN_INVALID`, `TOKEN_EXPIRED` | 401 | Missing or bad session token |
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

| Flutter | API | Notes |
|---|---|---|
| `AuthRepository.login` | `POST /auth/login` | Always called, also while bypass is on. `token` goes to secure storage; `authMode: "bypass"` marks the session as provisional; `expiresAt` is checked when the app restores a session. |
| `AuthInterceptor` | any `401` | Ends the session only for `AUTH_REQUIRED`, `TOKEN_EXPIRED`, `TOKEN_INVALID`. A wrong PIN (`401 PIN_INVALID`) never signs the cashier out. |
| `EstablishmentRepository.verifyPin` | `POST /establishments/:id/verify-pin` | `pinToken` is kept **in memory only** (`pinUnlockProvider`) and sent as `X-Pin-Token`. The server counts wrong tries (`details.attemptsRemaining`); `423` locks for `details.retryAfterSeconds`, mirrored on the device as a countdown. |
| `CashierListRepository` | `GET`/`POST`/`PATCH`/`DELETE /establishments/:id/cashiers[/:cashierId]` | The editor's draft is applied as removals, then renames, then additions. Edits need a connection and a PIN token; the list itself is cached for offline use. `409 DUPLICATE_CASHIER` on duplicate names. |
| `CardRegistryRepository.verify` | `GET /cards/verify/:idNumber` | Reads `result`; `invalid` + `reason` (`notFound`, `inactive`, `unreadable`) maps to the invalid screen. Connection errors and timeouts map to `networkError`. |
| BNPC soft warning | `cardholder.currentWeekBnpcDiscountCentavos` from the card check | Compared with the cap in `AppConfig` before saving. The server also flags `overBnpcWeeklyCap`. |
| `TransactionRepository.create` | `POST /transactions`, then `PUT /transactions/:reference/receipt-image` | Sends the raw `idNumber` (in memory only). The reference comes from the server. If the photo upload fails, the transaction stays saved and the photo is retried on the next history refresh. `409 DUPLICATE_RECEIPT`, `422 CARD_NOT_VALID` and `422 UNKNOWN_CASHIER` are shown on the confirm screen. |
| `TransactionRepository.fetchRecent` / `fetchOne` | `GET /transactions`, `GET /transactions/:reference` | Pages of 200 (`{ items, page, limit, total }`) over the last 90 days. Photos load from `receiptImageUrl` with the `Authorization` header. |

Not offered by the API, so not in the app: same-day correction of a saved transaction.

Offered by the API but not used by the app yet: `clientRequestId` on `POST /transactions`, and the card check reason `expired` (the app currently shows any unknown reason as "No registered card") with `422 CARD_EXPIRED` on save (shown with the server's message).

---

## 6b. Beneficiary App (Flutter) mapping

| Flutter (`alalay-beneficiary`) | API | Notes |
|---|---|---|
| `AuthRepository.claim` | `POST /auth/claim` | First-time activation. `400 CLAIM_MISMATCH` is one message for wrong ID, wrong birthdate or inactive card. |
| `AuthRepository.login` | `POST /auth/beneficiary/login` | Token in secure storage; `expiresAt` checked on app start. Same 401 rule as the Establishment App. |
| `ProfileRepository.profile` | `GET /beneficiary/profile` | Masked ID only. Cached for offline viewing. |
| `ProfileRepository.cardQr` | `GET /beneficiary/card-qr` | `qrPayload` kept in secure storage so the QR shows offline at the counter. Removed on logout. |
| `ProfileRepository.bnpcUsage` | `GET /beneficiary/bnpc-usage` | Cap and week come from the server; the app does not compute usage. |
| `TransactionsRepository` | `GET /beneficiary/transactions` | Pages of 20, `from`/`to` as Manila dates. |
| `AnnouncementsRepository` | `GET /announcements` | Pages of 20. |

Offered by the API but not used by the app yet: `expiryDate` and `expired` in the profile, `GET /beneficiary/savings-summary`, `GET /beneficiary/establishments`, and the `discountType` / `businessType` history filters.

---

## 7. Privacy rules built in

- Invalid card checks are never stored, and the request log redacts card IDs: `/v1/cards/verify/[redacted]`. Query strings and bodies are never logged.
- Passwords and PINs are bcrypt hashes (`BCRYPT_COST`, default 12), never returned. `birthdate` is never returned.
- Only the barangay is stored, never a full address.
- ID numbers are masked in every response except `GET /cards/verify/:idNumber` (the cashier already holds the card) and `GET /beneficiary/card-qr` (the holder's own card, for their QR code).
- Error messages never echo submitted values.

---

## 8. Deploy checklist

- [ ] `NODE_ENV=production`
- [ ] `ALLOW_BYPASS_AUTH=false` (the server will not start otherwise)
- [ ] A fresh `JWT_SECRET` for production, never reused from development
- [ ] `TRUST_PROXY=1` when behind a proxy or platform load balancer (Render, Railway, Nginx)
- [ ] `npm run sync-indexes` against the production database (also after updates that add indexes, such as the unique `clientRequestId` index)
- [ ] `UNUSUAL_FREQUENCY_MAX_TRANSACTIONS` and `UNUSUAL_FREQUENCY_PERIOD` set to the values OSCA/PDAO approve (the defaults are samples)
- [ ] HTTPS only (terminate TLS at the platform or proxy)
- [ ] Web Portal origin in `CORS_ORIGINS`
- [ ] Atlas Network Access limited to the host's outbound IPs
- [ ] Real establishment accounts created on the Web Portal (bcrypt hashes)
