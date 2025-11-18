# Firebase Login App

Email/Password authentication with Firebase, showing user info via **StreamBuilder**.

## 0) Create a Firebase project (one time)
- Go to https://console.firebase.google.com → Add project
- Enable **Authentication → Email/Password**

## 1) Configure FlutterFire
```bash
cd firebase_login_app
flutter pub get
dart pub global activate flutterfire_cli
flutterfire configure
# Pick your Firebase project and target platforms (android, ios, web)
```
This generates `lib/firebase_options.dart` and sets up app IDs.  
> If `flutterfire` is not in PATH: `dart pub global activate flutterfire_cli` then re-open terminal.

## 2) Android/iOS/web extra steps
- **Android**: `minSdkVersion` 21+. `google-services.json` is handled by `flutterfire configure`.
- **iOS**: You may need to open `ios/Runner.xcworkspace` once and run.
- **Web**: `flutterfire configure` adds Firebase web config automatically.

## 3) Run
```bash
flutter run -d chrome    # web
flutter run -d android   # Android
flutter run -d ios       # iOS (macOS required)
```

## What’s inside
- `firebase_core`, `firebase_auth`
- `StreamBuilder<User?>` gates UI (Login form ↔ User info)
- Register / Login / Reset password / Email verification
- Clean Material 3 UI + dark mode toggle

If you want Google Sign-In / Apple Sign-In next, I can add it. Or convert this into a **profile app** once logged in.