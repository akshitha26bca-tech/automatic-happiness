import 'package:flutter/material.dart';

import '../services/auth_repository.dart';
import '../state/auth_controller.dart';

enum _AuthMode {
  login,
  register,
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.authController,
  });

  final AuthController authController;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  late _AuthMode _mode;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _mode = widget.authController.hasRegisteredUsers
        ? _AuthMode.login
        : _AuthMode.register;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode) {
    if (_mode == mode) return;
    widget.authController.clearError();

    final email = _emailController.text;
    final name = _nameController.text;
    _formKey.currentState?.reset();
    _emailController.text = email;
    _nameController.text = name;
    _passwordController.clear();
    _confirmPasswordController.clear();

    setState(() {
      _mode = mode;
      _obscurePassword = true;
      _obscureConfirmPassword = true;
    });
  }

  Future<void> _submit() async {
    if (widget.authController.isSubmitting) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final bool succeeded;
    if (_mode == _AuthMode.login) {
      succeeded = await widget.authController.login(
        email: _emailController.text,
        password: _passwordController.text,
      );
    } else {
      succeeded = await widget.authController.register(
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
    }

    if (!mounted || succeeded) return;
    if (widget.authController.errorMessage != null &&
        _scrollController.hasClients) {
      await _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final isDark = theme.brightness == Brightness.dark;
        final isRegister = _mode == _AuthMode.register;
        final isSubmitting = widget.authController.isSubmitting;
        final errorMessage = widget.authController.errorMessage;

        final authColumn = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildAuthCard(
              context,
              isRegister: isRegister,
              isSubmitting: isSubmitting,
              errorMessage: errorMessage,
            ),
            const SizedBox(height: 18),
            const _OfflineFooter(),
          ],
        );

        return Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 920;
                final horizontalPadding =
                    constraints.maxWidth >= 600 ? 32.0 : 20.0;

                if (isWide) {
                  return Center(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                        vertical: 28,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Expanded(child: _BrandPanel(isDark: isDark)),
                            const SizedBox(width: 36),
                            SizedBox(width: 440, child: authColumn),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return Center(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 28,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _CompactBrandHeader(isDark: isDark),
                          const SizedBox(height: 22),
                          authColumn,
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuthCard(
    BuildContext context, {
    required bool isRegister,
    required bool isSubmitting,
    required String? errorMessage,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final passwordText = _passwordController.text;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: isDark ? const Color(0xFF152020) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SegmentedButton<_AuthMode>(
                segments: const <ButtonSegment<_AuthMode>>[
                  ButtonSegment<_AuthMode>(
                    value: _AuthMode.login,
                    label: Text('Sign In'),
                  ),
                  ButtonSegment<_AuthMode>(
                    value: _AuthMode.register,
                    label: Text('Create Account'),
                  ),
                ],
                selected: <_AuthMode>{_mode},
                onSelectionChanged: isSubmitting
                    ? null
                    : (selection) {
                        _switchMode(selection.first);
                      },
              ),
              const SizedBox(height: 20),
              Text(
                isRegister ? 'Create your account' : 'Welcome back',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isRegister
                    ? 'Use your email to create a private account on this device.'
                    : 'Enter your email and password to open your locker.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              if (errorMessage != null) ...<Widget>[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    key: const ValueKey<String>('auth-error-banner'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colorScheme.error.withAlpha(60),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.error_outline_rounded,
                          size: 19,
                          color: colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            errorMessage,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (isRegister) ...<Widget>[
                TextFormField(
                  key: const ValueKey<String>('auth-name-field'),
                  controller: _nameController,
                  enabled: !isSubmitting,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const <String>[AutofillHints.name],
                  onChanged: (_) => widget.authController.clearError(),
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    hintText: 'e.g. Priya Sharma',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: AuthRepository.validateFullName,
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                key: const ValueKey<String>('auth-email-field'),
                controller: _emailController,
                enabled: !isSubmitting,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const <String>[AutofillHints.email],
                onChanged: (_) => widget.authController.clearError(),
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  hintText: 'you@example.com',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                validator: AuthRepository.validateEmail,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey<String>('auth-password-field'),
                controller: _passwordController,
                enabled: !isSubmitting,
                obscureText: _obscurePassword,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: <String>[
                  isRegister
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ],
                textInputAction:
                    isRegister ? TextInputAction.next : TextInputAction.done,
                onChanged: (_) {
                  widget.authController.clearError();
                  if (isRegister) {
                    setState(() {});
                  }
                },
                onFieldSubmitted: (_) {
                  if (!isRegister && !isSubmitting) {
                    _submit();
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: isRegister
                      ? 'Create a strong password'
                      : 'Enter your password',
                  helperText: isRegister
                      ? 'At least ${AuthRepository.minPasswordLength} characters, including a letter.'
                      : null,
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                    onPressed: isSubmitting
                        ? null
                        : () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) => AuthRepository.validatePassword(
                  value,
                  forRegistration: isRegister,
                ),
              ),
              if (isRegister) ...<Widget>[
                if (passwordText.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  _PasswordStrengthMeter(password: passwordText),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey<String>('auth-confirm-password-field'),
                  controller: _confirmPasswordController,
                  enabled: !isSubmitting,
                  obscureText: _obscureConfirmPassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => widget.authController.clearError(),
                  onFieldSubmitted: (_) {
                    if (!isSubmitting) {
                      _submit();
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Confirm password',
                    hintText: 'Re-enter your password',
                    prefixIcon: const Icon(Icons.verified_user_outlined),
                    suffixIcon: IconButton(
                      tooltip: _obscureConfirmPassword
                          ? 'Show password'
                          : 'Hide password',
                      onPressed: isSubmitting
                          ? null
                          : () {
                              setState(() {
                                _obscureConfirmPassword =
                                    !_obscureConfirmPassword;
                              });
                            },
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) =>
                      AuthRepository.validateConfirmPassword(
                    value,
                    _passwordController.text,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                key: const ValueKey<String>('auth-submit-button'),
                onPressed: isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            isRegister
                                ? Icons.person_add_alt_1_rounded
                                : Icons.login_rounded,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(isRegister ? 'Create Account' : 'Sign In'),
                        ],
                      ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: isSubmitting
                    ? null
                    : () => _switchMode(
                          isRegister ? _AuthMode.login : _AuthMode.register,
                        ),
                child: Text(
                  isRegister
                      ? 'Already have an account? Sign in'
                      : 'New here? Create an account',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordStrengthMeter extends StatelessWidget {
  const _PasswordStrengthMeter({required this.password});

  final String password;

  int get _score {
    if (password.isEmpty) return 0;
    var score = 0;
    if (password.length >= AuthRepository.minPasswordLength) score++;
    if (password.length >= 12) score++;
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
    final hasDigit = RegExp(r'\d').hasMatch(password);
    final hasSymbol = RegExp(r'[^A-Za-z0-9]').hasMatch(password);
    if (hasLetter && hasDigit) score++;
    if (hasLetter && hasDigit && hasSymbol) score++;
    return score;
  }

  String get _label {
    if (password.length < AuthRepository.minPasswordLength) {
      return 'Too short';
    }
    switch (_score) {
      case 0:
      case 1:
        return 'Weak';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      default:
        return 'Strong';
    }
  }

  Color _color(ColorScheme colorScheme, bool isDark) {
    if (password.length < AuthRepository.minPasswordLength) {
      return colorScheme.error;
    }
    switch (_score) {
      case 0:
      case 1:
        return isDark ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626);
      case 2:
        return isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
      case 3:
        return isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E);
      default:
        return isDark ? const Color(0xFF6EE7B7) : const Color(0xFF15803D);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final score = _score;
    final color = _color(colorScheme, isDark);
    final segments = password.length < AuthRepository.minPasswordLength
        ? 1
        : score.clamp(1, 4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            for (var i = 0; i < 4; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 5),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < segments
                        ? color
                        : colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Password strength: $_label',
          style: theme.textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CompactBrandHeader extends StatelessWidget {
  const _CompactBrandHeader({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? const <Color>[Color(0xFF0F4C46), Color(0xFF0D9488)]
                  : const <Color>[Color(0xFF0F766E), Color(0xFF0D9488)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.health_and_safety_rounded,
            size: 38,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Health Record Locker',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Your personal, offline health record locker.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 540),
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const <Color>[Color(0xFF0B3B37), Color(0xFF0F5F58)]
              : const <Color>[Color(0xFF0F766E), Color(0xFF0D9488)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(38),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.health_and_safety_rounded,
                      color: Colors.white,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Health Record Locker',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 42),
              Text(
                'Your health records, private and always within reach.',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.18,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Securely organize reports, prescriptions, and medical history — all stored locally on this device.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: Colors.white.withAlpha(225),
                  height: 1.45,
                ),
              ),
            ],
          ),
          Column(
            children: const <Widget>[
              _SecurityFeature(
                icon: Icons.lock_outline_rounded,
                title: 'Protected credentials',
                description:
                    'Passwords are salted, hashed, and never stored as plain text.',
              ),
              SizedBox(height: 16),
              _SecurityFeature(
                icon: Icons.shield_outlined,
                title: 'Private by design',
                description:
                    'Your account and health records stay on this device.',
              ),
              SizedBox(height: 16),
              _SecurityFeature(
                icon: Icons.offline_pin_outlined,
                title: 'Works offline',
                description: 'Open your records anytime, without an internet connection.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SecurityFeature extends StatelessWidget {
  const _SecurityFeature({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(32),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withAlpha(210),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OfflineFooter extends StatelessWidget {
  const _OfflineFooter();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(
          Icons.offline_pin_outlined,
          size: 16,
          color: colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Offline-first account stored locally on this device.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
