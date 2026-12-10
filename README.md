# SEND ME

Cross-platform messaging app built with Flutter for Android and Windows, with Firebase integration scaffolding.

## Current status
- Flutter application shell with responsive mobile/desktop layout
- Chat list and conversation UI with demo messages
- Firebase Authentication and Cloud Firestore service layer scaffold
- GitHub Actions workflow for Android APK and Windows builds

## Requirements
- Flutter stable (Dart SDK constraint is in pubspec.yaml)
- A Firebase project for real accounts, synced messages, and file uploads

## Run locally
```bash
flutter pub get
flutter run
```

## Connect Firebase
1. Create a Firebase project in the Firebase Console.
2. Enable **Authentication > Email/Password**.
3. Create a Cloud Firestore database.
4. Install FlutterFire CLI and run:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
5. Replace `lib/firebase_options.dart` with the generated file and set `firebaseEnabled = true` in `lib/app_config.dart`.
6. Publish the Firestore rules from `firebase/firestore.rules`.

Do not commit service-account JSON files or private keys.

## Build
```bash
flutter build apk --release
flutter build windows --release
```

The GitHub Actions workflow builds Android and Windows artifacts on pushes and manual runs.
