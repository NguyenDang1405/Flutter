# Notes App (Provider State)

A responsive Notes app using **Provider** + **ChangeNotifier** for app-wide state.
- Create, edit, delete notes with live updates across screens.
- Optional local persistence via **shared_preferences**.

## Run
```bash
cd note_app_provider
flutter pub get
flutter run
# web:
flutter run -d chrome
```

## Tech
- provider ^6.x
- ChangeNotifier
- TextField + FloatingActionButton
- Live updates via context.watch / notifyListeners
- Persist to local storage (shared_preferences)
