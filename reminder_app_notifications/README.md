# Reminder App (Local Notifications)

Schedule reminders with custom title & time using **flutter_local_notifications**.
Includes daily repeat option, dark mode, and persistent list.

## Run
```bash
cd reminder_app_notifications
flutter pub get
flutter run -d android
# or iOS (on macOS):
flutter run -d ios
```

> Web is not supported for local notifications.

## Android Setup
Nothing extra required for basic usage; the plugin auto-adds the channel.
On Android 13+, the app will request notification permission at runtime.

## iOS Setup
Open `ios/Runner/Info.plist` and ensure:
- `UIBackgroundModes` includes `remote-notification` (optional for advanced cases).
- Notifications capability enabled in Xcode (Signing & Capabilities).

## Features
- Date & Time pickers for scheduling
- Toggle enable/disable
- Daily repeat option
- Local persistence using shared_preferences
- Dark mode toggle
