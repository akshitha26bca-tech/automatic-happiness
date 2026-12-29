import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_record_locker/services/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AuthRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    repository = AuthRepository();
  });

  group('AuthRepository', () {
    test('registers, persists session, logs out, and logs back in', () async {
      final regResult = await repository.register(
        fullName: 'Priya Sharma',
        email: 'Priya@Example.com',
        password: 'password123',
      );
      expect(regResult.isSuccess, isTrue);
      expect(regResult.user?.email, 'priya@example.com');
      expect(regResult.user?.initials, 'PS');

      final active = await repository.loadCurrentUser();
      expect(active?.id, regResult.user?.id);

      await repository.logout();
      expect(await repository.loadCurrentUser(), isNull);
      expect(await repository.hasAnyUsers(), isTrue);

      final badLogin = await repository.login(
        email: 'priya@example.com',
        password: 'wrongpassword',
      );
      expect(badLogin.isSuccess, isFalse);

      final goodLogin = await repository.login(
        email: 'priya@example.com',
        password: 'password123',
      );
      expect(goodLogin.isSuccess, isTrue);
      expect(goodLogin.user?.fullName, 'Priya Sharma');
    });

    test('validates registration fields with clear messages', () {
      expect(
        AuthRepository.validateFullName(''),
        'Please enter your full name.',
      );
      expect(
        AuthRepository.validateFullName('A'),
        'Full name must be at least 2 characters long.',
      );
      expect(AuthRepository.validateFullName('Priya Sharma'), isNull);

      expect(
        AuthRepository.validateEmail(''),
        'Please enter your email address.',
      );
      expect(
        AuthRepository.validateEmail('not-an-email'),
        'Enter a valid email address.',
      );
      expect(AuthRepository.validateEmail('priya@example.com'), isNull);

      expect(
        AuthRepository.validatePassword(''),
        'Please enter a password.',
      );
      expect(
        AuthRepository.validatePassword('short'),
        'Password must be at least 8 characters long.',
      );
      expect(
        AuthRepository.validatePassword('12345678'),
        'Password must include at least one letter.',
      );
      expect(AuthRepository.validatePassword('password123'), isNull);
      expect(
        AuthRepository.validatePassword('x', forRegistration: false),
        isNull,
      );

      expect(
        AuthRepository.validateConfirmPassword('', 'password123'),
        'Please confirm your password.',
      );
      expect(
        AuthRepository.validateConfirmPassword('password124', 'password123'),
        'Passwords do not match.',
      );
      expect(
        AuthRepository.validateConfirmPassword('password123', 'password123'),
        isNull,
      );
    });

    test('upgrades legacy password hashes on successful login', () async {
      const salt = 'legacy-salt';
      var digest = utf8.encode('$salt:password123');
      for (var i = 0; i < 1200; i++) {
        digest = sha256.convert(digest).bytes;
      }
      final legacyHash = base64Encode(digest);
      final now = DateTime.now();

      SharedPreferences.setMockInitialValues(<String, Object>{
        'health_locker_users_v1': jsonEncode(<Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'legacy-user',
            'fullName': 'Legacy User',
            'email': 'legacy@example.com',
            'passwordSalt': salt,
            'passwordHash': legacyHash,
            'createdAt': now.toIso8601String(),
          },
        ]),
      });

      final failedLogin = await repository.login(
        email: 'legacy@example.com',
        password: 'wrongpassword',
      );
      expect(failedLogin.isSuccess, isFalse);

      final login = await repository.login(
        email: 'legacy@example.com',
        password: 'password123',
      );
      expect(login.isSuccess, isTrue);
      expect(login.user?.passwordHash, startsWith('pbkdf2-sha256:20000:'));

      final prefs = await SharedPreferences.getInstance();
      final stored = jsonDecode(prefs.getString('health_locker_users_v1')!)
          as List<dynamic>;
      final storedHash =
          (stored.first as Map<String, dynamic>)['passwordHash'] as String;
      expect(storedHash, startsWith('pbkdf2-sha256:20000:'));
      expect(storedHash, isNot(legacyHash));
    });

    test('rejects duplicate email registration', () async {
      await repository.register(
        fullName: 'User One',
        email: 'one@example.com',
        password: 'password123',
      );
      final duplicate = await repository.register(
        fullName: 'User Two',
        email: 'ONE@example.com',
        password: 'otherpassword',
      );
      expect(duplicate.isSuccess, isFalse);
    });

    test('validates email format and password length', () async {
      final badEmail = await repository.register(
        fullName: 'Test User',
        email: 'not-an-email',
        password: 'password123',
      );
      expect(badEmail.isSuccess, isFalse);

      final shortPass = await repository.register(
        fullName: 'Test User',
        email: 'test@example.com',
        password: '123',
      );
      expect(shortPass.isSuccess, isFalse);
    });

    test('updates profile details and prevents email collision', () async {
      final first = await repository.register(
        fullName: 'Priya Sharma',
        email: 'priya@example.com',
        password: 'password123',
      );
      await repository.register(
        fullName: 'Aarav Patel',
        email: 'aarav@example.com',
        password: 'password123',
      );

      final collision = await repository.updateProfile(
        userId: first.user!.id,
        fullName: 'Priya S.',
        email: 'aarav@example.com',
      );
      expect(collision.isSuccess, isFalse);

      final updated = await repository.updateProfile(
        userId: first.user!.id,
        fullName: 'Priya Nair',
        email: 'priya.nair@example.com',
        phone: '+91 98765 43210',
        dateOfBirth: DateTime(1996, 5, 10),
        bloodGroup: 'O+',
        allergies: 'Penicillin',
        emergencyContactName: 'Rohan Nair',
        emergencyContactPhone: '+91 91234 56789',
      );
      expect(updated.isSuccess, isTrue);
      expect(updated.user?.fullName, 'Priya Nair');
      expect(updated.user?.bloodGroup, 'O+');
      expect(updated.user?.allergies, 'Penicillin');
      expect(updated.user?.hasEmergencyInfo, isTrue);
    });

    test('changes password and verifies credentials after change', () async {
      final reg = await repository.register(
        fullName: 'Priya Sharma',
        email: 'priya@example.com',
        password: 'oldpassword',
      );

      final wrongCurrent = await repository.changePassword(
        userId: reg.user!.id,
        currentPassword: 'wrongpassword',
        newPassword: 'newpassword',
      );
      expect(wrongCurrent.isSuccess, isFalse);

      final changed = await repository.changePassword(
        userId: reg.user!.id,
        currentPassword: 'oldpassword',
        newPassword: 'newpassword',
      );
      expect(changed.isSuccess, isTrue);

      await repository.logout();
      expect(
        (await repository.login(
          email: 'priya@example.com',
          password: 'oldpassword',
        ))
            .isSuccess,
        isFalse,
      );
      expect(
        (await repository.login(
          email: 'priya@example.com',
          password: 'newpassword',
        ))
            .isSuccess,
        isTrue,
      );
    });

    test('deletes account and clears active session', () async {
      final reg = await repository.register(
        fullName: 'Priya Sharma',
        email: 'priya@example.com',
        password: 'password123',
      );

      await repository.deleteAccount(reg.user!.id);
      expect(await repository.loadCurrentUser(), isNull);
      expect(await repository.hasAnyUsers(), isFalse);
    });
  });
}
