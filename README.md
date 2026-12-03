# Expense Split

A Flutter app for splitting group expenses, synced live across phones, using
**Firebase Cloud Firestore**, a free realtime database.

## Features
- **Realtime sync:** add an expense on one phone and it shows up on every
  other member's phone within about a second.
- **Works offline:** changes are saved locally and sync when you're back online.
- **Mobile number + password login (free):** each number can be registered
  only once. Registering a taken number says so and asks you to sign in.
- **Groups with a 6-letter join code** to invite friends.
- **Members without the app** ("guests") can still be part of splits.
- **Split equally** (pick who's included) or **by exact amounts**.
- **Balances** show who owes what, plus the fewest payments needed to settle up.
  Tap **Mark paid** to record a payment.
- Edit an expense by tapping it. Delete it by swiping left.
- Amounts are stored as whole paise/cents, so there are no rounding errors.

## Why Firestore
The Spark plan is free with no credit card: 1 GiB storage, 50k reads and 20k
writes per day. That's far more than a group-expense app needs. Firestore pushes
changes to listening devices, and FlutterFire supports it officially on
Android, iOS and web.

## Firebase setup (one time, ~10 minutes)

1. **Create a project** at <https://console.firebase.google.com>. Click
   *Add project* and give it any name. Google Analytics is optional.
2. **Enable Email/Password sign-in:** go to *Build → Authentication → Get started →
   Sign-in method → Email/Password → Enable*. The app uses the mobile number
   as the login id. No SMS is sent, so it stays free.
3. **Create the database:** go to *Build → Firestore Database → Create database*,
   pick a location near you (e.g. `asia-south1` Mumbai) and choose
   **production mode**.
4. **Paste the security rules:** in *Firestore → Rules*, replace everything
   with the contents of [`firestore.rules`](firestore.rules) and click
   *Publish*. You can also run `firebase deploy --only firestore:rules`.
5. **Connect the app.** In this folder, run:
   ```powershell
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Pick your project and the platforms you want (android, ios, web). This
   replaces `lib/firebase_options.dart` and adds `google-services.json`.
   If `flutterfire` isn't found, add
   `%LOCALAPPDATA%\Pub\Cache\bin` to your PATH.

## Run

```powershell
flutter pub get
flutter run              # connected Android phone / emulator
flutter run -d chrome    # in the browser
```

**To try multi-device sync**, run it in Chrome and on a phone at the same time.
Create a group on one, tap the share icon to get the code, join on the other,
and add expenses.

## Tests
```powershell
flutter test
```
Covers equal splitting, balances, settle-up suggestions and money parsing.

## Project layout
```
lib/
  main.dart                  Firebase init, anonymous sign-in, routing
  models/group.dart          Group (members, join code, currency)
  models/expense.dart        Expense / payment (amounts in paise)
  logic/balances.dart        net balances, settle-up, equal split
  logic/money.dart           format / parse amounts
  services/repo.dart         all Firestore reads/writes (live streams)
  screens/                   name, groups list, group (tabs), add/edit expense
firestore.rules              security rules: only members can see a group
```

Firestore data:
```
joinCodes/{CODE}                 { groupId }
groups/{groupId}                 { name, currency, joinCode, memberIds[], members{id: name} }
groups/{groupId}/expenses/{id}   { title, amount, paidBy, shares{id: amount}, isSettlement, createdAt }
```

## Good to know
- Anonymous accounts belong to the install. If someone uninstalls the app or
  clears its data, they come back as a new user and have to rejoin with the
  code. Their old entries stay under their old name. To keep accounts across
  devices, add Google or email sign-in later and link it to the anonymous
  account (`linkWithCredential`).
- Android Studio 2024.2+ ships Java 21. Because of that, Gradle is set to 8.7
  and the Android Gradle Plugin to 8.3.2.
