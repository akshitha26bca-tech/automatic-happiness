import 'package:flutter/material.dart';

import '../models/health_category.dart';
import '../models/health_record.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../widgets/empty_state.dart';
import '../widgets/record_card.dart';
import '../widgets/responsive_layout.dart';
import 'record_detail_screen.dart';

enum _SearchDateFilter {
  all('All dates'),
  today('Today'),
  thisMonth('This month'),
  thisYear('This year');

  const _SearchDateFilter(this.label);

  final String label;
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.controller,
    required this.onAddRecord,
  });

  final LockerController controller;
  final VoidCallback onAddRecord;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  HealthCategory? _selectedCategory;
  _SearchDateFilter _dateFilter = _SearchDateFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = null;
      _dateFilter = _SearchDateFilter.all;
    });
  }

  static bool _matchesDateFilter(
    DateTime recordDate,
    _SearchDateFilter filter,
    DateTime now,
  ) {
    switch (filter) {
      case _SearchDateFilter.all:
        return true;
      case _SearchDateFilter.today:
        return recordDate.year == now.year &&
            recordDate.month == now.month &&
            recordDate.day == now.day;
      case _SearchDateFilter.thisMonth:
        return recordDate.year == now.year && recordDate.month == now.month;
      case _SearchDateFilter.thisYear:
        return recordDate.year == now.year;
    }
  }

  void _openDetail(HealthRecord record) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => RecordDetailScreen(
          controller: widget.controller,
          recordId: record.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final horizontalPadding = AppLayout.horizontalPadding(context);
    final bottomPadding = AppLayout.usesWideNavigation(context) ? 40.0 : 96.0;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final allRecords = widget.controller.allRecords;
        final now = DateTime.now();
        final filtered = allRecords.where((record) {
          if (_selectedCategory != null &&
              record.category != _selectedCategory) {
            return false;
          }
          if (!_matchesDateFilter(record.recordDate, _dateFilter, now)) {
            return false;
          }
          return record.matchesQuery(_query);
        }).toList()
          ..sort((a, b) {
            final dateCompare = b.recordDate.compareTo(a.recordDate);
            if (dateCompare != 0) return dateCompare;
            return a.title.toLowerCase().compareTo(b.title.toLowerCase());
          });

        final hasActiveFilter = _query.trim().isNotEmpty ||
            _selectedCategory != null ||
            _dateFilter != _SearchDateFilter.all;
        final trimmedQuery = _query.trim();

        return SingleChildScrollView(
          key: const ValueKey<String>('search-screen'),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            AppSpacing.xl,
            horizontalPadding,
            bottomPadding,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                const PageHeading(
                  title: 'Search',
                  subtitle:
                      'Find records by title, hospital, doctor, category, or date — results update instantly.',
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  key: const ValueKey<String>('search-screen-field'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) {
                    setState(() {
                      _query = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText:
                        'Search title, hospital, doctor, category, or date...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _query = '';
                              });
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
                      label: Text('All (${allRecords.length})'),
                      selected: _selectedCategory == null,
                      onSelected: (_) {
                        setState(() {
                          _selectedCategory = null;
                        });
                      },
                    ),
                    ...HealthCategory.values.map((category) {
                      final count =
                          widget.controller.countForCategory(category);
                      final isSelected = _selectedCategory == category;
                      return ChoiceChip(
                        avatar: Icon(
                          category.icon,
                          size: 16,
                          color: isSelected
                              ? colorScheme.onSecondaryContainer
                              : category.accentColor,
                        ),
                        label: Text('${category.label} ($count)'),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() {
                            _selectedCategory =
                                isSelected ? null : category;
                          });
                        },
                      );
                    }),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _SearchDateFilter.values
                      .map(
                        (filter) => ChoiceChip(
                          key: ValueKey<String>(
                            'search-date-filter-${filter.name}',
                          ),
                          avatar: const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                          ),
                          label: Text(filter.label),
                          selected: _dateFilter == filter,
                          onSelected: (_) {
                            setState(() {
                              _dateFilter = filter;
                            });
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        hasActiveFilter
                            ? 'Showing ${filtered.length} of ${allRecords.length} ${allRecords.length == 1 ? 'record' : 'records'}'
                            : '${filtered.length} ${filtered.length == 1 ? 'record' : 'records'} in your locker',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (hasActiveFilter)
                      TextButton.icon(
                        onPressed: _clearFilters,
                        icon: const Icon(
                          Icons.filter_alt_off_outlined,
                          size: 16,
                        ),
                        label: const Text('Clear'),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (filtered.isEmpty)
                  allRecords.isEmpty
                      ? EmptyState(
                          icon: Icons.folder_open_rounded,
                          title: 'No records to search yet',
                          message:
                              'Add your first lab report, prescription, scan, or vaccine card, then search it here.',
                          actionLabel: 'Add Record',
                          onAction: widget.onAddRecord,
                        )
                      : EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No matching records',
                          message: trimmedQuery.isNotEmpty
                              ? 'No records match "$trimmedQuery". Try a simpler keyword or clear the filters.'
                              : 'No records match these filters yet. Try a broader date or category filter.',
                          actionLabel: 'Clear filters',
                          onAction: _clearFilters,
                        )
                else
                  ResponsiveCardGrid(
                    minItemWidth: 360,
                    maxColumns: 2,
                    spacing: AppSpacing.md,
                    children: filtered
                        .map(
                          (record) => RecordCard(
                            key: ValueKey<String>(
                              'search-result-${record.id}',
                            ),
                            record: record,
                            onTap: () => _openDetail(record),
                            onTogglePin: () =>
                                widget.controller.togglePin(record.id),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
