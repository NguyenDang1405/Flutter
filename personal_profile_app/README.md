# Personal Profile App (Flutter)

A clean, responsive personal portfolio app with dark mode toggle.

## ✨ Features
- Responsive layout (Grid on wide screens, List on small screens)
- Dark mode toggle (AppBar switch)
- Uses `Column`, `ListTile`, `CircleAvatar`, `Card`
- Basic navigation with a bottom bar (Profile / Links)
- Social links open via `url_launcher`

## 📦 Requirements
- Flutter SDK installed: https://docs.flutter.dev/get-started/install
- Android Studio or VS Code (recommended)
- A device/emulator/simulator OR run on the web (Chrome)

## ▶️ Run
```bash
cd personal_profile_app
flutter pub get
flutter run
```
To run on web (e.g. Chrome):
```bash
flutter run -d chrome
```

To run on Android:
- Start an Android emulator or connect a device with USB debugging enabled.
```bash
flutter run -d android
```

To run on iOS (requires macOS + Xcode):
```bash
flutter run -d ios
```

## 📝 Customize
- Replace `assets/profile.png` with your own image.
- Edit text in `lib/main.dart` (name, bio, skills, links).
- Update package versions in `pubspec.yaml` if needed.
