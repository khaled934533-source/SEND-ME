// Run `flutterfire configure` to generate the real Firebase options file.
// Keep firebaseEnabled=false in app_config.dart until this file is generated.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    throw UnsupportedError(
      'Firebase is not configured. Run flutterfire configure and replace '
      'lib/firebase_options.dart with the generated file.',
    );
  }
}
