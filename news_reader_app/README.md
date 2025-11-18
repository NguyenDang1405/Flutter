# News Reader App (NewsAPI.org)

A simple News reader built with Flutter using **http** and **FutureBuilder**.
Supports country/category filters, search, loading indicators, and robust error handling.
Opens article details and can launch the original link.

## 1) Get an API Key
Create a free key at https://newsapi.org/ and copy it.

## 2) Put your key
Open `lib/config.dart` and set:
```dart
const String newsApiKey = 'YOUR_NEWSAPI_KEY_HERE';
```

## 3) Run
```bash
cd news_reader_app
flutter pub get
flutter run
# or run on web / android
flutter run -d chrome
flutter run -d android
```

> Note: NewsAPI blocks some browser calls due to CORS. If `-d chrome` fails with CORS,
> run on Android/iOS/desktop OR use a proxy server.

## Tech
- http ^1.x
- FutureBuilder for async UI
- Error/timeout handling + Retry
- url_launcher to open original article
