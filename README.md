# ALALAY

Capstone project (National University, Quezon City) for recording Senior Citizen (SC) and PWD discount transactions in Quezon City establishments.

**Proof of concept with synthetic data only.** Do not load real personal data.

| Folder | What it is | Stack |
|---|---|---|
| [`alalay-backend/`](alalay-backend/) | REST API and MongoDB schema shared by the apps and the Web Portal | Node.js 20+, Express 5, Mongoose 9 |
| [`alalay-establishment/`](alalay-establishment/) | Establishment App, used by cashiers to verify cards and record discounts | Flutter (Android, iOS) |

The database contract for all clients, including the React Web Portal, is in [`alalay-backend/DATABASE_SCHEMA.md`](alalay-backend/DATABASE_SCHEMA.md).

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
