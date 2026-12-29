import 'package:flutter/material.dart';

import '../models/health_category.dart';
import '../models/health_record.dart';
import '../navigation/app_destination.dart';
import '../state/auth_controller.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/app_card.dart';
import '../widgets/record_card.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/stat_tile.dart';
import 'category_detail_screen.dart';
import 'record_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.authController,
    required this.onNavigate,
    required this.onAddRecord,
    required this.onAddRecordInCategory,
  });

  final LockerController controller;
  final AuthController authController;
  final ValueChanged<AppDestination> onNavigate;
  final VoidCallback onAddRecord;
  final ValueChanged<HealthCategory> onAddRecordInCategory;

  String _greetingName() {
    final user = authController.currentUser;
    if (user == null) return 'there';
    final parts = user.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'there';
    return parts.first;
  }

  void _openRecord(BuildContext context, HealthRecord record) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => RecordDetailScreen(
          controller: controller,
          recordId: record.id,
        ),
      ),
    );
  }

  void _openCategory(BuildContext context, HealthCategory category) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => CategoryDetailScreen(
          controller: controller,
          category: category,
          onAddRecord: () => onAddRecordInCategory(category),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final horizontalPadding = AppLayout.horizontalPadding(context);
    final isCompact = !AppLayout.usesWideNavigation(context);
    final user = authController.currentUser;
    final recent = controller.recentRecords;
    final bottomPadding = isCompact ? 96.0 : 40.0;

    return SingleChildScrollView(
      key: const ValueKey<String>('dashboard-screen'),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        AppSpacing.xl,
        horizontalPadding,
        bottomPadding,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _WelcomeCard(
                greetingName: _greetingName(),
                fullName: user?.fullName ?? 'Health Record Locker',
                initials: user?.initials ?? 'H',
                totalRecords: controller.totalCount,
                latestRecord: controller.latestRecordDate,
              ),
              const SizedBox(height: AppSpacing.xxl),
              const _SectionTitle(
                title: 'Health overview',
                subtitle: 'A quick snapshot of the records saved on this device.',
              ),
              const SizedBox(height: AppSpacing.md),
              ResponsiveCardGrid(
                minItemWidth: 150,
                maxColumns: 4,
                spacing: AppSpacing.md,
                children: <Widget>[
                  StatTile(
                    icon: Icons.folder_copy_outlined,
                    label: 'Total records',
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
                    label: 'Categories used',
                    value:
                        '${controller.categoriesUsedCount}/${HealthCategory.values.length}',
                    accentColor: const Color(0xFF2563EB),
                  ),
                  StatTile(
                    icon: Icons.history_edu_outlined,
                    label: 'Medical history',
                    value: '${controller.historyCount}',
                    accentColor: const Color(0xFF7C3AED),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              const _SectionTitle(
                title: 'Quick actions',
                subtitle: 'Jump straight to what you need.',
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  FilledButton.icon(
                    key: const ValueKey<String>('dashboard-action-add-record'),
                    onPressed: onAddRecord,
                    icon: const Icon(Icons.add_rounded, size: 19),
                    label: const Text('Add Record'),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey<String>('dashboard-action-search'),
                    onPressed: () => onNavigate(AppDestination.search),
                    icon: const Icon(Icons.search_rounded, size: 19),
                    label: const Text('Search Records'),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey<String>(
                      'dashboard-action-all-records',
                    ),
                    onPressed: () => onNavigate(AppDestination.allRecords),
                    icon: const Icon(Icons.folder_copy_outlined, size: 19),
                    label: const Text('All Records'),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey<String>('dashboard-action-categories'),
                    onPressed: () => onNavigate(AppDestination.categories),
                    icon: const Icon(Icons.grid_view_outlined, size: 19),
                    label: const Text('Categories'),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey<String>('dashboard-action-profile'),
                    onPressed: () => onNavigate(AppDestination.profile),
                    icon: const Icon(Icons.person_outline_rounded, size: 19),
                    label: const Text('Profile'),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey<String>('dashboard-action-settings'),
                    onPressed: () => onNavigate(AppDestination.settings),
                    icon: const Icon(Icons.settings_outlined, size: 19),
                    label: const Text('Settings'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              _SectionTitle(
                title: 'Recently added',
                subtitle: 'The latest records updated in your locker.',
                action: TextButton(
                  key: const ValueKey<String>('dashboard-view-all-records'),
                  onPressed: () => onNavigate(AppDestination.allRecords),
                  child: const Text('View all'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (recent.isEmpty)
                _EmptyRecentCard(onAddRecord: onAddRecord)
              else
                ResponsiveCardGrid(
                  minItemWidth: 330,
                  maxColumns: 2,
                  spacing: AppSpacing.md,
                  children: recent
                      .map(
                        (record) => RecordCard(
                          key: ValueKey<String>(
                            'dashboard-recent-${record.id}',
                          ),
                          record: record,
                          onTap: () => _openRecord(context, record),
                          onTogglePin: () => controller.togglePin(record.id),
                        ),
                      )
                      .toList(),
                ),
              const SizedBox(height: AppSpacing.xxl),
              _SectionTitle(
                title: 'Document categories',
                subtitle: 'Browse records grouped like local folders.',
                action: TextButton(
                  key: const ValueKey<String>('dashboard-view-all-categories'),
                  onPressed: () => onNavigate(AppDestination.categories),
                  child: const Text('View all'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ResponsiveCardGrid(
                minItemWidth: 150,
                maxColumns: 4,
                spacing: AppSpacing.md,
                children: HealthCategory.values
                    .map(
                      (category) => _CategoryTile(
                        key: ValueKey<String>(
                          'dashboard-category-${category.id}',
                        ),
                        category: category,
                        count: controller.countForCategory(category),
                        onTap: () => _openCategory(context, category),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              Text(
                'Everything is stored offline on this device. Use Settings to export a backup at any time.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({
    required this.greetingName,
    required this.fullName,
    required this.initials,
    required this.totalRecords,
    required this.latestRecord,
  });

  final String greetingName;
  final String fullName;
  final String initials;
  final int totalRecords;
  final DateTime? latestRecord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const <Color>[Color(0xFF0B4F4A), Color(0xFF0C3B5E)]
              : const <Color>[Color(0xFF0F766E), Color(0xFF0C4A6E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: isDark
            ? const <BoxShadow>[]
            : <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF0F766E).withAlpha(46),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 560;
          final textColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Welcome, $greetingName',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your health records are organized, private, and always within reach on this device.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withAlpha(228),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(34),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withAlpha(42)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Stored offline on this device',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(34),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withAlpha(42)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.folder_copy_outlined,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          totalRecords == 1
                              ? '1 record saved'
                              : '$totalRecords records saved',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (latestRecord != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  'Latest record: ${DateFormatter.formatShortDate(latestRecord!)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withAlpha(205),
                  ),
                ),
              ],
            ],
          );

          if (isNarrow) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: textColumn,
            );
          }

          return Padding(
            padding: const EdgeInsets.all(26),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(child: textColumn),
                const SizedBox(width: AppSpacing.xl),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 68,
                      height: 68,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(38),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withAlpha(66)),
                      ),
                      child: Text(
                        initials,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: Text(
                        fullName,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white.withAlpha(220),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (action != null) ...<Widget>[
          const SizedBox(width: 8),
          action!,
        ],
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    super.key,
    required this.category,
    required this.count,
    required this.onTap,
  });

  final HealthCategory category;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = category.accentColor;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      borderRadius: AppRadius.lg,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withAlpha(isDark ? 62 : 24),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              category.icon,
              size: 20,
              color: isDark ? Colors.white : accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  category.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  count == 1 ? '1 record' : '$count records',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRecentCard extends StatelessWidget {
  const _EmptyRecentCard({required this.onAddRecord});

  final VoidCallback onAddRecord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.note_add_outlined,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No health records yet',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Add your first lab report, prescription, scan, or vaccine card to see it here.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const ValueKey<String>('dashboard-empty-add-record'),
            onPressed: onAddRecord,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add your first record'),
          ),
        ],
      ),
    );
  }
}
