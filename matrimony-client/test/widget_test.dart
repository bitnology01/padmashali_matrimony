import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:matrimony/main.dart';

void main() {
  testWidgets('SplashScreen navigates to LoginScreen and switches roles',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // SplashScreen shows branding and transitions after 3 seconds
    expect(find.text('Padmashali Matrimony'), findsOneWidget);
    expect(find.text('Made with Bitnology Solutions'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Padmashali Matrimony'), findsOneWidget);
    expect(find.text('Bride'), findsOneWidget);
    expect(find.text('Groom'), findsOneWidget);

    // Login as Bride (default)
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Hi Ananya (Bride)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Your Profile'), findsOneWidget);

    // Switch back to Login and test Groom
    await tester.tap(find.text('Switch Role / Logout'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Groom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Hi Rohan (Groom)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Your Profile'), findsOneWidget);
  });
}
