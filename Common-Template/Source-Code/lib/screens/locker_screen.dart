import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/health_category.dart';
import '../state/auth_controller.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/stat_tile.dart';
import 'medical_history_screen.dart';
import 'profile_screen.dart';
import 'record_detail_screen.dart';

class LockerScreen extends StatelessWidget {
  const LockerScreen({
    super.key,
    required this.controller,
    required this.authController,
    required this.onAddRecord,
    this.embedded = false,
    this.onOpenProfile,
  });

  final LockerController controller;
  final AuthController authController;
  final VoidCallback onAddRecord;

  /// When true the screen is rendered inside the app shell (Settings tab)
  /// instead of as a standalone pushed route.
  final bool embedded;

  /// Called when the embedded "Manage Profile" action is tapped.
  final VoidCallback? onOpenProfile;

  void _openProfile(BuildContext context) {
    if (embedded && onOpenProfile != null) {
      onOpenProfile!();
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => ProfileScreen(authController: authController),
      ),
    );
  }

  Future<void> _showExportDialog(BuildContext context) async {
    final json = controller.exportRecordsJson();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Export Locker JSON'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Copy this JSON backup to save or transfer your ${controller.totalCount} indexed records and ${controller.historyCount} medical history ${controller.historyCount == 1 ? 'entry' : 'entries'}.',
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: SingleChildScrollView(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(dialogContext)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(
                      json,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: json));
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('JSON backup copied to clipboard.'),
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy JSON'),
          ),
        ],
      ),
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final textController = TextEditingController();
    var replaceAll = false;
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Import Locker JSON'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  controller: textController,
                  maxLines: 8,
                  minLines: 5,
                  decoration: InputDecoration(
                    hintText: 'Paste exported JSON here...',
                    errorText: errorText,
                  ),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: replaceAll,
                  onChanged: (value) {
                    setDialogState(() {
                      replaceAll = value ?? false;
                    });
                  },
                  title: const Text('Replace existing records'),
                  subtitle: const Text(
                    'When unchecked, records and history merge by ID.',
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final raw = textController.text.trim();
                if (raw.isEmpty) {
                  setDialogState(() {
                    errorText = 'Please paste JSON data first.';
                  });
                  return;
                }
                try {
                  final messenger = ScaffoldMessenger.of(context);
                  final count = await controller.importRecordsJson(
                    raw,
                    replaceAll: replaceAll,
                  );
                  if (!dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        count == 0
                            ? 'No records found in JSON.'
                            : 'Imported $count ${count == 1 ? 'record' : 'records'}.',
                      ),
                    ),
                  );
                } catch (_) {
                  setDialogState(() {
                    errorText = 'Invalid JSON format.';
                  });
                }
              },
              child: const Text('Import'),
            ),
          ],
        ),
      ),
    );

    textController.dispose();
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all records?'),
        content: const Text(
          'This removes every record stored in this local Health Record Locker.',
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
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await controller.clearAllRecords();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All records cleared.')),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your records remain safely stored locally on this device for your account.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await authController.logout();
  }

  Widget _card(BuildContext context, {required Widget child}) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.cardColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final latestDate = controller.latestRecordDate;
    final recent = controller.recentRecords;
    final user = authController.currentUser;
    final horizontalPadding = AppLayout.horizontalPadding(context);
    final isWideScreen = AppLayout.usesWideNavigation(context);
    final title = embedded ? 'Settings' : 'Locker';
    final subtitle = embedded
        ? 'Account, local storage, appearance, and offline backup tools.'
        : 'Account, local directory summary, and offline backup tools.';

    return SingleChildScrollView(
      key: const ValueKey<String>('settings-screen'),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        AppSpacing.xl,
        horizontalPadding,
        isWideScreen ? 40 : 96,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeading(title: title, subtitle: subtitle),
                if (user != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  _card(
                    context,
                    child: Column(
                      children: <Widget>[
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: colorScheme.primaryContainer,
                            foregroundColor: colorScheme.onPrimaryContainer,
                            child: Text(
                              user.initials,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          title: Text(
                            user.fullName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            user.bloodGroup.isNotEmpty
                                ? '${user.email} • Blood ${user.bloodGroup}'
                                : user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _openProfile(context),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                TextButton.icon(
                                  onPressed: () => _openProfile(context),
                                  icon: const Icon(
                                    Icons.manage_accounts_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Manage Profile'),
                                ),
                                TextButton.icon(
                                  onPressed: () => _confirmSignOut(context),
                                  icon: const Icon(Icons.logout_rounded, size: 18),
                                  label: const Text('Sign Out'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ResponsiveCardGrid(
                  minItemWidth: 140,
                  maxColumns: 3,
                  spacing: AppSpacing.md,
                  children: <Widget>[
                    StatTile(
                      icon: Icons.folder_copy_outlined,
                      label: 'Records',
                      value: '${controller.totalCount}',
                    ),
                    StatTile(
                      icon: Icons.push_pin_outlined,
                      label: 'Pinned',
                      value: '${controller.pinnedCount}',
                      accentColor: const Color(0xFFC2410C),
                    ),
                    StatTile(
                      icon: Icons.grid_view_outlined,
                      label: 'Categories',
                      value:
                          '${controller.categoriesUsedCount}/${HealthCategory.values.length}',
                      accentColor: const Color(0xFF2563EB),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer
                        .withAlpha(isDark ? 120 : 150),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.verified_user_outlined,
                        color: colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Offline-first local storage',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              latestDate != null
                                  ? '${controller.totalAttachmentsCount} uploaded ${controller.totalAttachmentsCount == 1 ? 'report' : 'reports'} stored locally. Latest record dated ${DateFormatter.formatShortDate(latestDate)}.'
                                  : 'Stored strictly on this device — no cloud sync required.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (recent.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Recently updated',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _card(
                    context,
                    child: Column(
                      children: <Widget>[
                        for (var i = 0; i < recent.length; i++) ...<Widget>[
                          ListTile(
                            leading: Icon(
                              recent[i].category.icon,
                              color: recent[i].category.accentColor,
                            ),
                            title: Text(
                              recent[i].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${recent[i].category.label} • ${DateFormatter.formatShortDate(recent[i].recordDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (context) => RecordDetailScreen(
                                    controller: controller,
                                    recordId: recent[i].id,
                                  ),
                                ),
                              );
                            },
                          ),
                          if (i < recent.length - 1)
                            const Divider(height: 1, indent: 16, endIndent: 16),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Appearance',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                _card(
                  context,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedButton<ThemeMode>(
                        segments: const <ButtonSegment<ThemeMode>>[
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto_outlined, size: 18),
                            label: Text('System'),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_outlined, size: 18),
                            label: Text('Light'),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_outlined, size: 18),
                            label: Text('Dark'),
                          ),
                        ],
                        selected: <ThemeMode>{controller.themeMode},
                        onSelectionChanged: (selection) {
                          controller.setThemeMode(selection.first);
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Backup & directory tools',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                _card(
                  context,
                  child: Column(
                    children: <Widget>[
                      ListTile(
                        leading:
                            const Icon(Icons.add_circle_outline_rounded),
                        title: const Text('Add a new record'),
                        subtitle: const Text('Index another report or prescription'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: onAddRecord,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.history_edu_outlined),
                        title: const Text('Medical history'),
                        subtitle: Text(
                          '${controller.historyCount} saved ${controller.historyCount == 1 ? 'entry' : 'entries'} (${controller.allergyHistoryCount} allergies)',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (context) =>
                                  MedicalHistoryScreen(controller: controller),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.upload_outlined),
                        title: const Text('Export records as JSON'),
                        subtitle:
                            const Text('Copy a backup snapshot to clipboard'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _showExportDialog(context),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.download_outlined),
                        title: const Text('Import records from JSON'),
                        subtitle: const Text('Merge or restore a saved backup'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _showImportDialog(context),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.restore_rounded),
                        title: const Text('Restore sample records'),
                        subtitle: const Text('Add missing demo health entries'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          final added = await controller.restoreSampleRecords();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                added == 0
                                    ? 'All sample records are already present.'
                                    : 'Added $added sample ${added == 1 ? 'record' : 'records'}.',
                              ),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Icon(
                          Icons.delete_sweep_outlined,
                          color: colorScheme.error,
                        ),
                        title: Text(
                          'Clear all records',
                          style: TextStyle(color: colorScheme.error),
                        ),
                        subtitle: const Text(
                          'Remove every record and history entry from local storage',
                        ),
                        onTap: controller.totalCount == 0
                            ? null
                            : () => _confirmClearAll(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    );
  }
}
