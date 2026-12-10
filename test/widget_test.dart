import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride, TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:send_me/main.dart';

void main() {
  testWidgets('SEND ME app starts without requiring Firebase in widget tests',
      (tester) async {
    // Exercise the non-Android startup screen so the test does not need
    // Firebase native plugins, credentials, or a live backend.
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(const SendMeApp());
    await tester.pump();

    expect(find.textContaining('ربط Firebase مفعّل حالياً على Android'),
        findsOneWidget);
  });
}
