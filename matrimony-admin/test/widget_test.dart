import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrimony_admin/screens/login_screen.dart';
import 'package:matrimony_admin/services/backend_mapper.dart';

void main() {
  test('BackendMapper.parseIncome parses numeric, LPA, L, and Cr values', () {
    expect(BackendMapper.parseIncome('0'), 0);
    expect(BackendMapper.parseIncome('500000'), 500000);
    expect(BackendMapper.parseIncome('12.5 LPA'), 1250000);
    expect(BackendMapper.parseIncome('12.5 L'), 1250000);
    expect(BackendMapper.parseIncome('1.5 Cr'), 15000000);
    expect(BackendMapper.formatIncome(1200000), '12 LPA');
  });

  testWidgets('Admin LoginScreen renders inputs and validates short submit',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoginScreen()),
    );
    await tester.pump();

    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.byType(FilledButton), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(
      find.text('Please enter a valid username and password.'),
      findsOneWidget,
    );
  });
}
