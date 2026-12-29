import 'package:flutter/material.dart';

import '../models/medical_history_entry.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/stat_tile.dart';
import 'medical_history_form_screen.dart';

class MedicalHistoryScreen extends StatefulWidget {
  const MedicalHistoryScreen({
    super.key,
    required this.controller,
  });

  final LockerController controller;

  @override
  State<MedicalHistoryScreen> createState() => _MedicalHistoryScreenState();
}

class _MedicalHistoryScreenState extends State<MedicalHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  MedicalHistoryType? _selectedType;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm({
    MedicalHistoryEntry? existingEntry,
    MedicalHistoryType? initialType,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => MedicalHistoryFormScreen(
          controller: widget.controller,
          existingEntry: existingEntry,
          initialType: initialType,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(MedicalHistoryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete history entry?'),
        content: Text(
          'Remove "${entry.title}" from your medical history?',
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
    await widget.controller.deleteHistoryEntry(entry.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Medical history entry deleted.')),
    );
  }

  Color _statusColor(MedicalHistoryStatus status, bool isDark) {
    switch (status) {
      case MedicalHistoryStatus.active:
        return isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
      case MedicalHistoryStatus.managed:
        return isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
      case MedicalHistoryStatus.resolved:
        return isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857);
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

        final allEntries = widget.controller.historyEntries;
        final filtered = allEntries.where((entry) {
          if (_selectedType != null && entry.type != _selectedType) {
            return false;
          }
          return entry.matchesQuery(_query);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Medical History'),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(initialType: _selectedType),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Entry'),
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
                    icon: Icons.history_edu_outlined,
                    label: 'Entries',
                    value: '${widget.controller.historyCount}',
                  ),
                  StatTile(
                    icon: Icons.monitor_heart_outlined,
                    label: 'Active',
                    value: '${widget.controller.activeHistoryCount}',
                    accentColor: const Color(0xFFD97706),
                  ),
                  StatTile(
                    icon: Icons.warning_amber_rounded,
                    label: 'Allergies',
                    value: '${widget.controller.allergyHistoryCount}',
                    accentColor: const Color(0xFFC2410C),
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
                  hintText: 'Search conditions, surgeries, allergies, notes...',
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
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('All (${allEntries.length})'),
                        selected: _selectedType == null,
                        onSelected: (_) {
                          setState(() {
                            _selectedType = null;
                          });
                        },
                      ),
                    ),
                    ...MedicalHistoryType.values.map((type) {
                      final isSelected = _selectedType == type;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          avatar: Icon(
                            type.icon,
                            size: 16,
                            color: isSelected
                                ? colorScheme.onPrimaryContainer
                                : type.accentColor,
                          ),
                          label: Text(type.label),
                          selected: isSelected,
                          onSelected: (_) {
                            setState(() {
                              _selectedType = isSelected ? null : type;
                            });
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                EmptyState(
                  icon: Icons.history_edu_outlined,
                  title: _query.isNotEmpty || _selectedType != null
                      ? 'No matching history entries'
                      : 'No medical history recorded yet',
                  message: _query.isNotEmpty || _selectedType != null
                      ? 'Try clearing your search or filter.'
                      : 'Keep track of conditions, surgeries, allergies, hospitalizations, and family medical history.',
                  actionLabel: _query.isNotEmpty || _selectedType != null
                      ? 'Clear filters'
                      : 'Add Entry',
                  onAction: () {
                    if (_query.isNotEmpty || _selectedType != null) {
                      _searchController.clear();
                      setState(() {
                        _query = '';
                        _selectedType = null;
                      });
                    } else {
                      _openForm(initialType: _selectedType);
                    }
                  },
                )
              else
                ...filtered.map((entry) {
                  final typeAccent = entry.type.accentColor;
                  final statusColor = _statusColor(entry.status, isDark);

                  return Padding(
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
                        onTap: () => _openForm(existingEntry: entry),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: typeAccent
                                          .withAlpha(isDark ? 60 : 24),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      entry.type.icon,
                                      color: isDark ? Colors.white : typeAccent,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          entry.title,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          DateFormatter.formatShortDate(
                                                entry.recordedDate,
                                              ) +
                                              (entry.doctorOrHospital.isNotEmpty
                                                  ? ' • ${entry.doctorOrHospital}'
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
                                  IconButton(
                                    tooltip: 'Edit entry',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () =>
                                        _openForm(existingEntry: entry),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 19,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete entry',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => _confirmDelete(entry),
                                    icon: Icon(
                                      Icons.delete_outline,
                                      size: 19,
                                      color: colorScheme.error,
                                    ),
                                  ),
                                ],
                              ),
                              if (entry.notes.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 10),
                                Text(
                                  entry.notes,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurface.withAlpha(210),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: <Widget>[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: typeAccent
                                          .withAlpha(isDark ? 55 : 22),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      entry.type.label,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                        color:
                                            isDark ? Colors.white : typeAccent,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor
                                          .withAlpha(isDark ? 50 : 24),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      entry.status.label,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                        color: statusColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (entry.severity.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            colorScheme.surfaceContainerHighest,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        entry.severity,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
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
