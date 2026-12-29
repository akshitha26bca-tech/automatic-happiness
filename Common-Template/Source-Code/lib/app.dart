import 'package:flutter/material.dart';

import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'state/auth_controller.dart';
import 'state/locker_controller.dart';
import 'theme/app_theme.dart';

class HealthRecordLockerApp extends StatefulWidget {
  const HealthRecordLockerApp({
    super.key,
    this.controller,
    this.authController,
  });

  final LockerController? controller;
  final AuthController? authController;

  @override
  State<HealthRecordLockerApp> createState() => _HealthRecordLockerAppState();
}

class _HealthRecordLockerAppState extends State<HealthRecordLockerApp> {
  late final LockerController _controller;
  late final AuthController _authController;
  late final bool _ownsController;
  late final bool _ownsAuthController;
  String? _lastSyncedUserId;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = LockerController();
      _ownsController = true;
    }

    if (widget.authController != null) {
      _authController = widget.authController!;
      _ownsAuthController = false;
    } else {
      _authController = AuthController();
      _ownsAuthController = true;
    }

    _authController.addListener(_onAuthChanged);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _controller.loadThemePreference();
    await _authController.initialize();
    _syncUserLocker();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    _syncUserLocker();
  }

  void _syncUserLocker() {
    if (_authController.isLoading) return;
    final nextUserId = _authController.currentUser?.id;
    if (_lastSyncedUserId == nextUserId && nextUserId != null) {
      return;
    }
    _lastSyncedUserId = nextUserId;
    _controller.setActiveUser(nextUserId);
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    if (_ownsAuthController) {
      _authController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[_controller, _authController]),
      builder: (context, _) {
        Widget home;
        if (_authController.isLoading) {
          home = const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        } else if (!_authController.isAuthenticated) {
          home = AuthScreen(authController: _authController);
        } else {
          home = HomeShell(
            controller: _controller,
            authController: _authController,
          );
        }

        return MaterialApp(
          title: 'Health Record Locker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _controller.themeMode,
          home: home,
        );
      },
    );
  }
}
