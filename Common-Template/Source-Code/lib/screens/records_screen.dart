import 'package:flutter/material.dart';

import '../models/health_category.dart';
import '../models/health_record.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/record_card.dart';
import '../widgets/responsive_layout.dart';
import 'blood_tests_screen.dart';
import 'imaging_scans_screen.dart';
import 'medical_history_screen.dart';
import 'prescriptions_screen.dart';
import 'record_detail_screen.dart';
import 'record_form_screen.dart';

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({
    super.key,
    required this.controller,
    required this.onAddRecord,
  });

  final LockerController controller;
  final VoidCallback onAddRecord;

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController =
        TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _syncSearchField() {
    if (_searchController.text != widget.controller.searchQuery) {
      _searchController.value = TextEditingValue(
        text: widget.controller.searchQuery,
        selection: TextSelection.collapsed(
          offset: widget.controller.searchQuery.length,
        ),
      );
    }
  }

  Future<void> _openDetail(HealthRecord record) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => RecordDetailScreen(
          controller: widget.controller,
          recordId: record.id,
        ),
      ),
    );
  }

  Future<void> _openEdit(HealthRecord record) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => RecordFormScreen(
          controller: widget.controller,
          existingRecord: record,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(HealthRecord record) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete record?'),
        content: Text(
          'Remove "${record.title}" from your local Health Record Locker? '
          'This cannot be undone.',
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await widget.controller.deleteRecord(record.id);
      messenger.showSnackBar(
        const SnackBar(content: Text('Health record deleted.')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not delete health record. Please try again.'),
        ),
      );
    }
  }

  void _openScreen(Widget screen) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    _syncSearchField();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final filtered = controller.filteredRecords;
    final hasActiveFilter = controller.searchQuery.trim().isNotEmpty ||
        controller.selectedCategory != null;
    final showSections = !hasActiveFilter &&
        controller.sortOption == RecordSortOption.pinnedFirst;

    final pinnedRecords = showSections
        ? filtered.where((record) => record.isPinned).toList()
        : const <HealthRecord>[];
    final regularRecords = showSections
        ? filtered.where((record) => !record.isPinned).toList()
        : filtered;

    final horizontalPadding = AppLayout.horizontalPadding(context);
    final bottomPadding =
        AppLayout.usesWideNavigation(context) ? 40.0 : 108.0;

    return SingleChildScrollView(
      key: const ValueKey<String>('records-screen'),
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PageHeading(
                title: 'All Records',
                subtitle:
                    'Every lab report, prescription, scan, and document saved in your locker.',
                trailing: PopupMenuButton<RecordSortOption>(
                  key: const ValueKey<String>('records-sort-button'),
                  tooltip: 'Sort records',
                  initialValue: controller.sortOption,
                  onSelected: controller.setSortOption,
                  icon: const Icon(Icons.sort_rounded),
                  itemBuilder: (context) {
                    return RecordSortOption.values
                        .map(
                          (option) => PopupMenuItem<RecordSortOption>(
                            value: option,
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  controller.sortOption == option
                                      ? Icons.check_rounded
                                      : Icons.circle_outlined,
                                  size: 18,
                                  color: controller.sortOption == option
                                      ? colorScheme.primary
                                      : colorScheme.outline,
                                ),
                                const SizedBox(width: 10),
                                Text(option.label),
                              ],
                            ),
                          ),
                        )
                        .toList();
                  },
                ),
              ),
              if (controller.errorMessage != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.error_outline_rounded,
                        color: colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          controller.errorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: controller.initialize,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              _SummaryBanner(
                totalRecords: controller.totalCount,
                pinnedCount: controller.pinnedCount,
                categoryCount: controller.categoriesUsedCount,
                latestDate: controller.latestRecordDate,
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ActionChip(
                    avatar: Icon(
                      Icons.bloodtype_outlined,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    label: Text(
                      'Blood Test Reports (${controller.bloodTestRecords.length})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onPressed: () =>
                        _openScreen(BloodTestsScreen(controller: controller)),
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.medication_outlined,
                      size: 18,
                      color: Color(0xFF2563EB),
                    ),
                    label: Text(
                      'Prescriptions (${controller.prescriptionRecords.length})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onPressed: () =>
                        _openScreen(PrescriptionsScreen(controller: controller)),
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.medical_information_outlined,
                      size: 18,
                      color: Color(0xFF7C3AED),
                    ),
                    label: Text(
                      'X-Rays & Scans (${controller.imagingRecords.length})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onPressed: () =>
                        _openScreen(ImagingScansScreen(controller: controller)),
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.history_edu_outlined,
                      size: 18,
                      color: Color(0xFFC2410C),
                    ),
                    label: Text(
                      'Medical History (${controller.historyCount})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onPressed: () =>
                        _openScreen(MedicalHistoryScreen(controller: controller)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const ValueKey<String>('records-search-field'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: controller.setSearchQuery,
                decoration: InputDecoration(
                  hintText:
                      'Search title, hospital, doctor, category, or date...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: controller.searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            controller.setSearchQuery('');
                          },
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    label: Text('All (${controller.totalCount})'),
                    selected: controller.selectedCategory == null,
                    onSelected: (_) => controller.setSelectedCategory(null),
                  ),
                  ...HealthCategory.values.map((category) {
                    final count = controller.countForCategory(category);
                    final isSelected = controller.selectedCategory == category;
                    return ChoiceChip(
                      avatar: Icon(
                        category.icon,
                        size: 16,
                        color: isSelected
                            ? colorScheme.onPrimaryContainer
                            : category.accentColor,
                      ),
                      label: Text('${category.label} ($count)'),
                      selected: isSelected,
                      onSelected: (_) => controller.setSelectedCategory(
                        isSelected ? null : category,
                      ),
                    );
                  }),
                ],
              ),
              if (hasActiveFilter) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Showing ${filtered.length} of ${controller.totalCount} records',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: controller.clearFilters,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(
                        Icons.filter_alt_off_outlined,
                        size: 16,
                      ),
                      label: const Text('Clear'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (filtered.isEmpty)
                controller.totalCount == 0
                    ? EmptyState(
                        icon: Icons.folder_open_rounded,
                        title: 'Your locker is empty',
                        message:
                            'Tap "Add Record" to save your first lab report, prescription, scan, or vaccine card.',
                        actionLabel: 'Add first record',
                        onAction: widget.onAddRecord,
                      )
                    : EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matching records',
                        message:
                            'Try a simpler keyword or clear the active category filter.',
                        actionLabel: 'Clear filters',
                        onAction: controller.clearFilters,
                      )
              else ...<Widget>[
                if (pinnedRecords.isNotEmpty) ...<Widget>[
                  _SectionHeader(
                    icon: Icons.push_pin_rounded,
                    title: 'Pinned',
                    count: pinnedRecords.length,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ResponsiveCardGrid(
                    minItemWidth: 340,
                    maxColumns: 2,
                    spacing: AppSpacing.md,
                    children: pinnedRecords
                        .map(
                          (record) => RecordCard(
                            key: ValueKey<String>(
                              'record-card-${record.id}',
                            ),
                            record: record,
                            onTap: () => _openDetail(record),
                            onTogglePin: () => controller.togglePin(record.id),
                            onEdit: () => _openEdit(record),
                            onDelete: () => _confirmDelete(record),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
                if (regularRecords.isNotEmpty) ...<Widget>[
                  _SectionHeader(
                    icon: Icons.history_rounded,
                    title: showSections && pinnedRecords.isNotEmpty
                        ? 'Other records'
                        : hasActiveFilter
                            ? 'Results'
                            : 'Your records',
                    count: regularRecords.length,
                    subtitle: showSections
                        ? null
                        : 'Sorted by ${controller.sortOption.label.toLowerCase()}',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ResponsiveCardGrid(
                    minItemWidth: 340,
                    maxColumns: 2,
                    spacing: AppSpacing.md,
                    children: regularRecords
                        .map(
                          (record) => RecordCard(
                            key: ValueKey<String>(
                              'record-card-${record.id}',
                            ),
                            record: record,
                            onTap: () => _openDetail(record),
                            onTogglePin: () => controller.togglePin(record.id),
                            onEdit: () => _openEdit(record),
                            onDelete: () => _confirmDelete(record),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryBanner extends StatelessWidget {
  const _SummaryBanner({
    required this.totalRecords,
    required this.pinnedCount,
    required this.categoryCount,
    required this.latestDate,
  });

  final int totalRecords;
  final int pinnedCount;
  final int categoryCount;
  final DateTime? latestDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const <Color>[Color(0xFF0F4C46), Color(0xFF134E4A)]
              : const <Color>[Color(0xFF0F766E), Color(0xFF0D9488)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.lock_outline_rounded,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Stored offline on this device',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: Colors.white.withAlpha(225),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _BannerStat(
                  value: '$totalRecords',
                  label: totalRecords == 1 ? 'Record' : 'Records',
                ),
              ),
              const _BannerDivider(),
              Expanded(
                child: _BannerStat(
                  value: '$pinnedCount',
                  label: 'Pinned',
                ),
              ),
              const _BannerDivider(),
              Expanded(
                child: _BannerStat(
                  value: '$categoryCount',
                  label: 'Folders',
                ),
              ),
            ],
          ),
          if (latestDate != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              'Latest record dated ${DateFormatter.formatShortDate(latestDate!)}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: Colors.white.withAlpha(210),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BannerStat extends StatelessWidget {
  const _BannerStat({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            color: Colors.white.withAlpha(220),
          ),
        ),
      ],
    );
  }
}

class _BannerDivider extends StatelessWidget {
  const _BannerDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 34,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      color: Colors.white.withAlpha(55),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.count,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final int count;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 17, color: colorScheme.primary),
          const SizedBox(width: 7),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '($count)',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          if (subtitle != null)
            Flexible(
              child: Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
