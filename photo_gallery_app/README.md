# Photo Gallery App

A simple gallery that lets you **take pictures** or **pick from gallery**, then shows them in a responsive **GridView**. Photos are **copied** to the app documents folder and the paths are saved with **shared_preferences**.

## Run
```bash
cd photo_gallery_app
flutter pub get
flutter run -d android    # recommended to test camera/gallery
# or:
flutter run -d ios
```
> Web may not support image_picker camera fully; use Android/iOS for best result.

## Android setup
Edit `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
<!-- for older Android -->
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
```
And inside `<application>`:
```xml
android:requestLegacyExternalStorage="true"
```
(Only if targeting old SDKs)

## iOS setup
In `ios/Runner/Info.plist`, add:
- `NSCameraUsageDescription` = "We use the camera to take photos."
- `NSPhotoLibraryAddUsageDescription` = "We save photos to your library."
- `NSPhotoLibraryUsageDescription` = "We access your photos to pick images."

## Features
- `image_picker` to take/pick photos
- `permission_handler` for runtime permissions
- `GridView` with 3 columns, tap to view fullscreen, long-press to delete
- Local saved copies in app directory + persisted list via `shared_preferences`
- Dark mode toggle
