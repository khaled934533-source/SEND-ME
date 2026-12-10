import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:send_me/main.dart';

void main() {
  testWidgets('SEND ME app shell starts and exposes its configured title',
      (tester) async {
    await tester.pumpWidget(const SendMeApp(
      homeOverride: Scaffold(body: Center(child: Text('SEND ME test home'))),
    ));
    expect(find.text('SEND ME test home'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'SEND ME');
  });
}
