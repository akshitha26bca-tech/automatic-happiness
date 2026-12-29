import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/local_user.dart';

class AuthResult {
  const AuthResult._({
    this.user,
    this.errorMessage,
  });

  const AuthResult.success(LocalUser user) : this._(user: user);
  const AuthResult.failure(String message) : this._(errorMessage: message);

  final LocalUser? user;
  final String? errorMessage;

  bool get isSuccess => user != null;
}

class AuthRepository {
  static const String _usersKey = 'health_locker_users_v1';
  static const String _sessionUserIdKey = 'health_locker_session_user_id_v1';
  static const int minPasswordLength = 8;
  static const int _maxPasswordLength = 128;
  static const int _legacyHashRounds = 1200;
  static const int _pbkdf2Iterations = 20000;
  static const String _hashScheme = 'pbkdf2-sha256';

  static String? validateFullName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Please enter your full name.';
    }
    if (trimmed.length < 2) {
      return 'Full name must be at least 2 characters long.';
    }
    if (trimmed.length > 80) {
      return 'Full name must be 80 characters or fewer.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Please enter your email address.';
    }
    if (!isValidEmail(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? validatePassword(
    String? value, {
    bool forRegistration = true,
  }) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Please enter a password.';
    }
    if (!forRegistration) {
      return null;
    }
    if (password.length < minPasswordLength) {
      return 'Password must be at least $minPasswordLength characters long.';
    }
    if (password.length > _maxPasswordLength) {
      return 'Password must be $_maxPasswordLength characters or fewer.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(password)) {
      return 'Password must include at least one letter.';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != password) {
      return 'Passwords do not match.';
    }
    return null;
  }

  Future<List<LocalUser>> loadUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw == null || raw.isEmpty) {
      return <LocalUser>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <LocalUser>[];
      }
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(LocalUser.fromJson)
          .toList();
    } catch (_) {
      return <LocalUser>[];
    }
  }

  Future<void> _saveUsers(List<LocalUser> users) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(users.map((u) => u.toJson()).toList());
    await prefs.setString(_usersKey, encoded);
  }

  Future<LocalUser?> loadCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final activeId = prefs.getString(_sessionUserIdKey);
    if (activeId == null || activeId.isEmpty) {
      return null;
    }

    final users = await loadUsers();
    for (final user in users) {
      if (user.id == activeId) {
        return user;
      }
    }
    return null;
  }

  Future<bool> hasAnyUsers() async {
    final users = await loadUsers();
    return users.isNotEmpty;
  }

  Future<AuthResult> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final fullNameError = validateFullName(fullName);
    if (fullNameError != null) {
      return AuthResult.failure(fullNameError);
    }
    final emailError = validateEmail(email);
    if (emailError != null) {
      return AuthResult.failure(emailError);
    }
    final passwordError = validatePassword(password);
    if (passwordError != null) {
      return AuthResult.failure(passwordError);
    }

    final cleanedName = fullName.trim();
    final cleanedEmail = email.trim().toLowerCase();

    final users = await loadUsers();
    final exists = users.any((user) => user.email == cleanedEmail);
    if (exists) {
      return const AuthResult.failure(
        'An account with this email already exists on this device.',
      );
    }

    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    final now = DateTime.now();

    final newUser = LocalUser(
      id: 'user-${now.microsecondsSinceEpoch}',
      fullName: cleanedName,
      email: cleanedEmail,
      passwordSalt: salt,
      passwordHash: hash,
      createdAt: now,
    );

    users.add(newUser);
    await _saveUsers(users);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionUserIdKey, newUser.id);

    return AuthResult.success(newUser);
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final emailError = validateEmail(email);
    if (emailError != null) {
      return AuthResult.failure(emailError);
    }
    if (password.isEmpty) {
      return const AuthResult.failure('Please enter your password.');
    }

    final cleanedEmail = email.trim().toLowerCase();
    final users = await loadUsers();
    final index = users.indexWhere((user) => user.email == cleanedEmail);

    if (index == -1) {
      return const AuthResult.failure('Incorrect email or password.');
    }

    final match = users[index];
    final verification = _verifyPassword(
      password,
      match.passwordSalt,
      match.passwordHash,
    );
    if (!verification.isValid) {
      return const AuthResult.failure('Incorrect email or password.');
    }

    var signedInUser = match;
    if (verification.needsRehash) {
      final newSalt = _generateSalt();
      signedInUser = match.copyWith(
        passwordSalt: newSalt,
        passwordHash: _hashPassword(password, newSalt),
        updatedAt: DateTime.now(),
      );
      users[index] = signedInUser;
      await _saveUsers(users);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionUserIdKey, signedInUser.id);

    return AuthResult.success(signedInUser);
  }

  Future<AuthResult> updateProfile({
    required String userId,
    required String fullName,
    required String email,
    String phone = '',
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String bloodGroup = '',
    String allergies = '',
    String emergencyContactName = '',
    String emergencyContactPhone = '',
  }) async {
    final fullNameError = validateFullName(fullName);
    if (fullNameError != null) {
      return AuthResult.failure(fullNameError);
    }
    final emailError = validateEmail(email);
    if (emailError != null) {
      return AuthResult.failure(emailError);
    }

    final cleanedName = fullName.trim();
    final cleanedEmail = email.trim().toLowerCase();

    final users = await loadUsers();
    final index = users.indexWhere((user) => user.id == userId);
    if (index == -1) {
      return const AuthResult.failure('Account not found on this device.');
    }

    final emailInUse = users.any(
      (user) => user.id != userId && user.email == cleanedEmail,
    );
    if (emailInUse) {
      return const AuthResult.failure(
        'Another local account is already using this email.',
      );
    }

    final updated = users[index].copyWith(
      fullName: cleanedName,
      email: cleanedEmail,
      phone: phone.trim(),
      dateOfBirth: dateOfBirth,
      clearDateOfBirth: clearDateOfBirth,
      bloodGroup: bloodGroup.trim(),
      allergies: allergies.trim(),
      emergencyContactName: emergencyContactName.trim(),
      emergencyContactPhone: emergencyContactPhone.trim(),
      updatedAt: DateTime.now(),
    );

    users[index] = updated;
    await _saveUsers(users);
    return AuthResult.success(updated);
  }

  Future<AuthResult> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword.isEmpty) {
      return const AuthResult.failure('Please enter your current password.');
    }
    final newPasswordError = validatePassword(newPassword);
    if (newPasswordError != null) {
      return AuthResult.failure(newPasswordError);
    }

    final users = await loadUsers();
    final index = users.indexWhere((user) => user.id == userId);
    if (index == -1) {
      return const AuthResult.failure('Account not found on this device.');
    }

    final currentUser = users[index];
    final verification = _verifyPassword(
      currentPassword,
      currentUser.passwordSalt,
      currentUser.passwordHash,
    );
    if (!verification.isValid) {
      return const AuthResult.failure('Current password is incorrect.');
    }

    final newSalt = _generateSalt();
    final newHash = _hashPassword(newPassword, newSalt);
    final updated = currentUser.copyWith(
      passwordSalt: newSalt,
      passwordHash: newHash,
      updatedAt: DateTime.now(),
    );

    users[index] = updated;
    await _saveUsers(users);
    return AuthResult.success(updated);
  }

  Future<void> deleteAccount(String userId) async {
    final users = await loadUsers();
    users.removeWhere((user) => user.id == userId);
    await _saveUsers(users);

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_sessionUserIdKey) == userId) {
      await prefs.remove(_sessionUserIdKey);
    }
    await prefs.remove('health_locker_records_v1_$userId');
    await prefs.remove('health_locker_seeded_v1_$userId');
    await prefs.remove('health_locker_history_v1_$userId');
    await prefs.remove('health_locker_history_seeded_v1_$userId');
    final filePrefix = 'health_locker_file_v1_${userId}_';
    final fileKeys =
        prefs.getKeys().where((key) => key.startsWith(filePrefix)).toList();
    for (final key in fileKeys) {
      await prefs.remove(key);
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionUserIdKey);
  }

  static bool isValidEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.length > 254) {
      return false;
    }
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
  }

  static String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String _hashPassword(String password, String salt) {
    final derived = _pbkdf2(password, salt, _pbkdf2Iterations);
    return '$_hashScheme:$_pbkdf2Iterations:$derived';
  }

  static String _hashPasswordLegacy(String password, String salt) {
    List<int> digest = utf8.encode('$salt:$password');
    for (var i = 0; i < _legacyHashRounds; i++) {
      digest = sha256.convert(digest).bytes;
    }
    return base64Encode(digest);
  }

  static _PasswordVerification _verifyPassword(
    String password,
    String salt,
    String storedHash,
  ) {
    final parts = storedHash.split(':');
    if (parts.length == 3 && parts[0] == _hashScheme) {
      final iterations = int.tryParse(parts[1]);
      if (iterations == null || iterations < 1 || iterations > 1000000) {
        return const _PasswordVerification.invalid();
      }
      final candidate = _pbkdf2(password, salt, iterations);
      return _PasswordVerification(
        isValid: _constantTimeEquals(candidate, parts[2]),
        needsRehash: iterations < _pbkdf2Iterations,
      );
    }

    final legacyCandidate = _hashPasswordLegacy(password, salt);
    return _PasswordVerification(
      isValid: _constantTimeEquals(legacyCandidate, storedHash),
      needsRehash: true,
    );
  }

  static String _pbkdf2(String password, String salt, int iterations) {
    final hmac = Hmac(sha256, utf8.encode(password));
    final saltBytes = utf8.encode(salt);
    var block = hmac.convert(<int>[...saltBytes, 0, 0, 0, 1]).bytes;
    final derived = List<int>.from(block);
    for (var i = 1; i < iterations; i++) {
      block = hmac.convert(block).bytes;
      for (var j = 0; j < derived.length; j++) {
        derived[j] ^= block[j];
      }
    }
    return base64Encode(derived);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}

class _PasswordVerification {
  const _PasswordVerification({
    required this.isValid,
    required this.needsRehash,
  });

  const _PasswordVerification.invalid()
      : isValid = false,
        needsRehash = false;

  final bool isValid;
  final bool needsRehash;
}
