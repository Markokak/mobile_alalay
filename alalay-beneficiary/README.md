# ALALAY Card, the Beneficiary App (`alalay-beneficiary`)

This is a Flutter app for Senior Citizens and PWDs. One app serves both. The badge, the accent color and the discount-rule text follow the card type the server returns.

With the app, a cardholder can:

- activate their card once,
- sign in, optionally keeping the ID number on the phone ("Remember my ID number"),
- see on Home: the card status, the total discounts received, the latest 3 discounts and announcements, and this week's BNPC balance,
- show a digital card (number masked) with a QR code for the cashier to scan, also full screen,
- browse their discount history with search and filters (date, store, discount type, store type), and open a digital receipt for each purchase,
- read announcements,
- see the participating stores,
- change the language (English or Filipino), the text size and high contrast in Settings.

The four tabs are Home, My Card, History and Profile.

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

These cards exist after `npm run seed` in the backend. All data is synthetic. Activate a card with **Activate your Account** on the login screen:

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
- Review the privacy notice text (the `privacy...` messages in `lib/l10n/app_en.arb` and `app_fil.arb`). It is a draft.
- Have a fluent speaker check the Filipino text. See [`lib/l10n/FILIPINO_REVIEW.md`](lib/l10n/FILIPINO_REVIEW.md).

## Languages

All screen text is in `lib/l10n/app_en.arb` (English, the template) and `lib/l10n/app_fil.arb` (Filipino). Screens read it with `context.l10n`. Words for API values (card type, office, discount type, store type, errors) are in `lib/l10n/l10n.dart`.

After changing an `.arb` file, regenerate the Dart code:

```bash
flutter gen-l10n
```

The generated `lib/l10n/app_localizations*.dart` files are committed. A first start uses Filipino when the phone is set to Filipino, otherwise English. The holder can change it in Settings.

## Fonts, logo and app icon

- **Font:** Montserrat, bundled in `assets/fonts/montserrat/` so it works offline (licence: `OFL.txt` there).
- **Logo:** `assets/logo/*.svg` are unchanged copies of `design/logo/`. Show them only through `AlalayLogo` and `AlalayHeaderLogo` (`lib/core/widgets/alalay_logo.dart`), which never stretch or recolor them. The one allowed recolor is the wordmark in white in the top bar.
- **App icon:** made from `assets/branding/` (copies of the design PNGs, not bundled in the app). `flutter_launcher_icons` cannot be a dev dependency next to `flutter_svg`, so run it as a global tool:

  ```bash
  dart pub global activate flutter_launcher_icons 0.14.4
  dart pub global run flutter_launcher_icons
  ```

- **Splash:** the white symbol on #0038A8, Android 12 included:

  ```bash
  dart run flutter_native_splash:create
  ```

After running either tool, check `git diff` before committing. In this project:

- `flutter_native_splash` removed `android:screenOrientation="portrait"` from `android/app/src/main/AndroidManifest.xml` and re-indented the manifest and `ios/Runner/Info.plist`;
- `flutter_launcher_icons` changed `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES` to `= AppIcon` in `ios/Runner.xcodeproj/project.pbxproj`.

Both were undone by hand. Only the `UIStatusBarHidden` key was kept in `Info.plist`.

## Test

```bash
flutter analyze
flutter test
```

`flutter test` runs:

- unit tests: models (card expiry and state, savings summary, stores, settings), ID masking, Manila time, repositories against a fake HTTP adapter (filters, totals, stores, Remember me), History search and filters, settings, the text scaler, and the language files (same messages and placeholders in both);
- screen tests that run the whole app against a fake backend: Home, My Card, History (filters, search, details, receipt), and every screen at 360 dp wide, scrolled to the end, with standard text and with the largest text (phone at 2.0 times the "Largest" setting, capped at 2.0), in standard colors, in high contrast and in Filipino.

The test font draws every letter as a full square, wider than Montserrat, so a screen that fits in the tests also fits on a phone. The contract tests in `test/contract/` are skipped unless you point them at a backend.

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
- the ID number format, the example in the hint (`idNumberExample`) and masking,
- Manila time and the week start,
- the fallback BNPC cap (the server's value is used when it is available),
- the password length,
- whether the My Card tab raises the brightness (`boostBrightnessOnCardTab`, off) and the full-screen QR brightness (`qrBrightness`),
- the text size factors (`textSizeLargeFactor`, `textSizeLargestFactor`), the cap on the combined text scale (`maxTextScale`) and on the tab labels (`maxNavLabelTextScale`),
- page sizes, the number of recent items on Home (`homeRecentCount`), the History search limits (`historySearchPageSize`, `historySearchMaxItems`), the search delay (`searchDebounce`) and the first year in the History date picker (`historyFirstYear`).

Screen text, including the discount-rule text, is in the language files, not in `AppConfig`.

The full-screen QR always uses maximum brightness.

## Structure

```
lib/
  core/        config, network (Dio client, errors, cache), router, storage, theme, utils, shared widgets
  features/
    auth/           activate card (claim), sign in, Remember me, privacy notice, session
    profile/        Home, My Card (digital card, QR code, discount rules), full-screen QR, Profile
    transactions/   History (total, search, filters), details, digital receipt
    announcements/  list and details
    establishments/ participating stores
    settings/       language, text size, high contrast, help, about, log out
  l10n/        English and Filipino text (.arb) and the generated Dart code
test/          unit and screen tests; test/contract/ for the live-backend test
tool/qr_interop/  QR check against the Establishment App parser
```

The endpoints each repository calls are listed in [`../alalay-backend/README.md`](../alalay-backend/README.md#6b-beneficiary-app-flutter-mapping).

## How it behaves

- **Session:** the JWT is kept in secure storage. An expired session is cleared when the app starts. The app signs out only when the server says the session ended (`AUTH_REQUIRED`, `TOKEN_EXPIRED`, `TOKEN_INVALID`). There is no refresh token, so the holder signs in again when the session expires.
- **Offline:** the profile, the BNPC week, the all-time savings total, the latest discounts and announcements, and the first pages of history, announcements and stores are cached. When a refresh fails, the app shows the saved copy with the time it was saved. The QR text is kept in secure storage, so the card can be shown without a connection once it has been loaded online.
- **History filters:** dates, discount type and store type are sent to the server. The API has no text search or store filter, so search (store name, branch, reference number) and the store filter run on the phone over the whole history, loaded 100 at a time up to 1,000 purchases. The total comes from `GET /beneficiary/savings-summary`, which counts dates only; the card says so when other filters are on.
- **Retries:** the API client retries failed reads, and every screen has a "Try again" button, so Riverpod's own automatic retry is turned off (`ProviderScope(retry: ...)` in `main.dart`).
- **Settings:** language, text size and high contrast are saved on the phone and stay after logout.
- **Not built:** push notifications (the backend's `/beneficiary/devices` is ready for them), NFC, analytics, editing contact details and changing the password (no API for either yet).

## Privacy rules built in

- ID numbers are always masked in the UI. The raw number appears only inside the QR code, which the cashier scans. It is read from `GET /beneficiary/card-qr` and kept in secure storage.
- The app does not store or show an address, only the barangay. It does not handle birthdates except for the one-time card activation request.
- "Remember my ID number" keeps only the ID number, in secure storage, and shows it masked. The password is never stored.
- The app has no request logging and no analytics.
- Signing out deletes the token, the cached QR text and all cached data. The remembered ID number (if the holder chose it) and the settings stay.
