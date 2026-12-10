# SEND ME — Firebase setup

## Required one-time Firebase Console setup

1. Open Firebase project `send-me-816d1`.
2. Authentication → Sign-in method → enable **Email/Password**.
3. Firestore Database → Create database. Choose a region close to your users.
4. Firestore Database → Rules → paste the contents of `firestore.rules` and publish.

Android client configuration is already in `firebase/google-services.json` and `lib/firebase_options.dart`. Never upload a service-account private key.

## Current app functionality

- Email/password registration and login.
- User profile document creation.
- Live chat list from Cloud Firestore.
- Start a direct conversation by the other person's registered email.
- Send and receive text messages in real time.
- Sign out.

Both users need accounts in this Firebase project. File uploads, groups, push notifications, and Windows Firebase setup are not enabled yet.

Publish `firestore.rules` in Firebase Console before testing chat creation and messages.
