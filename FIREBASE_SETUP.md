# SEND ME — Firebase setup

## Required one-time Firebase Console setup

1. Open Firebase project `send-me-816d1`.
2. Authentication → Sign-in method → enable **Email/Password**.
3. Firestore Database → Create database. Choose a region close to your users.
4. Firestore Database → Rules → paste the contents of `firestore.rules` and publish.
5. To enable profile-picture uploads, open Storage → Get started, create the default bucket, then open Storage → Rules, paste `storage.rules`, and publish. Firebase Storage availability and billing requirements depend on the project's current plan and bucket setup.

Android client configuration is already in `firebase/google-services.json` and `lib/firebase_options.dart`.

## Add the iPhone (iOS) Firebase app

The iOS build uses bundle ID `com.khaled.send-me` and needs its own Firebase app registration:

1. In Firebase Console, open project `send-me-816d1` → Project settings → General → Your apps.
2. Choose **Add app** → **iOS**.
3. Enter bundle ID exactly: `com.khaled.send-me`.
4. Register the app and download `GoogleService-Info.plist`.
5. In this GitHub repository, create folder `firebase` if needed and upload the file with the exact path `firebase/GoogleService-Info.plist`.
6. Commit the file to the `main` branch. The iOS GitHub Actions job will copy it into the generated Xcode project and build the app.

The plist is a client configuration file, not a service-account private key. Never upload a Firebase Admin SDK service-account JSON or private key.

The iOS workflow currently builds an **unsigned** iPhone app. Installing it directly on a physical iPhone or distributing it through TestFlight requires Apple code signing with an Apple Developer account.

## Current app functionality

- Email/password registration and login.
- User profile document creation.
- Edit display name and a short bio from Settings.
- Choose a profile picture from the device gallery and upload it to Firebase Storage.
- Profile name, bio, and photo URL are stored in Firestore.
- Live chat list from Cloud Firestore.
- Start a direct conversation by the other person's registered email.
- Send and receive text messages in real time.
- Sign out.

Profile picture uploads require Firebase Storage to be enabled and its rules published. Profile details are saved in Firestore. Both users need accounts in this Firebase project.

Windows Firebase initialization currently uses the Android client options as an interim setup. A dedicated Windows Firebase app registration is recommended before broad distribution.

Publish `firestore.rules` and, if using profile pictures, `storage.rules` in Firebase Console before testing these features.
