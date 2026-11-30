# Thapar Auto — Flutter App (Android + iOS)

Cross-platform student/driver app for the campus auto-booking backend
(`db.js` / `matching.js` / `server.js`). One Dart codebase builds both
Android and iOS.

## What's in here vs. what you still need to do

This gives you a complete, working UI + networking layer wired to your
existing backend's REST API, plus two small backend additions
(`backend_additions/matching.js`, `backend_additions/server.js`) that add
read-only endpoints the app needs (live seat availability, driver trip
manifest, queue position). **Three things need your own setup before this
runs on a device**, because they involve secrets/config specific to your
Google Cloud & Firebase projects that can't be generated for you:

1. **Firebase project** (for driver phone-OTP login)
2. **Google OAuth client** (for student Google Sign-In)
3. **Backend URL** (point the app at your running server)

See below for each.

## 1. Apply the backend additions

Copy the two files from `backend_additions/` over your existing `matching.js`
and `server.js` (they're your original files plus new endpoints — nothing
existing was removed or changed in behavior):

- `GET /availability?pickup_id=&drop_id=&seats=` — read-only preview of which
  autos a booking would pool onto, used by the student's home screen to show
  live seat counts as they pick pickup/drop/seats.
- `GET /autos/:id/bookings` — trip manifest (passenger list) for the driver dashboard.
- `GET /autos/:id/queue-position` — where a driver sits in the idle cyclic queue.
- `GET /autos/:id`, `GET /bookings/:id`, `GET /students/:id/bookings` — small
  lookups the app needs.

Then `npm install && node src/server.js` as before.

## 2. Flutter project setup

```bash
flutter create --org edu.thapar --project-name thapar_auto_app . --platforms=android,ios
# (running this in the folder these files are in will fill in the missing
#  android/ and ios/ native scaffolding without touching the lib/ you got here)
flutter pub get
```

## 3. Firebase setup (driver phone OTP)

1. Create a project at https://console.firebase.google.com
2. Add an Android app (package name matching what `flutter create` used) and
   an iOS app (bundle ID likewise). Download `google-services.json` into
   `android/app/` and `GoogleService-Info.plist` into `ios/Runner/`.
3. Install the FlutterFire CLI and run `flutterfire configure` — this
   generates `lib/firebase_options.dart`, which `main.dart` expects.
4. In the Firebase console, enable **Authentication → Sign-in method → Phone**.
5. For Android release builds, add your SHA-1/SHA-256 fingerprints (Firebase
   console → Project settings → your Android app) or phone auto-verification
   won't work.

Alternative: if you'd rather not stand up a Firebase project, swap the
`firebase_auth` calls in `lib/screens/driver/driver_login_screen.dart` for
calls to your own backend's OTP endpoint (e.g. via Fast2SMS), since the
`Role,Authentication` table you described allows either.

## 4. Google Sign-In setup (student login)

1. In the same (or a separate) Google Cloud project, go to **APIs & Services
   → Credentials** and create an OAuth 2.0 Client ID for Android and one for
   iOS, using your app's package name / bundle ID and signing certificate
   SHA-1 (Android) or bundle ID (iOS).
2. For iOS, add the reversed client ID as a URL scheme in
   `ios/Runner/Info.plist` (the `google_sign_in` package README has the exact
   snippet).
3. **Security note** (also called out in code comments): the app currently
   trusts the email `google_sign_in` returns on-device and just checks it
   ends in `@thapar.edu`. For a real launch, send the Google ID token to your
   backend and verify it server-side (e.g. `google-auth-library` npm
   package) before creating/trusting a student record — otherwise a modified
   client could claim any email.

## 5. Point the app at your backend

Edit `lib/config/api_config.dart`:
- Android emulator: `http://10.0.2.2:3000` (already the default)
- iOS simulator: `http://localhost:3000` (already the default)
- Physical phone: your laptop's LAN IP, e.g. `http://192.168.1.42:3000`
  (phone and laptop on the same Wi-Fi)
- Real deployment: your HTTPS backend URL

## 6. Run it

```bash
flutter run
```

## Design notes / open items worth deciding before you ship

- **"Book at least 10 minutes in advance"**: the current backend dispatches
  immediately (it matches you to an idle or already-moving auto right when
  you book) — there's no scheduled/future booking concept yet. If you want
  true advance booking (e.g. "I need a ride at 3:40 PM"), that's a real
  scheduling feature to add to the backend (a `requested_time` column +
  a dispatch job that runs closer to that time), not just a UI label. Right
  now the in-app message is a *reminder to plan ahead*, not an enforced rule.
- **Payments**: wired up to call `/bookings/:id/pay` directly from the app,
  which just flips a status flag — no money actually moves yet. See the
  comment block in `lib/screens/student/student_payment_screen.dart` for
  exactly what to swap in (a gateway SDK + server-side webhook).
- **Live GPS tracking of autos was intentionally left out of scope** — this
  app shows booking status and pooling info, not a live map.
- **Driver dashboard polls every 5s** for simplicity. A production version
  should use WebSockets or Firebase Cloud Messaging push instead of polling.
