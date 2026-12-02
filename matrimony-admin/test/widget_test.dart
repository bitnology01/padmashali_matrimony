import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:matrimony_admin/screens/login_screen.dart';

void main() {
  testWidgets('Admin login submit opens dashboard without validation',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoginScreen()),
    );

    expect(find.text('Admin Portal Login'), findsOneWidget);
    expect(find.text('Submit'), findsOneWidget);

    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Quick Actions'), findsOneWidget);
  });
}
