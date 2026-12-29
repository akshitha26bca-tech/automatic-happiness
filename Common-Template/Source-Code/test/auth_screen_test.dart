import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_record_locker/app.dart';
import 'package:health_record_locker/services/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const submitButtonKey = ValueKey<String>('auth-submit-button');
  const emailFieldKey = ValueKey<String>('auth-email-field');
  const passwordFieldKey = ValueKey<String>('auth-password-field');
  const confirmPasswordFieldKey =
      ValueKey<String>('auth-confirm-password-field');
  const errorBannerKey = ValueKey<String>('auth-error-banner');

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('registration form validates fields and shows clear errors',
      (WidgetTester tester) async {
    await tester.pumpWidget(const HealthRecordLockerApp());
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);

    final submitButton = find.byKey(submitButtonKey);
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Please enter your full name.'), findsOneWidget);
    expect(find.text('Please enter your email address.'), findsOneWidget);
    expect(find.text('Please enter a password.'), findsOneWidget);
    expect(find.text('Please confirm your password.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));

    await tester.enterText(fields.at(0), 'P');
    await tester.enterText(fields.at(1), 'not-an-email');
    await tester.enterText(fields.at(2), 'short');
    await tester.enterText(fields.at(3), 'different');
    await tester.pumpAndSettle();

    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Full name must be at least 2 characters long.'),
      findsOneWidget,
    );
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Password must be at least 8 characters long.'),
      findsOneWidget,
    );
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(find.text('Create your account'), findsOneWidget);

    await tester.enterText(fields.at(2), 'password1234');
    await tester.enterText(fields.at(3), 'password123');
    await tester.pumpAndSettle();

    expect(find.text('Password strength: Good'), findsOneWidget);
    expect(find.text('Passwords do not match.'), findsOneWidget);

    await tester.enterText(fields.at(3), 'password1234');
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match.'), findsNothing);
  });

  testWidgets('login shows a clear error for invalid credentials',
      (WidgetTester tester) async {
    final repository = AuthRepository();
    await repository.register(
      fullName: 'Priya Sharma',
      email: 'priya@example.com',
      password: 'password123',
    );
    await repository.logout();

    await tester.pumpWidget(const HealthRecordLockerApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byKey(confirmPasswordFieldKey), findsNothing);

    await tester.enterText(find.byKey(emailFieldKey), 'priya@example.com');
    await tester.enterText(find.byKey(passwordFieldKey), 'wrongpassword');

    await tester.ensureVisible(find.byKey(submitButtonKey));
    await tester.tap(find.byKey(submitButtonKey));
    await tester.pumpAndSettle();

    expect(find.byKey(errorBannerKey), findsOneWidget);
    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.enterText(find.byKey(passwordFieldKey), 'password123');
    await tester.pump();

    expect(find.byKey(errorBannerKey), findsNothing);
  });

  testWidgets('login succeeds with valid credentials and opens the locker',
      (WidgetTester tester) async {
    final repository = AuthRepository();
    await repository.register(
      fullName: 'Priya Sharma',
      email: 'priya@example.com',
      password: 'password123',
    );
    await repository.logout();

    await tester.pumpWidget(const HealthRecordLockerApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(emailFieldKey), 'priya@example.com');
    await tester.enterText(find.byKey(passwordFieldKey), 'password123');

    await tester.ensureVisible(find.byKey(submitButtonKey));
    await tester.tap(find.byKey(submitButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Stored offline on this device'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });

  testWidgets('switching to Create Account shows duplicate email error',
      (WidgetTester tester) async {
    final repository = AuthRepository();
    await repository.register(
      fullName: 'Priya Sharma',
      email: 'priya@example.com',
      password: 'password123',
    );
    await repository.logout();

    await tester.pumpWidget(const HealthRecordLockerApp());
    await tester.pumpAndSettle();

    final toggle = find.text('New here? Create an account');
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Another User');
    await tester.enterText(fields.at(1), 'priya@example.com');
    await tester.enterText(fields.at(2), 'password123');
    await tester.enterText(fields.at(3), 'password123');

    await tester.ensureVisible(find.byKey(submitButtonKey));
    await tester.tap(find.byKey(submitButtonKey));
    await tester.pumpAndSettle();

    expect(find.byKey(errorBannerKey), findsOneWidget);
    expect(
      find.text('An account with this email already exists on this device.'),
      findsOneWidget,
    );
  });
}
