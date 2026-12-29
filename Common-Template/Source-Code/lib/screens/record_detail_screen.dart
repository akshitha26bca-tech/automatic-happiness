import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/blood_test_result.dart';
import '../models/health_record.dart';
import '../models/imaging_details.dart';
import '../models/prescription_medication.dart';
import '../models/report_attachment.dart';
import '../services/report_file_service.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/category_badge.dart';
import 'record_form_screen.dart';

class RecordDetailScreen extends StatelessWidget {
  const RecordDetailScreen({
    super.key,
    required this.controller,
    required this.recordId,
  });

  final LockerController controller;
  final String recordId;

  Future<void> _confirmDelete(BuildContext context, HealthRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete record?'),
        content: Text(
          'Remove "${record.title}" from your local Health Record Locker? This cannot be undone.',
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

    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.deleteRecord(record.id);
    } catch (_) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not delete health record. Please try again.'),
        ),
      );
      return;
    }
    if (!context.mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Health record deleted.')),
    );
  }

  Future<void> _copyRef(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('File reference copied to clipboard.')),
    );
  }

  Future<void> _uploadMoreReports(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await controller.fileService.pickReportFiles();
      if (result.files.isNotEmpty) {
        await controller.addAttachmentsToRecord(recordId, result.files);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              result.files.length == 1
                  ? 'Uploaded ${result.files.first.attachment.fileName}.'
                  : 'Uploaded ${result.files.length} medical reports.',
            ),
          ),
        );
      }
      if (result.rejectedMessages.isNotEmpty) {
        messenger.showSnackBar(
          SnackBar(content: Text(result.rejectedMessages.first)),
        );
      }
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error is FormatException
                ? error.message
                : 'Could not open file picker.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmRemoveAttachment(
    BuildContext context,
    ReportAttachment attachment,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove uploaded file?'),
        content: Text('Delete "${attachment.fileName}" from this record?'),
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
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await controller.removeAttachmentFromRecord(recordId, attachment.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report file removed.')),
    );
  }

  Future<void> _openAttachmentViewer(
    BuildContext context,
    ReportAttachment attachment,
  ) async {
    final bytes = await controller.loadAttachmentBytes(attachment.id);
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          attachment.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        content: SizedBox(
          width: 460,
          child: bytes != null && attachment.isImage
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: InteractiveViewer(
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                    ),
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          attachment.isPdf
                              ? Icons.picture_as_pdf_outlined
                              : Icons.description_outlined,
                          size: 32,
                          color: Theme.of(dialogContext).colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${attachment.typeLabel} • ${attachment.formattedSize}\n'
                            'Uploaded ${DateFormatter.formatDateAndTime(attachment.uploadedAt)}',
                            style: Theme.of(dialogContext).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      bytes == null
                          ? 'File bytes are not available in local storage.'
                          : 'This document is stored offline in your Health Record Locker. Copy the filename below for reference.',
                      style: Theme.of(dialogContext).textTheme.bodySmall,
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
              await Clipboard.setData(ClipboardData(text: attachment.fileName));
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              messenger.showSnackBar(
                const SnackBar(content: Text('File name copied to clipboard.')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy Name'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final record = controller.findById(recordId);
        if (record == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Record')),
            body: const Center(
              child: Text('This record is no longer in the locker.'),
            ),
          );
        }

        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final cardColor = theme.cardColor;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Record Details'),
            actions: <Widget>[
              IconButton(
                tooltip: record.isPinned ? 'Unpin record' : 'Pin record',
                onPressed: () => controller.togglePin(record.id),
                icon: Icon(
                  record.isPinned
                      ? Icons.push_pin_rounded
                      : Icons.push_pin_outlined,
                  color: record.isPinned ? colorScheme.primary : null,
                ),
              ),
              IconButton(
                tooltip: 'Edit record',
                onPressed: () {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (context) => RecordFormScreen(
                        controller: controller,
                        existingRecord: record,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete record',
                onPressed: () => _confirmDelete(context, record),
                icon: Icon(Icons.delete_outline, color: colorScheme.error),
              ),
            ],
          ),
          body: ListView(
            padding: AppLayout.pagePadding(
              context,
              top: AppSpacing.md,
              bottom: 36,
            ),
            children: <Widget>[
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          CategoryBadge(category: record.category),
                          if (record.isPinned) ...<Widget>[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.push_pin_rounded,
                                    size: 13,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Pinned',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        record.title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _MetaRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Record date',
                        value: DateFormatter.formatShortDate(record.recordDate),
                      ),
                      if (record.doctorName.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 10),
                        _MetaRow(
                          icon: Icons.medical_services_outlined,
                          label: 'Doctor',
                          value: record.doctorName,
                        ),
                      ],
                      if (record.hospitalName.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 10),
                        _MetaRow(
                          icon: Icons.local_hospital_outlined,
                          label: 'Hospital',
                          value: record.hospitalName,
                        ),
                      ],
                      if (record.doctorName.isEmpty &&
                          record.hospitalName.isEmpty &&
                          record.provider.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 10),
                        _MetaRow(
                          icon: Icons.local_hospital_outlined,
                          label: 'Provider',
                          value: record.provider,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (record.hasBloodTestResults) ...<Widget>[
                const SizedBox(height: 14),
                _BloodResultsCard(results: record.bloodTestResults),
              ],
              if (record.hasMedications) ...<Widget>[
                const SizedBox(height: 14),
                _MedicationsCard(medications: record.medications),
              ],
              if (record.hasImagingDetails) ...<Widget>[
                const SizedBox(height: 14),
                _ImagingDetailsCard(details: record.imagingDetails!),
              ],
              const SizedBox(height: 14),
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
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Uploaded reports (${record.attachments.length})',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _uploadMoreReports(context),
                            icon: const Icon(Icons.upload_file_rounded, size: 18),
                            label: const Text('Upload'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${ReportFileService.supportedExtensionsLabel} • up to ${ReportFileService.maxFileSizeLabel} each.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (record.attachments.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 4),
                          child: Text(
                            'No report files uploaded yet. Tap Upload to attach a PDF, photo, or document.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        ...record.attachments.map(
                          (attachment) => _AttachmentRow(
                            attachment: attachment,
                            loadBytes: () =>
                                controller.loadAttachmentBytes(attachment.id),
                            onOpen: () =>
                                _openAttachmentViewer(context, attachment),
                            onRemove: () =>
                                _confirmRemoveAttachment(context, attachment),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (record.documentRef.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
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
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.folder_outlined,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Local document reference',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 3),
                              SelectableText(
                                record.documentRef,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy reference',
                          onPressed: () => _copyRef(context, record.documentRef),
                          icon: const Icon(Icons.copy_rounded, size: 19),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Notes',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        record.notes.isNotEmpty
                            ? record.notes
                            : 'No notes added for this record yet.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: record.notes.isNotEmpty
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (record.tags.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Tags',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: record.tags
                              .map(
                                (tag) => Chip(
                                  label: Text('#$tag'),
                                  visualDensity: VisualDensity.compact,
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Indexed ${DateFormatter.formatDateAndTime(record.createdAt)}\n'
                  'Last updated ${DateFormatter.formatDateAndTime(record.updatedAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BloodResultsCard extends StatelessWidget {
  const _BloodResultsCard({required this.results});

  final List<BloodTestResult> results;

  Color _colorForStatus(BloodResultStatus status, bool isDark) {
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = theme.cardColor;
    final normalCount =
        results.where((item) => item.status == BloodResultStatus.normal).length;
    final flaggedCount = results.where((item) => item.status.isFlagged).length;

    return Card(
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
            Row(
              children: <Widget>[
                Icon(
                  Icons.bloodtype_outlined,
                  size: 19,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Blood test results (${results.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                if (normalCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _colorForStatus(BloodResultStatus.normal, isDark)
                          .withAlpha(isDark ? 48 : 22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$normalCount normal',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: _colorForStatus(BloodResultStatus.normal, isDark),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (flaggedCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _colorForStatus(
                        BloodResultStatus.borderline,
                        isDark,
                      ).withAlpha(isDark ? 55 : 28),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$flaggedCount flagged',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: _colorForStatus(
                          BloodResultStatus.borderline,
                          isDark,
                        ),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < results.length; i++) ...<Widget>[
              if (i > 0) const Divider(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          results[i].name.isNotEmpty
                              ? results[i].name
                              : 'Marker ${i + 1}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (results[i].referenceRange.isNotEmpty)
                          Text(
                            'Ref: ${results[i].referenceRange}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        results[i].formattedValue.isNotEmpty
                            ? results[i].formattedValue
                            : '—',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (results[i].status != BloodResultStatus.unknown)
                        Text(
                          results[i].status.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: _colorForStatus(results[i].status, isDark),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MedicationsCard extends StatelessWidget {
  const _MedicationsCard({required this.medications});

  final List<PrescriptionMedication> medications;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = theme.cardColor;
    final activeCount = medications.where((item) => item.isActive).length;
    final completedCount = medications.length - activeCount;
    final activeColor =
        isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857);

    return Card(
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
            Row(
              children: <Widget>[
                const Icon(
                  Icons.medication_outlined,
                  size: 19,
                  color: Color(0xFF2563EB),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Prescribed medicines (${medications.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                if (activeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: activeColor.withAlpha(isDark ? 48 : 22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$activeCount active',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: activeColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (completedCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$completedCount completed',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < medications.length; i++) ...<Widget>[
              if (i > 0) const Divider(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          medications[i].displayTitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (medications[i].scheduleSummary.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            medications[i].scheduleSummary,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        if (medications[i].instructions.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 3),
                          Text(
                            medications[i].instructions,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: medications[i].isActive
                          ? activeColor.withAlpha(isDark ? 48 : 22)
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      medications[i].isActive ? 'Active' : 'Done',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: medications[i].isActive
                            ? activeColor
                            : colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImagingDetailsCard extends StatelessWidget {
  const _ImagingDetailsCard({required this.details});

  final ImagingDetails details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = theme.cardColor;
    const accent = Color(0xFF7C3AED);

    return Card(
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
            Row(
              children: <Widget>[
                const Icon(
                  Icons.medical_information_outlined,
                  size: 19,
                  color: accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Scan & imaging details',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: accent.withAlpha(isDark ? 55 : 24),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                details.displaySummary,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isDark ? const Color(0xFFDDD6FE) : accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (details.radiologist.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                'Radiologist: ${details.radiologist}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (details.impression.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withAlpha(110),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Impression',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      details.impression,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AttachmentRow extends StatelessWidget {
  const _AttachmentRow({
    required this.attachment,
    required this.loadBytes,
    required this.onOpen,
    required this.onRemove,
  });

  final ReportAttachment attachment;
  final Future<Uint8List?> Function() loadBytes;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withAlpha(110),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: <Widget>[
              if (attachment.isImage)
                FutureBuilder<Uint8List?>(
                  future: loadBytes(),
                  builder: (context, snapshot) {
                    final bytes = snapshot.data;
                    if (bytes == null) {
                      return Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.image_outlined,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      );
                    }
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        bytes,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    );
                  },
                )
              else
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    attachment.isPdf
                        ? Icons.picture_as_pdf_outlined
                        : Icons.description_outlined,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      attachment.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${attachment.typeLabel} • ${attachment.formattedSize}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'View report',
                onPressed: onOpen,
                icon: const Icon(Icons.visibility_outlined, size: 20),
              ),
              IconButton(
                tooltip: 'Remove report',
                onPressed: onRemove,
                icon: Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: colorScheme.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: <Widget>[
        Icon(icon, size: 17, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Text(
          '$label: ',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

