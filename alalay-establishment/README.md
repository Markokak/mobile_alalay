# ALALAY Establishment App (`alalay-establishment`)

Flutter app for cashiers at participating establishments. A cashier signs in for the store, picks who is on duty, checks a Senior Citizen or PWD card (QR scan or typed ID number), photographs the receipt, confirms the values read from it, and records the discount. It talks only to the ALALAY API in [`../alalay-backend`](../alalay-backend/).

**Proof of concept with synthetic data only.**

## Requirements

- Flutter 3.47 or newer (Dart 3.13)
- Android: minSdk 24. iOS: 15.0 or newer (needed by ML Kit text recognition)
- A running ALALAY API (see [`../alalay-backend/README.md`](../alalay-backend/README.md))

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

Before a real release, replace the debug signing config and the `com.example.capstone_alalay` application id in `android/app/build.gradle.kts`.

## Test

```bash
flutter analyze
flutter test
```

## Configuration

All business rules and open decisions live in [`lib/core/config/app_config.dart`](lib/core/config/app_config.dart): discount rates, the BNPC weekly cap, the week start, the ID number format, masking, OCR thresholds, PIN rules, and whether receipt photos are kept. Change rules there, not in widgets.

The temporary login bypass is controlled on the server (`ALLOW_BYPASS_AUTH` in the backend `.env`). The app always calls `POST /auth/login`.

## Structure

```
lib/
  core/        config, network (Dio client, errors), router, storage, theme, utils, shared widgets
  features/
    auth/          login and session
    cashier/       cashier on duty, cashier list editor, establishment PIN
    home/          dashboard and weekly chart
    verify/        QR scan, manual ID entry, verification result
    receipt/       receipt photo, on-device OCR, confirm values
    transactions/  save, history, details
    settings/      settings and sign-out
test/          unit tests
```

The endpoints each repository calls are listed in [`../alalay-backend/README.md`](../alalay-backend/README.md#6-establishment-app-flutter-mapping).

## Privacy rules built in

- ID numbers are masked everywhere in the UI (last 3 characters visible). The raw number is held in memory only for the check and the save request.
- Invalid card checks are shown on screen only, never saved or sent anywhere else.
- No request logging, no analytics.
- Only the cardholder's barangay is shown, never an address.
