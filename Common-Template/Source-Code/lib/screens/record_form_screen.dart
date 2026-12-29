import 'package:flutter/material.dart';

import '../models/blood_test_result.dart';
import '../models/health_category.dart';
import '../models/health_record.dart';
import '../models/imaging_details.dart';
import '../models/prescription_medication.dart';
import '../models/report_attachment.dart';
import '../services/report_file_service.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/responsive_layout.dart';

class RecordFormScreen extends StatefulWidget {
  const RecordFormScreen({
    super.key,
    required this.controller,
    this.existingRecord,
    this.initialCategory,
  });

  final LockerController controller;
  final HealthRecord? existingRecord;
  final HealthCategory? initialCategory;

  bool get isEditing => existingRecord != null;

  @override
  State<RecordFormScreen> createState() => _RecordFormScreenState();
}

class _RecordFormScreenState extends State<RecordFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _hospitalController;
  late final TextEditingController _doctorController;
  late final TextEditingController _documentRefController;
  late final TextEditingController _notesController;
  late final TextEditingController _tagsController;
  late final TextEditingController _bodyPartController;
  late final TextEditingController _viewProtocolController;
  late final TextEditingController _radiologistController;
  late final TextEditingController _impressionController;

  late HealthCategory _category;
  late ImagingModality _imagingModality;
  late DateTime _recordDate;
  late bool _isPinned;
  late List<ReportAttachment> _existingAttachments;
  final List<PickedReportFile> _newFiles = <PickedReportFile>[];
  final List<String> _removedAttachmentIds = <String>[];
  late List<_BloodResultDraft> _bloodDrafts;
  late List<_MedicationDraft> _medicationDrafts;
  bool _isPickingFiles = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingRecord;
    final hasStructuredProvider = existing != null &&
        (existing.hospitalName.isNotEmpty || existing.doctorName.isNotEmpty);
    _titleController = TextEditingController(text: existing?.title ?? '');
    _hospitalController = TextEditingController(
      text: existing == null
          ? ''
          : hasStructuredProvider
              ? existing.hospitalName
              : existing.provider,
    );
    _doctorController = TextEditingController(text: existing?.doctorName ?? '');
    _documentRefController =
        TextEditingController(text: existing?.documentRef ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _tagsController =
        TextEditingController(text: existing?.tags.join(', ') ?? '');
    _bodyPartController = TextEditingController(
      text: existing?.imagingDetails?.bodyPart ?? '',
    );
    _viewProtocolController = TextEditingController(
      text: existing?.imagingDetails?.viewProtocol ?? '',
    );
    _radiologistController = TextEditingController(
      text: existing?.imagingDetails?.radiologist ?? '',
    );
    _impressionController = TextEditingController(
      text: existing?.imagingDetails?.impression ?? '',
    );
    _category =
        existing?.category ?? widget.initialCategory ?? HealthCategory.labReport;
    _imagingModality =
        existing?.imagingDetails?.modality ?? ImagingModality.xray;
    _recordDate = existing?.recordDate ?? DateTime.now();
    _isPinned = existing?.isPinned ?? false;
    _existingAttachments =
        List<ReportAttachment>.from(existing?.attachments ?? const <ReportAttachment>[]);
    _bloodDrafts = (existing?.bloodTestResults ?? const <BloodTestResult>[])
        .map(_BloodResultDraft.fromResult)
        .toList();
    _medicationDrafts =
        (existing?.medications ?? const <PrescriptionMedication>[])
            .map(_MedicationDraft.fromMedication)
            .toList();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _hospitalController.dispose();
    _doctorController.dispose();
    _documentRefController.dispose();
    _notesController.dispose();
    _tagsController.dispose();
    _bodyPartController.dispose();
    _viewProtocolController.dispose();
    _radiologistController.dispose();
    _impressionController.dispose();
    for (final draft in _bloodDrafts) {
      draft.dispose();
    }
    for (final draft in _medicationDrafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _addEmptyMedicationRow() {
    setState(() {
      _medicationDrafts.add(_MedicationDraft.empty());
    });
  }

  void _removeMedicationRow(int index) {
    final removed = _medicationDrafts.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  List<PrescriptionMedication> _collectMedications() {
    final meds = <PrescriptionMedication>[];
    for (final draft in _medicationDrafts) {
      final med = draft.toMedication();
      if (med.name.isNotEmpty) {
        meds.add(med);
      }
    }
    return meds;
  }

  void _applyBloodPanelPreset(BloodTestPanelPreset preset) {
    final existingNames = _bloodDrafts
        .map((draft) => draft.nameController.text.trim().toLowerCase())
        .toSet();
    setState(() {
      for (final marker in preset.markers) {
        if (!existingNames.contains(marker.name.toLowerCase())) {
          _bloodDrafts.add(_BloodResultDraft.fromResult(marker));
          existingNames.add(marker.name.toLowerCase());
        }
      }
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = '${preset.label} Blood Test Report';
      }
    });
  }

  void _addEmptyBloodRow() {
    setState(() {
      _bloodDrafts.add(_BloodResultDraft.empty());
    });
  }

  void _removeBloodRow(int index) {
    final removed = _bloodDrafts.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  List<BloodTestResult> _collectBloodResults() {
    final results = <BloodTestResult>[];
    for (final draft in _bloodDrafts) {
      final result = draft.toResult();
      if (result.name.isNotEmpty || result.value.isNotEmpty) {
        results.add(result);
      }
    }
    return results;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _recordDate,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Select record date',
    );
    if (picked != null) {
      setState(() {
        _recordDate = picked;
      });
    }
  }

  Future<void> _pickReportFiles() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isPickingFiles = true;
    });

    try {
      final result = await widget.controller.fileService.pickReportFiles();
      if (!mounted) return;
      if (result.files.isNotEmpty) {
        setState(() {
          _newFiles.addAll(result.files);
          if (_titleController.text.trim().isEmpty) {
            _titleController.text = ReportAttachment.titleFromFileName(
              result.files.first.attachment.fileName,
            );
          }
          if (_documentRefController.text.trim().isEmpty) {
            _documentRefController.text =
                result.files.first.attachment.fileName;
          }
        });
      }
      if (result.rejectedMessages.isNotEmpty) {
        messenger.showSnackBar(
          SnackBar(content: Text(result.rejectedMessages.first)),
        );
      }
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open file picker.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPickingFiles = false;
        });
      }
    }
  }

  void _removeExistingAttachment(ReportAttachment attachment) {
    setState(() {
      _existingAttachments.removeWhere((item) => item.id == attachment.id);
      _removedAttachmentIds.add(attachment.id);
    });
  }

  void _removeNewFile(PickedReportFile picked) {
    setState(() {
      _newFiles.removeWhere((item) => item.attachment.id == picked.attachment.id);
    });
  }

  IconData _iconForAttachment(ReportAttachment attachment) {
    if (attachment.isImage) return Icons.image_outlined;
    if (attachment.isPdf) return Icons.picture_as_pdf_outlined;
    return Icons.description_outlined;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final hospitalName = _hospitalController.text.trim();
    final doctorName = _doctorController.text.trim();
    final tags = HealthRecord.parseTags(_tagsController.text);
    final bloodResults = _collectBloodResults();
    final medications = _collectMedications();
    final shouldSaveImaging = _category == HealthCategory.imaging ||
        _bodyPartController.text.trim().isNotEmpty ||
        _viewProtocolController.text.trim().isNotEmpty ||
        _radiologistController.text.trim().isNotEmpty ||
        _impressionController.text.trim().isNotEmpty;
    final imagingDetails = shouldSaveImaging
        ? ImagingDetails(
            modality: _imagingModality,
            bodyPart: _bodyPartController.text.trim(),
            viewProtocol: _viewProtocolController.text.trim(),
            radiologist: _radiologistController.text.trim(),
            impression: _impressionController.text.trim(),
          )
        : null;

    try {
      if (widget.isEditing) {
        final existing = widget.existingRecord!;
        // Editing an older record keeps its legacy provider string unless the
        // user actually changed the hospital field (which is prefilled from
        // that legacy value for convenience).
        final keepLegacyProvider = existing.hospitalName.isEmpty &&
            existing.doctorName.isEmpty &&
            existing.provider.trim().isNotEmpty &&
            hospitalName == existing.provider.trim();
        await widget.controller.updateRecord(
          existing.copyWith(
            title: _titleController.text.trim(),
            category: _category,
            recordDate: _recordDate,
            hospitalName: keepLegacyProvider ? '' : hospitalName,
            doctorName: doctorName,
            documentRef: _documentRefController.text.trim(),
            notes: _notesController.text.trim(),
            tags: tags,
            attachments: _existingAttachments,
            bloodTestResults: bloodResults,
            medications: medications,
            imagingDetails: imagingDetails,
            clearImagingDetails: !shouldSaveImaging,
            isPinned: _isPinned,
          ),
          newFiles: _newFiles,
          removedAttachmentIds: _removedAttachmentIds,
        );
      } else {
        await widget.controller.addRecord(
          title: _titleController.text.trim(),
          category: _category,
          recordDate: _recordDate,
          hospitalName: hospitalName,
          doctorName: doctorName,
          documentRef: _documentRefController.text.trim(),
          notes: _notesController.text.trim(),
          tags: tags,
          newFiles: _newFiles,
          bloodTestResults: bloodResults,
          medications: medications,
          imagingDetails: imagingDetails,
          isPinned: _isPinned,
        );
      }

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Health record updated.'
                : 'Health record added to locker.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is FormatException
                ? error.message
                : 'Could not save health record. Please try again.',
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
        title: Text(widget.isEditing ? 'Edit Record' : 'Add Health Record'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          key: const ValueKey<String>('record-form-list'),
          padding: AppLayout.pagePadding(
            context,
            top: AppSpacing.md,
            bottom: 40,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
            Text(
              'Record title *',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const ValueKey<String>('record-title-field'),
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'e.g. Complete Blood Count (CBC)',
                prefixIcon: Icon(Icons.title_rounded),
              ),
              validator: (value) {
                final title = value?.trim() ?? '';
                if (title.isEmpty) {
                  return 'Please enter a record title.';
                }
                if (title.length > 120) {
                  return 'Record title must be 120 characters or fewer.';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            Text(
              'Document type *',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: HealthCategory.values.map((category) {
                final isSelected = category == _category;
                return ChoiceChip(
                  key: ValueKey<String>('record-type-${category.id}'),
                  avatar: Icon(
                    category.icon,
                    size: 16,
                    color: isSelected
                        ? colorScheme.onPrimaryContainer
                        : category.accentColor,
                  ),
                  label: Text(category.label),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _category = category;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            ResponsiveFieldPair(
              first: TextFormField(
                key: const ValueKey<String>('record-hospital-field'),
                controller: _hospitalController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Hospital name (optional)',
                  hintText: 'e.g. City General Hospital',
                  prefixIcon: Icon(Icons.local_hospital_outlined),
                ),
                validator: (value) {
                  if ((value?.trim().length ?? 0) > 100) {
                    return 'Hospital name must be 100 characters or fewer.';
                  }
                  return null;
                },
              ),
              second: TextFormField(
                key: const ValueKey<String>('record-doctor-field'),
                controller: _doctorController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Doctor name (optional)',
                  hintText: 'e.g. Dr. Meera Nair',
                  prefixIcon: Icon(Icons.medical_services_outlined),
                ),
                validator: (value) {
                  if ((value?.trim().length ?? 0) > 100) {
                    return 'Doctor name must be 100 characters or fewer.';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Record date *',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              key: const ValueKey<String>('record-date-field'),
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                  suffixIcon: Icon(Icons.edit_calendar_outlined),
                ),
                child: Text(DateFormatter.formatShortDate(_recordDate)),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Personal notes (optional)',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const ValueKey<String>('record-notes-field'),
              controller: _notesController,
              maxLines: 4,
              minLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText:
                    'Symptoms, doctor advice, follow-up reminders, or anything you want to remember...',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if ((value?.trim().length ?? 0) > 2000) {
                  return 'Notes must be 2000 characters or fewer.';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            const Divider(height: 1),
            const SizedBox(height: 16),
            Text(
              'Additional details (optional)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Attach lab values, medicines, scan details, report files, or tags if they apply to this record.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            if (_category == HealthCategory.labReport ||
                _bloodDrafts.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              Text(
                'Blood test values (optional)',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: theme.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Quick-add common lab panel:',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: BloodTestPanelPreset.presets
                            .map(
                              (preset) => ActionChip(
                                avatar: const Icon(
                                  Icons.bloodtype_outlined,
                                  size: 15,
                                ),
                                label: Text(preset.label),
                                onPressed: () => _applyBloodPanelPreset(preset),
                              ),
                            )
                            .toList(),
                      ),
                      if (_bloodDrafts.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        for (var i = 0; i < _bloodDrafts.length; i++)
                          _BloodResultEditorRow(
                            key: ValueKey<int>(_bloodDrafts[i].keyId),
                            draft: _bloodDrafts[i],
                            onRemove: () => _removeBloodRow(i),
                            onStatusChanged: (status) {
                              setState(() {
                                _bloodDrafts[i].status = status;
                                _bloodDrafts[i].statusOverridden = true;
                              });
                            },
                            onValueOrRangeChanged: () {
                              final draft = _bloodDrafts[i];
                              if (!draft.statusOverridden) {
                                final inferred = BloodTestResult.inferStatus(
                                  value: draft.valueController.text,
                                  referenceRange: draft.rangeController.text,
                                );
                                if (inferred != draft.status) {
                                  setState(() {
                                    draft.status = inferred;
                                  });
                                }
                              }
                            },
                          ),
                      ],
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: _addEmptyBloodRow,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add test parameter'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_category == HealthCategory.prescription ||
                _medicationDrafts.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              Text(
                'Prescribed medicines (optional)',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: theme.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (_medicationDrafts.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            'Add medicines, dosages, schedule, and instructions from this prescription.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        for (var i = 0; i < _medicationDrafts.length; i++)
                          _MedicationEditorRow(
                            key: ValueKey<int>(_medicationDrafts[i].keyId),
                            draft: _medicationDrafts[i],
                            onRemove: () => _removeMedicationRow(i),
                            onFrequencySelected: (freq) {
                              setState(() {
                                _medicationDrafts[i].frequencyController.text =
                                    freq;
                              });
                            },
                            onActiveChanged: (active) {
                              setState(() {
                                _medicationDrafts[i].isActive = active;
                              });
                            },
                          ),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: _addEmptyMedicationRow,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add medicine'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_category == HealthCategory.imaging ||
                widget.existingRecord?.imagingDetails != null) ...<Widget>[
              const SizedBox(height: 20),
              Text(
                'X-ray & scan details (optional)',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: theme.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Scan type',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: ImagingModality.values
                            .map(
                              (modality) => ChoiceChip(
                                label: Text(modality.label),
                                selected: _imagingModality == modality,
                                onSelected: (_) {
                                  setState(() {
                                    _imagingModality = modality;
                                  });
                                },
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _bodyPartController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Body part / region',
                          hintText: 'e.g. Chest, Right Knee, Spine',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: ImagingDetails.bodyPartPresets
                            .map(
                              (part) => ActionChip(
                                label: Text(part),
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  setState(() {
                                    _bodyPartController.text = part;
                                    if (_titleController.text.trim().isEmpty) {
                                      _titleController.text =
                                          '$part ${_imagingModality.label}';
                                    }
                                  });
                                },
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _viewProtocolController,
                        decoration: const InputDecoration(
                          labelText: 'View or protocol (optional)',
                          hintText: 'e.g. PA View, With Contrast',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _radiologistController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Radiologist (optional)',
                          hintText: 'e.g. Dr. Arvind Rao',
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _impressionController,
                        maxLines: 3,
                        minLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Radiology impression (optional)',
                          hintText: 'Short summary or key findings...',
                          alignLabelWithHint: true,
                          isDense: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              _category == HealthCategory.imaging
                  ? 'Upload X-ray or scan files (optional)'
                  : 'Upload medical reports (optional)',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              elevation: 0,
              color: theme.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: _isPickingFiles ? null : _pickReportFiles,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                      ),
                      icon: _isPickingFiles
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload_file_rounded),
                      label: Text(
                        _isPickingFiles ? 'Selecting files...' : 'Upload Report',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${ReportFileService.supportedExtensionsLabel} • up to ${ReportFileService.maxFileSizeLabel} each (stored offline).',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (_existingAttachments.isNotEmpty ||
                        _newFiles.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 8),
                      ..._existingAttachments.map(
                        (attachment) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            _iconForAttachment(attachment),
                            color: colorScheme.primary,
                          ),
                          title: Text(
                            attachment.fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${attachment.typeLabel} • ${attachment.formattedSize}',
                          ),
                          trailing: IconButton(
                            tooltip: 'Remove file',
                            onPressed: () =>
                                _removeExistingAttachment(attachment),
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                        ),
                      ),
                      ..._newFiles.map(
                        (picked) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            _iconForAttachment(picked.attachment),
                            color: colorScheme.primary,
                          ),
                          title: Text(
                            picked.attachment.fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${picked.attachment.typeLabel} • ${picked.attachment.formattedSize} • Ready to save',
                          ),
                          trailing: IconButton(
                            tooltip: 'Remove file',
                            onPressed: () => _removeNewFile(picked),
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Local file name or folder reference (optional)',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _documentRefController,
              decoration: const InputDecoration(
                hintText: 'e.g. Documents/Health/Labs/CBC_2026.pdf',
                prefixIcon: Icon(Icons.description_outlined),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Tags (comma-separated, optional)',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _tagsController,
              decoration: const InputDecoration(
                hintText: 'e.g. fasting, annual, bloodwork',
                prefixIcon: Icon(Icons.tag_rounded),
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              value: _isPinned,
              onChanged: (value) {
                setState(() {
                  _isPinned = value;
                });
              },
              title: const Text('Pin to top'),
              subtitle: const Text(
                'Keep important records like allergies or policy cards easy to find.',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const ValueKey<String>('record-save-button'),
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
                      widget.isEditing
                          ? Icons.save_rounded
                          : Icons.check_circle_outline_rounded,
                    ),
              label: Text(
                widget.isEditing ? 'Save Changes' : 'Save Record',
              ),
            ),
                  ],
                ),
              ),
            ),
          ),
        ),
    );
  }
}

class _BloodResultDraft {
  _BloodResultDraft({
    required this.nameController,
    required this.valueController,
    required this.unitController,
    required this.rangeController,
    required this.status,
    this.statusOverridden = false,
  }) : keyId = _nextKeyId++;

  static int _nextKeyId = 1;

  final int keyId;
  final TextEditingController nameController;
  final TextEditingController valueController;
  final TextEditingController unitController;
  final TextEditingController rangeController;
  BloodResultStatus status;
  bool statusOverridden;

  factory _BloodResultDraft.empty() {
    return _BloodResultDraft(
      nameController: TextEditingController(),
      valueController: TextEditingController(),
      unitController: TextEditingController(),
      rangeController: TextEditingController(),
      status: BloodResultStatus.unknown,
    );
  }

  factory _BloodResultDraft.fromResult(BloodTestResult result) {
    return _BloodResultDraft(
      nameController: TextEditingController(text: result.name),
      valueController: TextEditingController(text: result.value),
      unitController: TextEditingController(text: result.unit),
      rangeController: TextEditingController(text: result.referenceRange),
      status: result.status,
      statusOverridden: result.status != BloodResultStatus.unknown,
    );
  }

  BloodTestResult toResult() {
    final name = nameController.text.trim();
    final value = valueController.text.trim();
    final range = rangeController.text.trim();
    final resolvedStatus = statusOverridden
        ? status
        : BloodTestResult.inferStatus(value: value, referenceRange: range);

    return BloodTestResult(
      name: name,
      value: value,
      unit: unitController.text.trim(),
      referenceRange: range,
      status: resolvedStatus,
    );
  }

  void dispose() {
    nameController.dispose();
    valueController.dispose();
    unitController.dispose();
    rangeController.dispose();
  }
}

class _BloodResultEditorRow extends StatelessWidget {
  const _BloodResultEditorRow({
    super.key,
    required this.draft,
    required this.onRemove,
    required this.onStatusChanged,
    required this.onValueOrRangeChanged,
  });

  final _BloodResultDraft draft;
  final VoidCallback onRemove;
  final void Function(BloodResultStatus status) onStatusChanged;
  final VoidCallback onValueOrRangeChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(80),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  controller: draft.nameController,
                  decoration: const InputDecoration(
                    labelText: 'Test name',
                    isDense: true,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Remove parameter',
                onPressed: onRemove,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colorScheme.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final valueField = TextFormField(
                controller: draft.valueController,
                onChanged: (_) => onValueOrRangeChanged(),
                decoration: const InputDecoration(
                  labelText: 'Value',
                  isDense: true,
                ),
              );
              final unitField = TextFormField(
                controller: draft.unitController,
                decoration: const InputDecoration(
                  labelText: 'Unit',
                  isDense: true,
                ),
              );
              final rangeField = TextFormField(
                controller: draft.rangeController,
                onChanged: (_) => onValueOrRangeChanged(),
                decoration: const InputDecoration(
                  labelText: 'Ref. range',
                  isDense: true,
                ),
              );
              if (constraints.maxWidth < 420) {
                return Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(flex: 3, child: valueField),
                        const SizedBox(width: 8),
                        Expanded(flex: 2, child: unitField),
                      ],
                    ),
                    const SizedBox(height: 8),
                    rangeField,
                  ],
                );
              }
              return Row(
                children: <Widget>[
                  Expanded(flex: 2, child: valueField),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: unitField),
                  const SizedBox(width: 8),
                  Expanded(flex: 3, child: rangeField),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: <BloodResultStatus>[
                BloodResultStatus.normal,
                BloodResultStatus.low,
                BloodResultStatus.high,
                BloodResultStatus.borderline,
              ]
                  .map(
                    (status) => ChoiceChip(
                      label: Text(status.label),
                      visualDensity: VisualDensity.compact,
                      selected: draft.status == status,
                      onSelected: (_) => onStatusChanged(status),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicationDraft {
  _MedicationDraft({
    required this.nameController,
    required this.dosageController,
    required this.frequencyController,
    required this.durationController,
    required this.instructionsController,
    required this.isActive,
  }) : keyId = _nextKeyId++;

  static int _nextKeyId = 1;

  final int keyId;
  final TextEditingController nameController;
  final TextEditingController dosageController;
  final TextEditingController frequencyController;
  final TextEditingController durationController;
  final TextEditingController instructionsController;
  bool isActive;

  factory _MedicationDraft.empty() {
    return _MedicationDraft(
      nameController: TextEditingController(),
      dosageController: TextEditingController(),
      frequencyController: TextEditingController(),
      durationController: TextEditingController(),
      instructionsController: TextEditingController(),
      isActive: true,
    );
  }

  factory _MedicationDraft.fromMedication(PrescriptionMedication med) {
    return _MedicationDraft(
      nameController: TextEditingController(text: med.name),
      dosageController: TextEditingController(text: med.dosage),
      frequencyController: TextEditingController(text: med.frequency),
      durationController: TextEditingController(text: med.duration),
      instructionsController: TextEditingController(text: med.instructions),
      isActive: med.isActive,
    );
  }

  PrescriptionMedication toMedication() {
    return PrescriptionMedication(
      name: nameController.text.trim(),
      dosage: dosageController.text.trim(),
      frequency: frequencyController.text.trim(),
      duration: durationController.text.trim(),
      instructions: instructionsController.text.trim(),
      isActive: isActive,
    );
  }

  void dispose() {
    nameController.dispose();
    dosageController.dispose();
    frequencyController.dispose();
    durationController.dispose();
    instructionsController.dispose();
  }
}

class _MedicationEditorRow extends StatelessWidget {
  const _MedicationEditorRow({
    super.key,
    required this.draft,
    required this.onRemove,
    required this.onFrequencySelected,
    required this.onActiveChanged,
  });

  final _MedicationDraft draft;
  final VoidCallback onRemove;
  final void Function(String frequency) onFrequencySelected;
  final void Function(bool isActive) onActiveChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(80),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LayoutBuilder(
            builder: (context, constraints) {
              final nameField = TextFormField(
                controller: draft.nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Medicine name',
                  isDense: true,
                ),
              );
              final dosageField = TextFormField(
                controller: draft.dosageController,
                decoration: const InputDecoration(
                  labelText: 'Dosage',
                  hintText: '10 mg',
                  isDense: true,
                ),
              );
              final removeButton = IconButton(
                tooltip: 'Remove medicine',
                onPressed: onRemove,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colorScheme.error,
                ),
              );
              if (constraints.maxWidth < 360) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(child: nameField),
                        removeButton,
                      ],
                    ),
                    const SizedBox(height: 8),
                    dosageField,
                  ],
                );
              }
              return Row(
                children: <Widget>[
                  Expanded(flex: 3, child: nameField),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: dosageField),
                  removeButton,
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  controller: draft.frequencyController,
                  decoration: const InputDecoration(
                    labelText: 'Frequency',
                    hintText: 'Twice daily',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: draft.durationController,
                  decoration: const InputDecoration(
                    labelText: 'Duration',
                    hintText: '5 days',
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: PrescriptionMedication.frequencyPresets
                .map(
                  (preset) => ActionChip(
                    label: Text(preset),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onFrequencySelected(preset),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: draft.instructionsController,
            decoration: const InputDecoration(
              labelText: 'Instructions (optional)',
              hintText: 'e.g. Take after meals',
              isDense: true,
            ),
          ),
          const SizedBox(height: 6),
          SwitchListTile.adaptive(
            dense: true,
            contentPadding: EdgeInsets.zero,
            value: draft.isActive,
            onChanged: onActiveChanged,
            title: const Text('Currently active'),
          ),
        ],
      ),
    );
  }
}
