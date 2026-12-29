import 'package:flutter/material.dart';

import '../models/blood_test_result.dart';
import '../models/health_category.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/stat_tile.dart';
import 'record_detail_screen.dart';
import 'record_form_screen.dart';

class BloodTestsScreen extends StatefulWidget {
  const BloodTestsScreen({
    super.key,
    required this.controller,
  });

  final LockerController controller;

  @override
  State<BloodTestsScreen> createState() => _BloodTestsScreenState();
}

class _BloodTestsScreenState extends State<BloodTestsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openNewBloodTest() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => RecordFormScreen(
          controller: widget.controller,
          initialCategory: HealthCategory.labReport,
        ),
      ),
    );
  }

  Color _statusColor(BloodResultStatus status, bool isDark) {
    switch (status) {
      case BloodResultStatus.normal:
        return isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857);
      case BloodResultStatus.low:
        return isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
      case BloodResultStatus.high:
        return isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
      case BloodResultStatus.borderline:
        return isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
      case BloodResultStatus.unknown:
        return isDark ? Colors.white70 : const Color(0xFF475569);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final isDark = theme.brightness == Brightness.dark;

        final allReports = widget.controller.bloodTestRecords;
        final filtered = allReports
            .where((record) => record.matchesQuery(_query))
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Blood Test Reports'),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _openNewBloodTest,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Blood Test'),
          ),
          body: SingleChildScrollView(
            padding: AppLayout.pagePadding(
              context,
              top: AppSpacing.sm,
              bottom: 100,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
              ResponsiveCardGrid(
                minItemWidth: 150,
                maxColumns: 3,
                children: <Widget>[
                  StatTile(
                    icon: Icons.science_outlined,
                    label: 'Reports',
                    value: '${allReports.length}',
                  ),
                  StatTile(
                    icon: Icons.bloodtype_outlined,
                    label: 'Markers',
                    value: '${widget.controller.totalBloodMarkersCount}',
                    accentColor: const Color(0xFF0F766E),
                  ),
                  StatTile(
                    icon: Icons.warning_amber_rounded,
                    label: 'Flagged',
                    value: '${widget.controller.flaggedBloodMarkersCount}',
                    accentColor: const Color(0xFFD97706),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _query = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search tests like Hemoglobin, HbA1c, Vitamin D...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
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
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                EmptyState(
                  icon: Icons.bloodtype_outlined,
                  title: _query.isNotEmpty
                      ? 'No matching blood tests'
                      : 'No blood test reports yet',
                  message: _query.isNotEmpty
                      ? 'Try searching another parameter or clearing the search.'
                      : 'Store CBC, Lipid Profile, HbA1c, Thyroid, and Vitamin reports with structured values and ranges.',
                  actionLabel:
                      _query.isNotEmpty ? 'Clear search' : 'Add Blood Test',
                  onAction: () {
                    if (_query.isNotEmpty) {
                      _searchController.clear();
                      setState(() {
                        _query = '';
                      });
                    } else {
                      _openNewBloodTest();
                    }
                  },
                )
              else
                ...filtered.map(
                  (record) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      margin: EdgeInsets.zero,
                      elevation: 0,
                      color: theme.cardColor,
                      surfaceTintColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: colorScheme.outlineVariant),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (context) => RecordDetailScreen(
                                controller: widget.controller,
                                recordId: record.id,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.bloodtype_outlined,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          record.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          DateFormatter.formatShortDate(
                                                record.recordDate,
                                              ) +
                                              (record.providerLabel.isNotEmpty
                                                  ? ' • ${record.providerLabel}'
                                                  : ''),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                              if (record.bloodTestResults.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: record.bloodTestResults.take(4).map(
                                    (marker) {
                                      final color = _statusColor(
                                        marker.status,
                                        isDark,
                                      );
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: color.withAlpha(isDark ? 48 : 22),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          '${marker.name}: ${marker.formattedValue}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: color,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      );
                                    },
                                  ).toList(),
                                ),
                                if (record.bloodTestResults.length > 4) ...<Widget>[
                                  const SizedBox(height: 6),
                                  Text(
                                    '+${record.bloodTestResults.length - 4} more markers',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ] else ...<Widget>[
                                const SizedBox(height: 8),
                                Text(
                                  'Tap to view details or add structured lab values.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
