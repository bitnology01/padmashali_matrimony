import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrimony/models/user_role.dart';
import 'package:matrimony/screens/login_screen.dart';
import 'package:matrimony/services/app_language.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProfileModel _sampleProfile({required String fullName}) {
  return ProfileModel(
    profileCode: 'PM-0001',
    fullName: fullName,
    role: UserRole.bride,
    age: 25,
    dob: '01-01-2001',
    height: '5 ft 4 in',
    maritalStatus: 'Never Married',
    religion: 'Hindu',
    caste: 'Padmashali',
    gotra: 'Markandeya',
    community: 'Padmashali',
    motherTongue: 'Telugu',
    knownLanguages: 'Marathi, Hindi, English',
    nativePlace: 'Solapur',
    currentLocation: 'Pune',
    phone: '9876543210',
    email: 'test@example.com',
    education: 'B.Tech',
    institution: 'COEP',
    occupation: 'Software Engineer',
    employer: 'Tech Corp',
    workLocation: 'Pune',
    annualIncome: '1200000',
    fatherName: 'Father Name',
    fatherAge: '55',
    motherName: 'Mother Name',
    motherAge: '50',
    brothers: '1',
    sisters: '0',
    familyType: 'Nuclear',
    familyLocation: 'Solapur',
    partnerAgeRange: '25-29',
    partnerHeightRange: '5 ft 6 in - 6 ft 0 in',
    partnerEducation: 'Graduate',
    partnerLocation: 'Pune',
    aboutMe: 'About me',
    hobbies: 'Reading',
    avatarColor: Colors.blue,
  );
}

void main() {
  test('ProfileModel.initials handles empty, single, and multi-word names', () {
    expect(_sampleProfile(fullName: '').initials, '?');
    expect(_sampleProfile(fullName: '   ').initials, '?');
    expect(_sampleProfile(fullName: 'Ananya').initials, 'A');
    expect(_sampleProfile(fullName: 'Ananya Padmashali').initials, 'AP');
  });

  test('AppLanguage translates known keys in Marathi and falls back in English',
      () async {
    SharedPreferences.setMockInitialValues({});
    await AppLanguage.instance.setLanguage('en');
    expect(tr('Available Grooms'), 'Available Grooms');
    await AppLanguage.instance.setLanguage('mr');
    expect(tr('Available Grooms'), 'उपलब्ध वर');
    await AppLanguage.instance.setLanguage('en');
  });

  testWidgets('LoginScreen renders inputs and validates empty submit',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoginScreen()),
    );
    await tester.pump();

    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(
      find.text('Please enter both username/phone number and date of birth.'),
      findsOneWidget,
    );
  });
}
