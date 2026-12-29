import 'package:flutter/material.dart';

import '../models/medical_history_entry.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';

class MedicalHistoryFormScreen extends StatefulWidget {
  const MedicalHistoryFormScreen({
    super.key,
    required this.controller,
    this.existingEntry,
    this.initialType,
  });

  final LockerController controller;
  final MedicalHistoryEntry? existingEntry;
  final MedicalHistoryType? initialType;

  bool get isEditing => existingEntry != null;

  @override
  State<MedicalHistoryFormScreen> createState() =>
      _MedicalHistoryFormScreenState();
}

class _MedicalHistoryFormScreenState extends State<MedicalHistoryFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _doctorController;
  late final TextEditingController _notesController;

  late MedicalHistoryType _type;
  late MedicalHistoryStatus _status;
  late DateTime _recordedDate;
  late String _severity;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _doctorController =
        TextEditingController(text: existing?.doctorOrHospital ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _type =
        existing?.type ?? widget.initialType ?? MedicalHistoryType.condition;
    _status = existing?.status ?? MedicalHistoryStatus.active;
    _recordedDate = existing?.recordedDate ?? DateTime.now();
    _severity = existing?.severity ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _doctorController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _recordedDate.isAfter(now) ? now : _recordedDate,
      firstDate: DateTime(1920),
      lastDate: now,
      helpText: 'Select date',
    );
    if (picked != null) {
      setState(() {
        _recordedDate = picked;
      });
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final messenger = ScaffoldMessenger.of(context);
    try {
      if (widget.isEditing) {
        await widget.controller.updateHistoryEntry(
          widget.existingEntry!.copyWith(
            type: _type,
            title: _titleController.text.trim(),
            recordedDate: _recordedDate,
            status: _status,
            doctorOrHospital: _doctorController.text.trim(),
            severity: _severity,
            notes: _notesController.text.trim(),
          ),
        );
      } else {
        await widget.controller.addHistoryEntry(
          type: _type,
          title: _titleController.text.trim(),
          recordedDate: _recordedDate,
          status: _status,
          doctorOrHospital: _doctorController.text.trim(),
          severity: _severity,
          notes: _notesController.text.trim(),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Medical history entry updated.'
                : 'Medical history entry added.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Edit History Entry' : 'Add Medical History',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          key: const ValueKey<String>('medical-history-form-list'),
          padding: AppLayout.pagePadding(
            context,
            top: AppSpacing.md,
            bottom: 40,
          ),
          children: <Widget>[
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
            Text(
              'Entry type',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MedicalHistoryType.values.map((type) {
                final isSelected = _type == type;
                return ChoiceChip(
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
                      _type = type;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Text(
              'Title / condition name *',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'e.g. Asthma, Appendectomy, Penicillin Allergy',
                prefixIcon: Icon(Icons.title_rounded),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a title.';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            Text(
              'Date recorded / diagnosed',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                  suffixIcon: Icon(Icons.edit_calendar_outlined),
                ),
                child: Text(DateFormatter.formatShortDate(_recordedDate)),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Status',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MedicalHistoryStatus.values
                  .map(
                    (status) => ChoiceChip(
                      label: Text(status.label),
                      selected: _status == status,
                      onSelected: (_) {
                        setState(() {
                          _status = status;
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
            Text(
              'Severity (optional)',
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
                  selected: _severity.isEmpty,
                  onSelected: (_) {
                    setState(() {
                      _severity = '';
                    });
                  },
                ),
                ...MedicalHistoryEntry.severityOptions.map(
                  (option) => ChoiceChip(
                    label: Text(option),
                    selected: _severity == option,
                    onSelected: (_) {
                      setState(() {
                        _severity = _severity == option ? '' : option;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Doctor or hospital (optional)',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _doctorController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'e.g. City General Hospital',
                prefixIcon: Icon(Icons.local_hospital_outlined),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Notes (optional)',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notesController,
              maxLines: 4,
              minLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Symptoms, triggers, recovery details, or follow-up...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      widget.isEditing ? Icons.save_rounded : Icons.add_rounded,
                    ),
              label: Text(widget.isEditing ? 'Save Changes' : 'Add Entry'),
            ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
