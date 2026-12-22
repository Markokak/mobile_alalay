# ALALAY Establishment App (`alalay-establishment`)

Flutter app for cashiers at participating establishments. The steps:

1. **Sign in** with the store account (username and password).
2. **Who is on duty?** The cashier chooses their name from the store's list. Names are never typed here.
3. **Home** shows today's count and total discounts (Manila time), a large **Verify card** button, today's transactions and a 7-day chart.
4. **Verify** a Senior Citizen or PWD card: **Scan ID** (QR code) or **Enter ID number**. The `SC-` or `PWD-` prefix gives the card type.
5. **Result**: valid, expired, inactive, not found or unreadable. Only a valid card can continue.
6. **Receipt photo** (camera only), **preview** with Retake, then **Read receipt** (on-device OCR).
7. **Check before saving**: the cashier checks and can correct the purchase amount, the discount, the discount type and the item categories.
8. **Save Transaction**, then **Saved**, with "Verify another card" and "View details".

The **Transactions** tab has two parts: **Receipts** (with the real receipt photos) and **Discount History** (with date, card type and status filters). **Settings** shows the account, the cashier on duty and the establishment. From Settings the cashier can also change the language, change the cashier, open the cashier list (store PIN needed) and log out.

The app talks only to the ALALAY API in [`../alalay-backend`](../alalay-backend/).

**Proof of concept with synthetic data only.**

## Requirements

- Flutter 3.47 or newer (Dart 3.13)
- Android: minSdk 24. iOS: 15.0 or newer (needed by ML Kit text recognition). Portrait only.
- A running ALALAY API (see [`../alalay-backend/README.md`](../alalay-backend/README.md)). It must have the expired-card reason, `clientRequestId` and the `unusualFrequency` flag.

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

Sample login after `npm run seed` in the backend: username `botika.demo`, password from `SEED_ESTABLISHMENT_PASSWORD`, establishment PIN from `SEED_ESTABLISHMENT_PIN`.

## Build

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://<your-api-host>/v1
```

Before a real release:

- Replace the debug signing config and the `com.example.capstone_alalay` application id in `android/app/build.gradle.kts`.
- Have a fluent speaker check the Filipino text. See [`lib/l10n/FILIPINO_REVIEW.md`](lib/l10n/FILIPINO_REVIEW.md).

## Recording a discount: rules

- **The values come from the receipt before saving** (FR-23, FR-24). The cashier never types the amount first.
- **Camera only.** The cashier takes the photo at the counter, so there is no gallery.
- **Purchase amount** (`totalCentavos`) is the amount **before** the discount: the subtotal, or "Total Sales". When the receipt prints none, the app uses the amount due plus the discount and asks the cashier to check it. The amount paid is not shown, because with the VAT exemption it is not the purchase amount minus the discount.
- **The discount type comes from the receipt:** 20%, 5% (BNPC) or both. The app never assumes 20%.
- **Item categories** come from item keywords on the receipt (medicine, BNPC, food). When no keyword matches, the app suggests a category from the store's business type. The cashier can change it.
- **Unclear photo:** the cashier is asked for one retake. If the second photo is also unclear, the cashier types the values (purchase amount, discount and discount type are required). The record is then saved with `receiptStatus: "needsReview"`, with the photo attached.
- **Saved for review:** when the cashier typed the values, when the receipt mixes 5% and 20%, or when it shows more than one 20% line. The server can raise the status, never lower it.
- **Flags** (`overBnpcWeeklyCap`, `unusualFrequency`) are shown as information and never block saving.
- **No double saving:** each receipt gets one `clientRequestId` (a UUID). Tapping Save again after a lost connection sends the same id, and the server returns the record it already saved.
- **Unconfirmed save:** a save that got no answer is kept on the phone with its `clientRequestId`, also after the app is closed or the store signs out. When the same card is checked again, the cashier first finishes that save (same id, so one record) or removes it when the sale was cancelled. Nothing is sent in the background. The server sets the date when it receives the save, so a save finished on a later day gets that day's date.
- **The photo is saved with the record.** It is uploaded right after the save. If the upload fails, the photo is kept on the phone and uploaded on the next history refresh. Whether photos are kept is `AppConfig.storeReceiptImage`.
- **Card numbers are masked** on results, history and details. Only while typing an ID can the cashier see the full number.

## Languages

All screen text is in `lib/l10n/app_en.arb` (English, the template) and `lib/l10n/app_fil.arb` (Filipino). Screens read it with `context.l10n`. Words for API values (card type, discount type, store type, flags, errors) are in `lib/l10n/l10n.dart`. The choice is saved on the phone. A first start uses Filipino when the phone is set to Filipino, otherwise English.

After changing an `.arb` file, regenerate the Dart code (the generated files are committed):

```bash
flutter gen-l10n
```

Every Filipino string still needs a check by a fluent speaker. [`lib/l10n/FILIPINO_REVIEW.md`](lib/l10n/FILIPINO_REVIEW.md) lists the word choices and the strings to check first.

## Fonts, logo and app icon

- **Fonts:** Lexend for headings, buttons and important values; Atkinson Hyperlegible for normal text. Both are bundled in `assets/fonts/` so they work offline (SIL Open Font License, `OFL.txt` in each folder).
- **Logo:** `assets/logo/*.svg` are unchanged copies of `design/logo/`, shown only through `AlalayLogo` and `AlalayHeaderLogo` (`lib/core/widgets/alalay_logo.dart`), never stretched or recolored.
- **App icon:** `icon_establishment.png`, with the adaptive foreground `icon_establishment_foreground.png` on #0038A8 and `icon_monochrome.png` (copies in `assets/branding/`, not bundled in the app). The blue background tells it apart from the Beneficiary App's white icon. `flutter_launcher_icons` cannot be a dev dependency next to `flutter_svg`, so run it as a global tool:

  ```bash
  dart pub global activate flutter_launcher_icons 0.14.4
  dart pub global run flutter_launcher_icons
  ```

- **Splash:** the foreground symbol on #0038A8, Android 12 included:

  ```bash
  dart run flutter_native_splash:create
  ```

After running either tool, check `git diff` before committing. In this project:

- `flutter_native_splash` removed `android:screenOrientation="portrait"` from `android/app/src/main/AndroidManifest.xml` and re-indented the manifest and `ios/Runner/Info.plist`;
- `flutter_launcher_icons` changed `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES` to `= AppIcon` in `ios/Runner.xcodeproj/project.pbxproj`.

Both were undone by hand. Only the `UIStatusBarHidden` key was added to `Info.plist`. The photo library permission text was removed, because the app no longer opens the gallery.

## Test

```bash
flutter analyze
flutter test
```

`flutter test` runs:

- **unit tests:** receipt reading (purchase amount, amount due, discounts, BIR format), discount rules, item categories, history filters (Manila days), Manila time, the `clientRequestId` UUID, the verification flow state, the request body of `POST /transactions`, the photo upload (real files), the unconfirmed save (kept, finished, removed, never with the ID number), ID masking, money, PIN lockout, and the language files (same messages and placeholders, counts that show the number, no demo or out-of-scope wording);
- **screen tests** that run the whole app against a fake backend (`test/helpers/test_app.dart`): sign in in two steps, Home, Verify (tabs, masked results, expired, inactive, not found, unreadable QR, no connection), recording a discount (the new order, both unclear-photo cases, mixed receipts, flags, saving again after a lost answer, finishing or removing an unconfirmed save, camera turned off), Transactions, details and the digital receipt, and Settings (language, PIN, change cashier, log out);
- **a sweep of every main screen**, in English and Filipino, on a 360 dp wide phone at the largest text the app allows (2.0). It fails when anything overflows, when text is below 14, or when the scrolling area gets too small. At normal size it also checks that every tap target is at least 48 x 48 and has a label.

The tests load the bundled fonts, so text is as wide as on a phone. For a harsher run, keep the test font, which draws every letter 1 em wide:

```bash
flutter test --dart-define=WIDE_TEST_FONT=true test/widgets/large_text_test.dart
```

The QR format the scanner accepts is checked against the Beneficiary App's QR code in `../alalay-beneficiary/tool/qr_interop`:

```bash
cd ../alalay-beneficiary/tool/qr_interop
flutter test
```

## Configuration

All business rules and open decisions live in [`lib/core/config/app_config.dart`](lib/core/config/app_config.dart): discount rates, the BNPC weekly cap, the week start, the ID number format, masking, OCR thresholds, photo attempts, PIN rules, the largest text size, and whether receipt photos are kept. Change rules there, not in widgets.

The temporary login bypass is controlled on the server (`ALLOW_BYPASS_AUTH` in the backend `.env`). The app always calls `POST /auth/login`.

## Structure

```
lib/
  core/        config, network (Dio client, errors), router, storage, theme, utils, shared widgets
  features/
    auth/          sign in and session
    cashier/       cashier on duty, cashier list editor, establishment PIN
    home/          today's count and total, today's transactions, 7-day chart
    verify/        QR scan, typed ID number, verification result, flow state
    receipt/       receipt photo, preview, on-device OCR, check before saving, saved
    transactions/  save, Receipts and Discount History, details, digital receipt
    settings/      account, language, privacy, log out
  l10n/        English and Filipino text
test/
  helpers/     fake backend, camera, OCR and scanner; sample data
  widgets/     screen tests and the large-text sweep
```

The endpoints each repository calls are listed in [`../alalay-backend/README.md`](../alalay-backend/README.md#6-establishment-app-flutter-mapping).

## Privacy rules built in

- ID numbers are masked everywhere in the UI (last 3 characters visible). The raw number is held in memory only for the check and the save request.
- An unconfirmed save is stored without the ID number. It has a keyed fingerprint (HMAC-SHA256) that only tells whether a checked card is the same card; the key stays in the platform keystore.
- Invalid card checks are shown on screen only, never saved or sent anywhere else.
- Receipts are read on the phone. The API serves receipt photos only to a signed-in store or cardholder, with `Cache-Control: private, no-store`.
- No request logging, no analytics.
- Only the cardholder's barangay is shown, never an address.
