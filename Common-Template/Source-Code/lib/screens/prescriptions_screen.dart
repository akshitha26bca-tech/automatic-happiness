import 'package:flutter/material.dart';

import '../models/health_category.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/stat_tile.dart';
import 'record_detail_screen.dart';
import 'record_form_screen.dart';

class PrescriptionsScreen extends StatefulWidget {
  const PrescriptionsScreen({
    super.key,
    required this.controller,
  });

  final LockerController controller;

  @override
  State<PrescriptionsScreen> createState() => _PrescriptionsScreenState();
}

class _PrescriptionsScreenState extends State<PrescriptionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _activeOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openNewPrescription() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => RecordFormScreen(
          controller: widget.controller,
          initialCategory: HealthCategory.prescription,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final isDark = theme.brightness == Brightness.dark;

        final allPrescriptions = widget.controller.prescriptionRecords;
        final filtered = allPrescriptions.where((record) {
          if (_activeOnly && record.activeMedicationsCount == 0) {
            return false;
          }
          return record.matchesQuery(_query);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Prescriptions'),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _openNewPrescription,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Prescription'),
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
                    icon: Icons.medication_outlined,
                    label: 'Prescriptions',
                    value: '${allPrescriptions.length}',
                    accentColor: const Color(0xFF2563EB),
                  ),
                  StatTile(
                    icon: Icons.vaccines_outlined,
                    label: 'Medicines',
                    value: '${widget.controller.totalMedicationsCount}',
                    accentColor: const Color(0xFF0F766E),
                  ),
                  StatTile(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'Active',
                    value: '${widget.controller.activeMedicationsCount}',
                    accentColor: const Color(0xFF15803D),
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
                  hintText: 'Search medicines, doctors, dosage, or instructions...',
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
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    label: Text('All (${allPrescriptions.length})'),
                    selected: !_activeOnly,
                    onSelected: (_) {
                      setState(() {
                        _activeOnly = false;
                      });
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Active meds only'),
                    selected: _activeOnly,
                    onSelected: (_) {
                      setState(() {
                        _activeOnly = !_activeOnly;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                EmptyState(
                  icon: Icons.medication_outlined,
                  title: _query.isNotEmpty || _activeOnly
                      ? 'No matching prescriptions'
                      : 'No prescriptions saved yet',
                  message: _query.isNotEmpty || _activeOnly
                      ? 'Try clearing the search or filter.'
                      : 'Save doctor prescriptions with medicine names, dosages, schedules, and instructions.',
                  actionLabel: _query.isNotEmpty || _activeOnly
                      ? 'Clear filters'
                      : 'Add Prescription',
                  onAction: () {
                    if (_query.isNotEmpty || _activeOnly) {
                      _searchController.clear();
                      setState(() {
                        _query = '';
                        _activeOnly = false;
                      });
                    } else {
                      _openNewPrescription();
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
                                      color: const Color(0xFF2563EB)
                                          .withAlpha(isDark ? 62 : 24),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.medication_outlined,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF2563EB),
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
                              if (record.medications.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: record.medications.take(4).map(
                                    (med) {
                                      final activeColor = isDark
                                          ? const Color(0xFF6EE7B7)
                                          : const Color(0xFF047857);
                                      final inactiveColor =
                                          colorScheme.onSurfaceVariant;
                                      final tint = med.isActive
                                          ? activeColor
                                          : inactiveColor;
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: med.isActive
                                              ? activeColor
                                                  .withAlpha(isDark ? 48 : 22)
                                              : colorScheme
                                                  .surfaceContainerHighest,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          med.displayTitle +
                                              (med.frequency.isNotEmpty
                                                  ? ' • ${med.frequency}'
                                                  : ''),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: tint,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      );
                                    },
                                  ).toList(),
                                ),
                                if (record.medications.length > 4) ...<Widget>[
                                  const SizedBox(height: 6),
                                  Text(
                                    '+${record.medications.length - 4} more medicines',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ] else ...<Widget>[
                                const SizedBox(height: 8),
                                Text(
                                  'Tap to view notes or add prescribed medicines.',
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
