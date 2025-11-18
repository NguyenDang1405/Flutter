# Weather App Plus (v2) – Key Embedded

Your OpenWeather API key has been embedded in `lib/config.dart` so you can run immediately.

## Run
```bash
cd weather_app_plus
flutter pub get
flutter run
# or
flutter run -d chrome
flutter run -d android
```

### Android Permissions
`android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```

### iOS Permissions
Info.plist:
- `NSLocationWhenInUseUsageDescription` = "We use your location to show weather."
