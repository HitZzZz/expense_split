<p align="center">
  <img src="assets/icon/icon.png" width="120" alt="Hisaab logo" />
</p>

<h1 align="center">Hisaab</h1>

<p align="center">
  Split bills with friends. Every phone in the group stays in sync, in real time.<br/>
  Built with <b>Flutter</b> and <b>Firebase Cloud Firestore</b> on the free plan.
</p>

---

## Contents
- [Features](#features)
- [Screens](#screens)
- [Tech stack](#tech-stack)
- [Getting started](#getting-started)
- [Firebase setup](#firebase-setup-one-time)
- [AdMob setup](#admob-setup)
- [Project layout](#project-layout)
- [Data model and security](#data-model-and-security)
- [Progress log](#progress-log)
- [Known limitations](#known-limitations)
- [Ideas for next steps](#ideas-for-next-steps)

## Features

**Accounts**
- **Sign in with Google** in one tap. There are no passwords to remember,
  and it's free on Firebase's Spark plan.
- One Hisaab account per Google account. Your name comes from Google and can
  be changed in Account → Edit name.
- Works on any device; sign in with the same Google account to get your
  groups back.

**Groups**
- Create a group (trip, flat, dinner…) and pick a currency: ₹, $, € or £.
- Invite friends with a **6-letter join code**, or copy a ready-made invite
  message for WhatsApp/SMS.
- **Add a Hisaab user by their Gmail address.**
- Add people who don't use the app as **guests**, so they can still be part
  of splits.

**Expenses**
- Split **equally** between selected people, or by **exact amounts**.
- **Categories** with icons (Food, Groceries, Travel, Stay, Home, Shopping,
  Fun, Other). The category is guessed from the description, e.g. "Uber" → Travel.
- Tap an expense to edit it; swipe left to delete it.
- Amounts are stored as whole paise/cents, so there are no rounding errors.

**Balances**
- See who owes whom in each group and overall.
- **Settle up** suggests the fewest payments needed to clear all debts.
  Recording a payment updates everyone's balance.
- **Activity** feed of the latest expenses and payments across all groups.

**Sync**
- **Realtime:** changes appear on other members' phones within a second or two.
- **Offline:** changes are saved on the phone and sync when it's back online.

**Look and feel**
- Modern Material 3 design with the **Inter** font, rounded cards, avatars
  and colour-coded amounts (green = you get back, red = you owe).
- **Light and dark mode:** choose System, Light or Dark in Account →
  Appearance. The choice is remembered on the device.
- Bottom navigation: **Groups**, **Activity**, **Account**.
- Custom **Hisaab app icon** on Android (adaptive icon), iOS and web.

**Ads**
- **Google AdMob** banner at the bottom of the home screen and the group
  screen (Android and iOS only; there are no ads on web).
- Banners fit the screen width and take no space until an ad loads, so the
  app still works offline.
- Release builds show **real ads** from Hisaab's AdMob account. Debug builds
  show Google's "Test Ad" banner. See [AdMob setup](#admob-setup).

## Screens

| Screen | What it shows |
| --- | --- |
| Login | Continue with Google |
| Groups (home) | Overall balance card, your groups with your balance in each |
| Group | Total spent, your share, members; Expenses and Balances tabs |
| Add / edit expense | Amount, description, category, who paid, how to split |
| Activity | Latest expenses and payments from every group, grouped by day |
| Account | Profile, appearance (light/dark), about, GitHub link, sign out |

## Tech stack

| Part | Used |
| --- | --- |
| App | Flutter 3.24 (Dart 3.5), Material 3 |
| Database | Cloud Firestore (realtime listeners, offline cache) |
| Sign-in | Firebase Authentication + `google_sign_in` (native Google account picker) |
| Ads | Google AdMob adaptive banners |
| Packages | `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`, `google_mobile_ads`, `google_fonts`, `shared_preferences`, `url_launcher` |
| Dev tools | `flutter_launcher_icons`, `flutter_lints`, `flutter_test` |
| Firebase cost | Free Spark plan: 1 GiB storage, 50k reads and 20k writes per day |

## Download

The Android release build is in
[`releases/hisaab-v1.0.apk`](releases/hisaab-v1.0.apk). Copy it to a phone
and open it to install (allow "Install unknown apps" when asked). It shows
real AdMob ads. It is signed with the debug key for now, so it is for testing
only, not the Play Store.

## Getting started

You need Flutter 3.24+ and, for Android, Android Studio.

```powershell
flutter pub get
flutter run              # on a connected Android phone or emulator
flutter run -d chrome    # in the browser
```

**To see the realtime sync,** run it on a phone and in Chrome at the same
time. Create a group on one, open **Invite** to get the code, join on the
other, then add expenses.

Run the tests:
```powershell
flutter test
```
They cover equal splitting, balances, settle-up suggestions, money parsing
and category guessing.

Regenerate the app icons after changing the logo in `assets/icon/`:
```powershell
dart run flutter_launcher_icons
```

## Firebase setup (one time)

The repository is already connected to the Firebase project
`expense-split-2b4e`. To use **your own** project instead:

1. Create a project at <https://console.firebase.google.com>.
2. **Authentication → Sign-in method → Google → Enable.** Then add your
   debug SHA-1 under Project settings → Your apps → Android. To get it, run
   `./gradlew signingReport` in the `android` folder.
3. **Firestore Database → Create database**, production mode, a location near
   you (e.g. `asia-south1` Mumbai).
4. Publish the security rules:
   ```powershell
   firebase deploy --only firestore:rules
   ```
   (or paste [`firestore.rules`](firestore.rules) into Firestore → Rules).
5. Connect the app:
   ```powershell
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This rewrites `lib/firebase_options.dart` and
   `android/app/google-services.json`. If `flutterfire` isn't found, add
   `%LOCALAPPDATA%\Pub\Cache\bin` to your PATH.

## AdMob setup

Hisaab's own AdMob app and banner unit are set up for **Android**:
- App ID: `AndroidManifest.xml` (`com.google.android.gms.ads.APPLICATION_ID`)
- Banner unit: [`lib/services/ads.dart`](lib/services/ads.dart)

**Release builds** (`flutter build appbundle`) show real ads. **Debug
builds** (`flutter run`) show Google's "Test Ad" banner, so your own taps
never count as invalid clicks. Never tap real ads in your own app: AdMob can
suspend accounts for it.

Still to do:
- **iOS** uses Google's test IDs. Add an iOS app in AdMob and put its IDs in
  `ios/Runner/Info.plist` (`GADApplicationIdentifier`) and `ads.dart`.
- Before publishing on the Play Store, add a privacy policy and link the app
  to its store listing in AdMob. EU and UK users also need a consent message
  (AdMob → Privacy & messaging).
- New AdMob apps can take a few hours, sometimes days, to start serving ads.

## Project layout

```
lib/
  main.dart                    Firebase init, theme, login → name → home routing
  theme.dart                   light/dark themes, app colours, saved theme choice
  firebase_options.dart        generated by flutterfire configure
  models/
    group.dart                 group: members, join code, currency
    expense.dart               expense or payment, category, shares (in paise)
  logic/
    balances.dart              net balances, settle-up, equal split
    money.dart                 format / parse amounts
    categories.dart            expense categories and auto-guessing
  services/
    repo.dart                  all Firebase reads/writes and Google sign-in
    ads.dart                   AdMob IDs and the banner widget
    home_data.dart             live data shared by the Groups and Activity tabs
  screens/
    login_screen.dart          Continue with Google
    name_screen.dart           set or change your name
    home_screen.dart           bottom navigation shell
    groups_screen.dart         home tab: balance card, groups, create/join
    group_screen.dart          one group: expenses, balances, members, invite
    add_expense_screen.dart    add / edit an expense
    activity_screen.dart       activity feed
    account_screen.dart        profile, appearance, about, sign out
  widgets/common.dart          avatars, cards, pills, dialogs, logo
assets/icon/                   logo source and generated icon layers
test/                          unit tests
firestore.rules                database security rules
```

## Data model and security

```
emails/{you@gmail.com}           { uid, name }          one document per Google account
joinCodes/{CODE}                 { groupId, createdBy }
groups/{groupId}                 { name, currency, joinCode, createdBy,
                                   memberIds[], members{id: name} }
groups/{groupId}/expenses/{id}   { title, amount, paidBy, shares{id: amount},
                                   category, isSettlement, createdAt, createdBy }
```

The [security rules](firestore.rules) make sure that:
- only members of a group can read or change it and its expenses;
- someone who isn't a member can only add **themselves**, using a join code;
- only the signed-in owner of a Google account can create its email
  record, and each email can exist only once.

## Progress log

| Step | What was done |
| --- | --- |
| 1. First version | Flutter app with Firestore realtime sync, groups, join codes, guests, equal/exact splits, balances and settle-up. Unit tests for the money logic. |
| 2. Firebase project | Created `expense-split-2b4e`, Firestore in `asia-south1`, rules deployed, app connected with FlutterFire. Raised Android minSdk to 23 and moved to Gradle 8.7 / AGP 8.3.2 for Java 21. |
| 3. Mobile login + UI v2 | Unique mobile-number accounts, add members by number, expense categories, redesigned screens. Tried SMS OTP first, but Firebase only sends SMS on the paid Blaze plan. |
| 4. Free login | Switched to mobile number + password (Email/Password provider) so it stays free; uniqueness enforced by Firebase Auth and the security rules. |
| 5. Modern UI + dark mode | Inter font, full light/dark themes with a saved System/Light/Dark choice, bottom navigation, Activity feed, Account tab, animations and haptics. |
| 6. Git | Repository created and pushed to GitHub. |
| 7. Hisaab branding | Renamed the app to **Hisaab** on every platform, new logo as the app icon (adaptive on Android), logo on the login screen, About card with a GitHub link. |
| 8. Google sign-in + ads | Replaced mobile number + password with **Sign in with Google** (Firebase's Google provider). Members are now added by Gmail address (`emails/{email}` in Firestore, with matching rules). Added **AdMob** adaptive banners. |
| 9. Native picker + real ads | Sign-in now uses the phone's own **"Choose an account"** popup (`google_sign_in`) instead of a browser tab. Refreshed `google-services.json` with the Android OAuth client. Set Hisaab's real AdMob app ID and banner unit (debug builds still show test ads). |

## Known limitations

- **Old mobile-number accounts don't carry over** to Google sign-in. Sign in
  with Google and re-join your groups with their join codes. Old users can be
  removed in the Firebase console (Authentication → Users).
- **Release builds need their own SHA-1.** For Google sign-in to work in a
  signed Play Store build, add the release SHA-1 (and the Play App Signing
  SHA-1) in Firebase project settings.
- On iOS, ads use Google's **test IDs** until an iOS app is added in AdMob.
- Group members' names are copied into each group, so a renamed user updates
  only the groups they're currently in.
- The internal Android package id is still `com.expensesplit.expense_split`,
  because changing it would require re-registering the app in Firebase.

## Ideas for next steps

- AdMob consent (UMP) message and an iOS AdMob app for release
- Receipts: attach a photo to an expense
- Split by percentage or shares
- Monthly summary and charts per category
- Push notifications when someone adds an expense
- Play Store release build with a signing key

---

Source: <https://github.com/HitZzZz/expense_split>
