# ALALAY Card, the Beneficiary App (`alalay-beneficiary`)

This is a Flutter app for Senior Citizens and PWDs. One app serves both. The badge and the accent color follow the card type the server returns.

With the app, a cardholder can:

- activate the account once, in three steps: scan the QR code on the printed card, accept the privacy notice, make a 6-digit PIN,
- stay signed in on one phone; the app asks for the PIN once every 7 days,
- see on Home: the card status, the total discounts received, the latest 3 discounts and announcements, and this week's BNPC balance,
- see on My Card the card status, the expiry date and the masked ID number,
- browse their discount history with search and filters (date, store, discount type, store type), and open a digital receipt for each purchase,
- read announcements,
- see the participating stores,
- change the language (English or Filipino), the text size and high contrast in Settings.

The app does not show a QR code: stores scan the printed card.

The four tabs are Home, My Card, History and Profile.

The app talks only to the ALALAY API in [`../alalay-backend`](../alalay-backend/).

**This is a proof of concept with synthetic data only.**

## Requirements

- Flutter 3.47 or newer (Dart 3.13).
- Android: minSdk 24. iOS: 15.0 or newer. The app runs in portrait only.
- A running ALALAY API (see [`../alalay-backend/README.md`](../alalay-backend/README.md)). The app and the API must be the same version (see [`../WEB_DEV_CHANGES.md`](../WEB_DEV_CHANGES.md)).
- A camera: the app is activated by scanning a card, and the ID number cannot be typed. Use a real phone, or an Android emulator with the computer's webcam as its back camera.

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

For a frontend-only walkthrough without the API or database, run:

```bash
flutter run --dart-define=ALALAY_DEMO_MODE=true
```

Demo mode adds a username/password sign-in on the start screen; any non-empty
values work and the app uses synthetic sample data. Card activation also uses
sample data. The normal API-backed flow remains the default when the define is
omitted.

Plain `http://` works only in Android **debug** builds (`android/app/src/debug/AndroidManifest.xml`). On iOS, `NSAllowsLocalNetworking` allows `localhost` and local-network addresses. Release builds need an HTTPS API.

### Sample cards

These cards exist after `npm run seed` in the backend. All data is synthetic.

| Card | What happens |
|---|---|
| `SC-DEMO-0187-2041` | Senior Citizen, can activate, has sample transactions |
| `SC-DEMO-7740-2268` | Senior Citizen, can activate, has a purchase under review without amounts |
| `PWD-DEMO-2210-5566` | PWD, can activate, no expiry date |
| `SC-DEMO-8850-1029` | Expired: can activate and sees "Your card has expired" |
| `SC-DEMO-3310-7781` | Inactive: refused |
| `SC-DEMO-9960-5512` | Revoked: refused |
| `SC-DEMO-0000-0000` | Not registered: refused |

Make their QR codes, then print them or open one on another screen and scan it:

```bash
cd tool/mock_card_qr
flutter pub get
flutter test
```

The pictures are saved in `tool/mock_card_qr/build/mock_cards` (not in git), one per card. For other cards, add `--dart-define=IDS=SC-DEMO-0187-2041,PWD-DEMO-2210-5566`. The tool reads each picture back with a QR decoder and checks it with the code of both apps.

A card can be activated again at any time. The phone used before is then signed out.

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

- unit tests: models (card expiry and state, savings summary, stores, settings, the PIN date, the ID number in a QR code), ID masking, Manila time, repositories against a fake HTTP adapter (activation, what stays on the phone, signing out, filters, totals, stores), History search and filters, settings, the text scaler, and the language files (same messages and placeholders in both);
- activation tests that run the whole app with a fake backend and a fake camera: what is sent before the consent, every card that is refused, the camera not allowed, the PIN (new, wrong, locked, forgotten, due after 7 days), a second phone and a deactivated account;
- screen tests: Home, My Card, History (filters, search, details, receipt), and every screen at 360 dp wide, scrolled to the end, with standard text and with the largest text (phone at 2.0 times the "Largest" setting, capped at 2.0), in standard colors, in high contrast and in Filipino.

The test font draws every letter as a full square, wider than Montserrat, so a screen that fits in the tests also fits on a phone. The contract tests in `test/contract/` are skipped unless you point them at a backend.

### Contract test against a real backend

Start the backend on a **local test database** with `npm run seed` and `npm run dev`, then:

```bash
flutter test test/contract --dart-define=CONTRACT_API_BASE_URL=http://127.0.0.1:3000/v1
```

It covers activation (also the refused cards), the PIN, the profile, `bnpc-usage`, transactions (paging and the date filter), announcements, and the sign-out when the card is activated on another phone. It activates `SC-DEMO-0187-2041` and `PWD-DEMO-2210-5566`, so a phone that uses one of them is signed out.

## Configuration

Business values live in [`lib/core/config/app_config.dart`](lib/core/config/app_config.dart):

- the API address and timeouts,
- the ID number in the QR code (`idNumberInQrCode`) and masking,
- Manila time,
- the PIN: its length (`pinLength`, a SAMPLE value that must match the server) and how often it is asked (`pinValidDays`),
- the text size factors (`textSizeLargeFactor`, `textSizeLargestFactor`), the cap on the combined text scale (`maxTextScale`) and on the tab labels (`maxNavLabelTextScale`),
- page sizes, the number of recent items on Home (`homeRecentCount`), the History search limits (`historySearchPageSize`, `historySearchMaxItems`), the search delay (`searchDebounce`) and the first year in the History date picker (`historyFirstYear`).

Screen text is in the language files, not in `AppConfig`. The weekly BNPC limit comes from the server.

## Structure

```
lib/
  core/        config, network (Dio client, errors, cache), router, storage, theme, utils, shared widgets
  features/
    auth/           activation (scan, consent, PIN), PIN every 7 days, privacy notice, session
    profile/        Home, My Card (status, expiry, masked ID number), Profile
    transactions/   History (total, search, filters), details, digital receipt
    announcements/  list and details
    establishments/ participating stores
    settings/       language, text size, high contrast, help, about, log out
  l10n/        English and Filipino text (.arb) and the generated Dart code
test/          unit and screen tests; test/contract/ for the live-backend test
tool/mock_card_qr/  makes the QR codes for the printed mock cards
```

The endpoints each repository calls are listed in [`../alalay-backend/README.md`](../alalay-backend/README.md#6b-beneficiary-app-flutter-mapping).

## How it behaves

- **Activation:** nothing about the person is shown or received before the consent is recorded. The app sends only the ID number from the QR code, never the rest of its text. The rules for who can activate are on the server, in one place (`alalay-backend/src/services/activationCheck.js`).
- **Session:** the token is kept in secure storage and has no end date. The app signs out when the server says so, and the start page explains why: activated on another phone, deactivated by the office, or another reason.
- **PIN:** asked once every 7 days, when the app opens or comes back. The server checks it, so this page needs internet. 5 wrong tries lock it for 15 minutes. A forgotten PIN is replaced by activating again with the card. To show this in a demo, move the phone's date 8 days forward.
- **Update from the version with a password:** the old session is removed once, and the cardholder scans the card.
- **Offline:** the profile, the BNPC week, the all-time savings total, the latest discounts and announcements, and the first pages of history, announcements and stores are cached. When a refresh fails, the app shows the saved copy with the time it was saved.
- **History filters:** dates, discount type and store type are sent to the server. The API has no text search or store filter, so search (store name, branch, reference number) and the store filter run on the phone over the whole history, loaded 100 at a time up to 1,000 purchases. The total comes from `GET /beneficiary/savings-summary`, which counts dates only; the card says so when other filters are on.
- **Retries:** the API client retries failed reads, and every screen has a "Try again" button, so Riverpod's own automatic retry is turned off (`ProviderScope(retry: ...)` in `main.dart`).
- **Settings:** language, text size and high contrast are saved on the phone and stay after logout.
- **Not built:** push notifications (the backend's `/beneficiary/devices` is ready for them), Google Analytics, and editing contact details (no API yet).

## Privacy rules built in

- ID numbers are always masked in the UI. The full number is only in memory while the card is being activated, and is never kept on the phone.
- The app does not store or show an address, only the barangay. It does not ask for a birthdate.
- The PIN is never kept on the phone.
- The app has no request logging and no analytics.
- Signing out deletes the token and all cached data. The settings stay.
