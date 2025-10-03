import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeiterfassung_app/widgets/main_screen.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MaterialApp(home: MainScreen()));

    // Verify that the app shows the Zeiterfassung title
    expect(find.text('Zeiterfassung'), findsOneWidget);
  });
}
