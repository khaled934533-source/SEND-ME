# SEND ME — Firebase setup

## Required one-time Firebase Console setup

1. Open Firebase project `send-me-816d1`.
2. Authentication → Sign-in method → enable **Email/Password**.
3. Firestore Database → Create database. Choose a region close to your users.
4. Firestore Database → Rules → paste the contents of `firestore.rules` and publish.
5. To enable profile-picture uploads, open Storage → Get started, create the default bucket, then open Storage → Rules, paste `storage.rules`, and publish. Firebase Storage availability and billing requirements depend on the project's current plan and bucket setup.

Android client configuration is already in `firebase/google-services.json` and `lib/firebase_options.dart`. Never upload a service-account private key.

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

Windows currently builds, but Firebase initialization and the app's full Windows experience are not enabled yet.

Publish `firestore.rules` and, if using profile pictures, `storage.rules` in Firebase Console before testing these features.
