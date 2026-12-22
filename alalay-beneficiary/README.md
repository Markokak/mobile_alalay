# ALALAY Card, the Beneficiary App (`alalay-beneficiary`)

This is a Flutter app for Senior Citizens and PWDs. One app serves both. The badge, the accent color and the discount-rule text follow the card type the server returns.

With the app, a cardholder can:

- activate their card once,
- sign in,
- show a digital ID with a QR code for the cashier to scan,
- see how much of this week's BNPC discount is used,
- browse their discount history,
- read announcements.

The app talks only to the ALALAY API in [`../alalay-backend`](../alalay-backend/).

**This is a proof of concept with synthetic data only.**

## Requirements

- Flutter 3.47 or newer (Dart 3.13).
- Android: minSdk 24. iOS: 15.0 or newer. The app runs in portrait only.
- A running ALALAY API (see [`../alalay-backend/README.md`](../alalay-backend/README.md)).

## Run

```bash
flutter pub get
```

The API address is set at build time with `--dart-define=API_BASE_URL=...`:

| Device | Command |
|---|---|
| Android emulator | `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/v1` |
| Physical phone (same Wi-Fi) | `flutter run --dart-define=API_BASE_URL=http://<your-computer-LAN-IP>:3000/v1` |
| iOS simulator | `flutter run --dart-define=API_BASE_URL=http://localhost:3000/v1` |

Plain `http://` works only in Android **debug** builds (`android/app/src/debug/AndroidManifest.xml`). On iOS, `NSAllowsLocalNetworking` allows `localhost` and local-network addresses. Release builds need an HTTPS API.

### Sample cards

These cards exist after `npm run seed` in the backend. All data is synthetic. Activate a card with **Activate my card**:

| ID number | Birthdate | Type |
|---|---|---|
| `SC-DEMO-0187-2041` | 1955-03-14 | Senior Citizen, has sample transactions |
| `SC-DEMO-4402-1150` | 1958-11-23 | Senior Citizen |
| `PWD-DEMO-2210-5566` | 1985-02-14 | PWD |

A card can be activated only once. To activate it again, re-seed a fresh database.

## Build

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://<your-api-host>/v1
```

Before a real release:

- Replace the debug signing config and the `com.example.alalay_beneficiary` application id in `android/app/build.gradle.kts`.
- Review the privacy notice text in `lib/features/auth/presentation/privacy_notice_screen.dart`. It is a draft.

## Test

```bash
flutter analyze
flutter test
```

`flutter test` runs the unit tests: models, ID masking, Manila week math and repositories (against a fake HTTP adapter). The contract tests in `test/contract/` are skipped unless you point them at a backend.

### Contract test against a real backend

This test claims seeded cards. Run it right after a fresh `npm run seed`:

```bash
flutter test test/contract \
  --dart-define=CONTRACT_API_BASE_URL=http://127.0.0.1:3000/v1 \
  --dart-define=CONTRACT_ESTABLISHMENT_PASSWORD=<SEED_ESTABLISHMENT_PASSWORD from the backend .env>
```

It covers:

- claim, including `CLAIM_MISMATCH` and `ALREADY_CLAIMED`,
- login,
- profile, `bnpc-usage`, transactions (paging and the date filter), announcements and `card-qr`,
- sign-out on an expired or invalid session,
- a check that the QR text is accepted by the cashier's `/cards/verify`.

### QR check with the Establishment App

`tool/qr_interop/` is a separate test-only package. It draws this app's QR code, decodes the picture with a QR decoder (zxing2), and passes the text through the Establishment App's own QR parser. It is kept out of the app's pubspec so the cashier app's camera and OCR plugins never end up in this app's builds.

```bash
cd tool/qr_interop
flutter pub get
flutter test
```

## Configuration

Business values live in [`lib/core/config/app_config.dart`](lib/core/config/app_config.dart):

- the API address and timeouts,
- the ID number format and masking,
- Manila time and the week start,
- the fallback BNPC cap (the server's value is used when it is available),
- the discount-rule text for each card type,
- the password length,
- page sizes,
- whether the Home screen raises the brightness.

The full-screen QR always uses maximum brightness.

## Structure

```
lib/
  core/        config, network (Dio client, errors, cache), router, storage, theme, utils, shared widgets
  features/
    auth/           activate card (claim), sign in, privacy notice, session
    profile/        Home: digital ID, QR code, BNPC week, discount rules; full-screen QR
    transactions/   history with date filter, details
    announcements/  list and details
    account/        card details and sign-out
test/          unit tests; test/contract/ for the live-backend test
tool/qr_interop/  QR check against the Establishment App parser
```

The endpoints each repository calls are listed in [`../alalay-backend/README.md`](../alalay-backend/README.md#6b-beneficiary-app-flutter-mapping).

## How it behaves

- **Session:** the JWT is kept in secure storage. An expired session is cleared when the app starts. The app signs out only when the server says the session ended (`AUTH_REQUIRED`, `TOKEN_EXPIRED`, `TOKEN_INVALID`). There is no refresh token, so the holder signs in again when the session expires.
- **Offline:** the profile, the BNPC week and the first history and announcement pages are cached. When a refresh fails, the app shows the saved copy with the time it was saved. The QR text is kept in secure storage, so the card can be shown without a connection once it has been loaded online.
- **Not built:** push notifications (the backend's `/beneficiary/devices` is ready for them), NFC, and analytics.

## Privacy rules built in

- ID numbers are always masked in the UI. The raw number appears only inside the QR code, which the cashier scans. It is read from `GET /beneficiary/card-qr` and kept in secure storage.
- The app does not store or show an address, only the barangay. It does not handle birthdates except for the one-time card activation request.
- The app has no request logging and no analytics.
- Signing out deletes the token, the cached QR text and all cached data.
