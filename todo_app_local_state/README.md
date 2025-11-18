# Todo App (Local State)

A simple offline-capable to-do list app built with Flutter.
- Uses **StatefulWidget**, **ListView.builder**, and **setState** for state.
- Persists tasks locally with **shared_preferences** (works on Android, iOS, Web).

## Run

```bash
cd todo_app_local_state
flutter pub get
flutter run
```

To run on web:

```bash
flutter run -d chrome
```

## Features
- Add a task (press **Enter** or **Add**)
- Toggle complete via checkbox
- Swipe to delete (Dismissible)
- Filter: All / Active / Done
- Clear all completed (AppBar action)
- Dark mode toggle
