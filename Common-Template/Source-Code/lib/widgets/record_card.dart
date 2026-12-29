import 'package:flutter/material.dart';

import '../models/health_category.dart';
import '../models/health_record.dart';
import '../utils/date_formatter.dart';
import 'category_badge.dart';

class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.record,
    required this.onTap,
    required this.onTogglePin,
    this.onEdit,
    this.onDelete,
  });

  final HealthRecord record;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  String _shortFileName(String path) {
    final normalized = path.replaceAll('\\', '/').trim();
    if (normalized.isEmpty) return '';
    final segments = normalized.split('/');
    return segments.last.isNotEmpty ? segments.last : normalized;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = record.category.accentColor;
    final fileName = _shortFileName(record.documentRef);
    final doctorName = record.doctorName.trim();
    final hospitalName = record.hospitalName.trim();
    final subtitleProvider =
        hospitalName.isNotEmpty ? doctorName : record.providerLabel;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.cardColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: record.isPinned
              ? colorScheme.primary.withAlpha(110)
              : colorScheme.outlineVariant.withAlpha(170),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withAlpha(isDark ? 60 : 24),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  record.category.icon,
                  color: isDark ? Colors.white : accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            record.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              height: 1.25,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip:
                              record.isPinned ? 'Unpin record' : 'Pin record',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          visualDensity: VisualDensity.compact,
                          onPressed: onTogglePin,
                          icon: Icon(
                            record.isPinned
                                ? Icons.push_pin_rounded
                                : Icons.push_pin_outlined,
                            color: record.isPinned
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant.withAlpha(160),
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      DateFormatter.formatShortDate(record.recordDate) +
                          (subtitleProvider.isNotEmpty
                              ? '  •  $subtitleProvider'
                              : ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (hospitalName.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.local_hospital_outlined,
                            size: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              hospitalName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (record.notes.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        record.notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withAlpha(205),
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        CategoryBadge(category: record.category, compact: true),
                        if (record.hasBloodTestResults)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: record.flaggedBloodResultsCount > 0
                                  ? const Color(0xFFF59E0B)
                                      .withAlpha(isDark ? 65 : 36)
                                  : colorScheme.secondaryContainer
                                      .withAlpha(isDark ? 150 : 180),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.bloodtype_outlined,
                                  size: 13,
                                  color: record.flaggedBloodResultsCount > 0
                                      ? (isDark
                                          ? const Color(0xFFFCD34D)
                                          : const Color(0xFFB45309))
                                      : colorScheme.onSecondaryContainer,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  record.flaggedBloodResultsCount > 0
                                      ? '${record.flaggedBloodResultsCount} flagged'
                                      : '${record.bloodTestResults.length} markers',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: record.flaggedBloodResultsCount > 0
                                        ? (isDark
                                            ? const Color(0xFFFCD34D)
                                            : const Color(0xFFB45309))
                                        : colorScheme.onSecondaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (record.hasMedications)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB)
                                  .withAlpha(isDark ? 60 : 24),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.medication_outlined,
                                  size: 13,
                                  color: isDark
                                      ? const Color(0xFF93C5FD)
                                      : const Color(0xFF1D4ED8),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  record.activeMedicationsCount > 0
                                      ? '${record.activeMedicationsCount} active'
                                      : '${record.medications.length} meds',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: isDark
                                        ? const Color(0xFF93C5FD)
                                        : const Color(0xFF1D4ED8),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (record.hasImagingDetails)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF7C3AED)
                                  .withAlpha(isDark ? 60 : 24),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.medical_information_outlined,
                                  size: 13,
                                  color: isDark
                                      ? const Color(0xFFDDD6FE)
                                      : const Color(0xFF6D28D9),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  record.imagingDetails!.badgeLabel,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: isDark
                                        ? const Color(0xFFDDD6FE)
                                        : const Color(0xFF6D28D9),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (record.attachments.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer
                                  .withAlpha(isDark ? 140 : 165),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.upload_file_rounded,
                                  size: 13,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  record.attachments.length == 1
                                      ? '1 file'
                                      : '${record.attachments.length} files',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (fileName.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.attach_file_rounded,
                                size: 13,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 2),
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 160),
                                child: Text(
                                  fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        if (onEdit != null)
                          IconButton(
                            tooltip: 'Edit record',
                            onPressed: onEdit,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                            ),
                          ),
                        if (onDelete != null)
                          IconButton(
                            tooltip: 'Delete record',
                            onPressed: onDelete,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: colorScheme.error,
                            ),
                          ),
                        TextButton.icon(
                          onPressed: onTap,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                            ),
                          ),
                          icon: const Icon(
                            Icons.visibility_outlined,
                            size: 16,
                          ),
                          label: const Text('View Details'),
                        ),
                      ],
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
