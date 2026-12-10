import 'package:flutter_test/flutter_test.dart';
import 'package:send_me/main.dart';

void main() {
  testWidgets('SEND ME app starts and shows the chat home', (tester) async {
    await tester.pumpWidget(const SendMeApp());

    expect(find.text('SEND ME'), findsOneWidget);
    expect(find.text('الرسائل'), findsOneWidget);
    expect(find.text('ابحث في المحادثات'), findsOneWidget);
  });
}
