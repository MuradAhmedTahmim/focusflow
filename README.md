# FocusFlow

Pomodoro timer and task manager for Android, built with Flutter.

- **Free:** focus/break timer with end-of-session notification, tasks with
  categories (up to 2 custom), daily streaks, dark mode. Works offline with no
  account.
- **FocusFlow Pro** (subscription via RevenueCat + Google Play Billing):
  weekly charts and session history, ambient sounds, colour themes,
  unlimited categories, cloud sync across devices (Google sign-in +
  Firestore).

## Project layout

| Path | What |
|---|---|
| `lib/providers/` | App state (`TimerProvider`, `TaskProvider`, `SyncProvider`, …) |
| `lib/services/` | Hive local storage, Firestore, auth, notifications, RevenueCat |
| `lib/screens/`, `lib/widgets/` | UI |
| `firestore.rules` | Each user can only access `users/{uid}/**` |
| `hosting/` | Privacy policy, terms and account-deletion pages (Firebase Hosting) |
| `store_assets/` | Play Store icon, feature graphic and listing text |

## Run and test

```sh
flutter pub get
flutter test
flutter run
```

Debug builds use the RevenueCat Test Store, so purchases need no real store.
Pass `--dart-define=RC_TEST_STORE=false` to use Google Play billing in debug.

## Release build

1. Create `android/key.properties` (gitignored) pointing at the upload
   keystore:

   ```properties
   storeFile=C:/path/to/focusflow-upload.jks
   storePassword=...
   keyAlias=upload
   keyPassword=...
   ```

   Without it the release build is left unsigned and Play rejects it.
2. Set the RevenueCat Google Play public SDK key in
   `lib/services/subscription_service.dart` (`_googlePlayKey`).
3. Build: `flutter build appbundle --release`
4. After the first upload, add Play's **app signing key** SHA-1 to the
   Firebase Android app, or Google sign-in fails in the Play build.

## Cloud sync model

Each task change writes one Firestore document. A deleted task is replaced by
a tombstone (`deleted: true`) so other devices drop it instead of uploading it
again. On sign-in (or upgrade) local and cloud data are merged by `updatedAt`.
Signing out of a synced account removes its data from the device; it stays in
the cloud.
