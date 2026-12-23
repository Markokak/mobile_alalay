# ALALAY

Capstone project (National University, Quezon City) for recording Senior Citizen (SC) and PWD discount transactions in Quezon City establishments.

**Proof of concept with synthetic data only.** Do not load real personal data.

| Folder | What it is | Stack |
|---|---|---|
| [`alalay-backend/`](alalay-backend/) | REST API and MongoDB schema shared by the apps and the Web Portal | Node.js 20+, Express 5, Mongoose 9 |
| [`alalay-establishment/`](alalay-establishment/) | Establishment App, used by cashiers to verify cards and record discounts | Flutter (Android, iOS) |
| [`alalay-beneficiary/`](alalay-beneficiary/) | Beneficiary App ("ALALAY Card") for Senior Citizens and PWDs: card status, discount history and savings, announcements, participating stores | Flutter (Android, iOS) |

The database contract for all clients, including the React Web Portal, is in [`alalay-backend/DATABASE_SCHEMA.md`](alalay-backend/DATABASE_SCHEMA.md). What changed for the paper v7.2 is in [`WEB_DEV_CHANGES.md`](WEB_DEV_CHANGES.md).

## Run locally

**1. Backend**

```bash
cd alalay-backend
npm install
cp .env.example .env    # Windows PowerShell: Copy-Item .env.example .env
# fill in MONGODB_URI, JWT_SECRET, SEED_ESTABLISHMENT_PASSWORD
npm run seed            # sample data, safe to run again
npm run dev             # http://localhost:3000/v1
npm test
```

Details: [`alalay-backend/README.md`](alalay-backend/README.md).

**2. Establishment App**

```bash
cd alalay-establishment
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/v1   # Android emulator
flutter test
```

Details, including physical phones and iOS: [`alalay-establishment/README.md`](alalay-establishment/README.md).

Sample store login after seeding: username `botika.demo`, with the password you set in `SEED_ESTABLISHMENT_PASSWORD`.

**3. Beneficiary App**

```bash
cd alalay-beneficiary
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/v1   # Android emulator
flutter test
```

The app is activated by scanning the QR code on a printed card. Make the QR codes of the sample cards first, then print them or open one on another screen:

```bash
cd alalay-beneficiary/tool/mock_card_qr
flutter test            # pictures in build/mock_cards, one per card
```

In the app, tap **Scan my card**, scan the code of `SC-DEMO-0187-2041`, accept the privacy notice and make a 6-digit PIN. The same codes work in the Establishment App. Details: [`alalay-beneficiary/README.md`](alalay-beneficiary/README.md).

## Test logins

**Establishment App**
- Username: `botika.demo`
- Password: the `SEED_ESTABLISHMENT_PASSWORD` in `alalay-backend/.env`

**Beneficiary App**
- No username or password: scan the QR code of `SC-DEMO-0187-2041` (or `SC-DEMO-4402-1150`, `PWD-DEMO-2210-5566`)
- PIN: the 6 numbers you choose when you activate. The app asks for them again after 7 days
