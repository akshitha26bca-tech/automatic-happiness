import 'package:flutter/material.dart';

import '../models/local_user.dart';
import '../services/auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController({AuthRepository? repository})
      : _repository = repository ?? AuthRepository();

  final AuthRepository _repository;

  LocalUser? _currentUser;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _hasRegisteredUsers = false;
  String? _errorMessage;

  LocalUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get hasRegisteredUsers => _hasRegisteredUsers;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _hasRegisteredUsers = await _repository.hasAnyUsers();
      _currentUser = await _repository.loadCurrentUser();
    } catch (_) {
      _errorMessage = 'Could not load your local account status.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      if (result.isSuccess) {
        _currentUser = result.user;
        _hasRegisteredUsers = true;
        return true;
      }
      _errorMessage = result.errorMessage;
      return false;
    } catch (_) {
      _errorMessage =
          'Could not create your account right now. Please try again.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.login(
        email: email,
        password: password,
      );
      if (result.isSuccess) {
        _currentUser = result.user;
        return true;
      }
      _errorMessage = result.errorMessage;
      return false;
    } catch (_) {
      _errorMessage = 'Could not sign in right now. Please try again.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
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
    final user = _currentUser;
    if (user == null) {
      _errorMessage = 'No user is currently signed in.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.updateProfile(
        userId: user.id,
        fullName: fullName,
        email: email,
        phone: phone,
        dateOfBirth: dateOfBirth,
        clearDateOfBirth: clearDateOfBirth,
        bloodGroup: bloodGroup,
        allergies: allergies,
        emergencyContactName: emergencyContactName,
        emergencyContactPhone: emergencyContactPhone,
      );
      if (result.isSuccess) {
        _currentUser = result.user;
        return true;
      }
      _errorMessage = result.errorMessage;
      return false;
    } catch (_) {
      _errorMessage = 'Could not update your profile right now. Please try again.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    if (user == null) {
      return 'No user is currently signed in.';
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final result = await _repository.changePassword(
        userId: user.id,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      if (result.isSuccess) {
        _currentUser = result.user;
        return null;
      }
      return result.errorMessage;
    } catch (_) {
      return 'Could not change your password right now. Please try again.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> deleteCurrentAccount() async {
    final user = _currentUser;
    if (user == null) return;

    await _repository.deleteAccount(user.id);
    _currentUser = null;
    _errorMessage = null;
    _hasRegisteredUsers = await _repository.hasAnyUsers();
    notifyListeners();
  }

  Future<void> logout() async {
    await _repository.logout();
    _currentUser = null;
    _errorMessage = null;
    _hasRegisteredUsers = await _repository.hasAnyUsers();
    notifyListeners();
  }
}
