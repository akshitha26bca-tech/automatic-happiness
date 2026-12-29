import 'package:flutter/material.dart';

import '../models/local_user.dart';
import '../services/auth_repository.dart';
import '../state/auth_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/responsive_layout.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.authController,
    this.embedded = false,
  });

  final AuthController authController;

  /// When true the screen renders inside the app shell (Profile tab) without
  /// its own [Scaffold] or [AppBar].
  final bool embedded;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _allergiesController;
  late final TextEditingController _emergencyNameController;
  late final TextEditingController _emergencyPhoneController;

  DateTime? _dateOfBirth;
  String _bloodGroup = '';

  @override
  void initState() {
    super.initState();
    final user = widget.authController.currentUser;
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _allergiesController = TextEditingController(text: user?.allergies ?? '');
    _emergencyNameController =
        TextEditingController(text: user?.emergencyContactName ?? '');
    _emergencyPhoneController =
        TextEditingController(text: user?.emergencyContactPhone ?? '');
    _dateOfBirth = user?.dateOfBirth;
    _bloodGroup = user?.bloodGroup ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _allergiesController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Select date of birth',
    );
    if (picked != null) {
      setState(() {
        _dateOfBirth = picked;
      });
    }
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final success = await widget.authController.updateProfile(
      fullName: _nameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      dateOfBirth: _dateOfBirth,
      clearDateOfBirth: _dateOfBirth == null,
      bloodGroup: _bloodGroup,
      allergies: _allergiesController.text,
      emergencyContactName: _emergencyNameController.text,
      emergencyContactPhone: _emergencyPhoneController.text,
    );

    if (!mounted) return;
    if (success) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Profile updated successfully.')),
      );
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();
    var obscureCurrent = true;
    var obscureNew = true;
    String? dialogError;
    var isSaving = false;

    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Change Password'),
          scrollable: true,
          content: SizedBox(
            width: 400,
            child: Form(
              key: dialogFormKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (dialogError != null) ...<Widget>[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(dialogContext)
                            .colorScheme
                            .errorContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        dialogError!,
                        style: TextStyle(
                          color: Theme.of(dialogContext)
                              .colorScheme
                              .onErrorContainer,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: currentCtrl,
                    obscureText: obscureCurrent,
                    decoration: InputDecoration(
                      labelText: 'Current password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setDialogState(() {
                            obscureCurrent = !obscureCurrent;
                          });
                        },
                        icon: Icon(
                          obscureCurrent
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    onChanged: (_) {
                      if (dialogError != null) {
                        setDialogState(() {
                          dialogError = null;
                        });
                      }
                    },
                    validator: (value) => AuthRepository.validatePassword(
                      value,
                      forRegistration: false,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: newCtrl,
                    obscureText: obscureNew,
                    decoration: InputDecoration(
                      labelText: 'New password',
                      helperText:
                          'At least ${AuthRepository.minPasswordLength} characters, including a letter.',
                      prefixIcon: const Icon(Icons.password_rounded),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setDialogState(() {
                            obscureNew = !obscureNew;
                          });
                        },
                        icon: Icon(
                          obscureNew
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    onChanged: (_) {
                      if (dialogError != null) {
                        setDialogState(() {
                          dialogError = null;
                        });
                      }
                    },
                    validator: (value) =>
                        AuthRepository.validatePassword(value),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirmCtrl,
                    obscureText: obscureNew,
                    decoration: const InputDecoration(
                      labelText: 'Confirm new password',
                      prefixIcon: Icon(Icons.verified_user_outlined),
                    ),
                    onChanged: (_) {
                      if (dialogError != null) {
                        setDialogState(() {
                          dialogError = null;
                        });
                      }
                    },
                    validator: (value) =>
                        AuthRepository.validateConfirmPassword(
                      value,
                      newCtrl.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed:
                  isSaving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!(dialogFormKey.currentState?.validate() ?? false)) {
                        return;
                      }
                      setDialogState(() {
                        isSaving = true;
                        dialogError = null;
                      });
                      final error = await widget.authController.changePassword(
                        currentPassword: currentCtrl.text,
                        newPassword: newCtrl.text,
                      );
                      if (!dialogContext.mounted) return;
                      if (error != null) {
                        setDialogState(() {
                          isSaving = false;
                          dialogError = error;
                        });
                        return;
                      }
                      Navigator.of(dialogContext).pop();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Password changed successfully.'),
                        ),
                      );
                    },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );

    currentCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently deletes your local profile and all health records saved under this account on this device.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    final navigator = Navigator.of(context);
    await widget.authController.deleteCurrentAccount();
    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final user = widget.authController.currentUser;
        if (user == null) {
          if (widget.embedded) {
            return const Center(child: Text('No signed-in user.'));
          }
          return Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: const Center(child: Text('No signed-in user.')),
          );
        }

        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final cardColor = theme.cardColor;
        final isSubmitting = widget.authController.isSubmitting;
        final errorMessage = widget.authController.errorMessage;
        final age = user.age;
        final horizontalPadding = AppLayout.horizontalPadding(context);
        final bottomPadding = widget.embedded &&
                !AppLayout.usesWideNavigation(context)
            ? 96.0
            : 40.0;

        final content = Form(
            key: _formKey,
            child: SingleChildScrollView(
              key: const ValueKey<String>('profile-screen-list'),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                AppSpacing.md,
                horizontalPadding,
                bottomPadding,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                if (widget.embedded) ...<Widget>[
                  const PageHeading(
                    title: 'My Profile',
                    subtitle:
                        'Manage your personal details, health information, and local account security.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: colorScheme.primaryContainer,
                          foregroundColor: colorScheme.onPrimaryContainer,
                          child: Text(
                            user.initials,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                user.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: <Widget>[
                                  _ProfilePill(
                                    label:
                                        'Joined ${DateFormatter.formatShortDate(user.createdAt)}',
                                  ),
                                  if (user.bloodGroup.isNotEmpty)
                                    _ProfilePill(
                                      label: 'Blood ${user.bloodGroup}',
                                      highlight: true,
                                    ),
                                  if (age != null)
                                    _ProfilePill(label: '$age yrs'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (errorMessage != null) ...<Widget>[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            errorMessage,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Text(
                  'Personal details',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        ResponsiveFieldPair(
                          runSpacing: 14,
                          first: TextFormField(
                            key: const ValueKey<String>('profile-name-field'),
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            onChanged: (_) =>
                                widget.authController.clearError(),
                            decoration: const InputDecoration(
                              labelText: 'Full name *',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().length < 2) {
                                return 'Please enter your full name.';
                              }
                              return null;
                            },
                          ),
                          second: TextFormField(
                            key: const ValueKey<String>('profile-email-field'),
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            onChanged: (_) =>
                                widget.authController.clearError(),
                            decoration: const InputDecoration(
                              labelText: 'Email address *',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                            validator: (value) {
                              if (value == null ||
                                  !AuthRepository.isValidEmail(value)) {
                                return 'Enter a valid email address.';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        ResponsiveFieldPair(
                          runSpacing: 14,
                          first: TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Phone number (optional)',
                              hintText: 'e.g. +91 98765 43210',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          second: InkWell(
                            onTap: _pickDateOfBirth,
                            borderRadius: BorderRadius.circular(14),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Date of birth (optional)',
                                prefixIcon: const Icon(Icons.cake_outlined),
                                suffixIcon: _dateOfBirth != null
                                    ? IconButton(
                                        tooltip: 'Clear date of birth',
                                        onPressed: () {
                                          setState(() {
                                            _dateOfBirth = null;
                                          });
                                        },
                                        icon: const Icon(Icons.close_rounded),
                                      )
                                    : const Icon(
                                        Icons.calendar_today_outlined,
                                      ),
                              ),
                              child: Text(
                                _dateOfBirth != null
                                    ? DateFormatter.formatShortDate(
                                        _dateOfBirth!,
                                      )
                                    : 'Tap to select date',
                                style: TextStyle(
                                  color: _dateOfBirth != null
                                      ? colorScheme.onSurface
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Health & emergency info',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Blood group',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            ChoiceChip(
                              label: const Text('Not set'),
                              selected: _bloodGroup.isEmpty,
                              onSelected: (_) {
                                setState(() {
                                  _bloodGroup = '';
                                });
                              },
                            ),
                            ...LocalUser.bloodGroups.map(
                              (group) => ChoiceChip(
                                label: Text(group),
                                selected: _bloodGroup == group,
                                onSelected: (_) {
                                  setState(() {
                                    _bloodGroup =
                                        _bloodGroup == group ? '' : group;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _allergiesController,
                          maxLines: 3,
                          minLines: 2,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Known allergies (optional)',
                            hintText: 'e.g. Penicillin, peanuts, dust...',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ResponsiveFieldPair(
                          runSpacing: 14,
                          first: TextFormField(
                            controller: _emergencyNameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Emergency contact name (optional)',
                              prefixIcon:
                                  Icon(Icons.contact_emergency_outlined),
                            ),
                          ),
                          second: TextFormField(
                            controller: _emergencyPhoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Emergency contact phone (optional)',
                              prefixIcon: Icon(Icons.phone_in_talk_outlined),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: isSubmitting ? null : _saveProfile,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_rounded),
                  label: const Text('Save Profile'),
                ),
                const SizedBox(height: 24),
                Text(
                  'Account & security',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  child: Column(
                    children: <Widget>[
                      ListTile(
                        leading: const Icon(Icons.password_rounded),
                        title: const Text('Change password'),
                        subtitle: const Text('Update your local sign-in password'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _showChangePasswordDialog,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Icon(
                          Icons.delete_forever_outlined,
                          color: colorScheme.error,
                        ),
                        title: Text(
                          'Delete account',
                          style: TextStyle(color: colorScheme.error),
                        ),
                        subtitle: const Text(
                          'Remove this profile and its local records',
                        ),
                        onTap: _confirmDeleteAccount,
                      ),
                    ],
                  ),
                ),
                      ],
                    ),
                  ),
                ),
              ),
            );

        if (widget.embedded) {
          return content;
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('My Profile'),
          ),
          body: content,
        );
      },
    );
  }
}

class _ProfilePill extends StatelessWidget {
  const _ProfilePill({
    required this.label,
    this.highlight = false,
  });

  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlight
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: highlight
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
