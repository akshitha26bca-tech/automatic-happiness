import 'package:flutter/material.dart';

import '../models/health_category.dart';
import '../models/imaging_details.dart';
import '../state/locker_controller.dart';
import '../theme/app_layout.dart';
import '../utils/date_formatter.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/stat_tile.dart';
import 'record_detail_screen.dart';
import 'record_form_screen.dart';

class ImagingScansScreen extends StatefulWidget {
  const ImagingScansScreen({
    super.key,
    required this.controller,
  });

  final LockerController controller;

  @override
  State<ImagingScansScreen> createState() => _ImagingScansScreenState();
}

class _ImagingScansScreenState extends State<ImagingScansScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  ImagingModality? _selectedModality;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openNewScan() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => RecordFormScreen(
          controller: widget.controller,
          initialCategory: HealthCategory.imaging,
        ),
      ),
    );
  }

  Future<void> _uploadToScan(String recordId) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result =
          await widget.controller.fileService.pickReportFiles();
      if (result.files.isNotEmpty) {
        await widget.controller.addAttachmentsToRecord(recordId, result.files);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              result.files.length == 1
                  ? 'Uploaded ${result.files.first.attachment.fileName}.'
                  : 'Uploaded ${result.files.length} scan files.',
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final isDark = theme.brightness == Brightness.dark;
        const accent = Color(0xFF7C3AED);

        final allScans = widget.controller.imagingRecords;
        final filtered = allScans.where((record) {
          if (_selectedModality != null &&
              record.imagingDetails?.modality != _selectedModality) {
            return false;
          }
          return record.matchesQuery(_query);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('X-Rays & Scans'),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _openNewScan,
            icon: const Icon(Icons.upload_file_rounded),
            label: const Text('Upload Scan'),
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
                    icon: Icons.medical_information_outlined,
                    label: 'Scans',
                    value: '${allScans.length}',
                    accentColor: accent,
                  ),
                  StatTile(
                    icon: Icons.upload_file_outlined,
                    label: 'Files',
                    value: '${widget.controller.imagingFilesCount}',
                    accentColor: const Color(0xFF0F766E),
                  ),
                  StatTile(
                    icon: Icons.category_outlined,
                    label: 'Types',
                    value: '${widget.controller.imagingModalitiesCount}',
                    accentColor: const Color(0xFF2563EB),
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
                  hintText: 'Search X-ray, MRI, CT, body part, or radiologist...',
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
                        label: Text('All (${allScans.length})'),
                        selected: _selectedModality == null,
                        onSelected: (_) {
                          setState(() {
                            _selectedModality = null;
                          });
                        },
                      ),
                    ),
                    ...ImagingModality.values.map(
                      (modality) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(modality.label),
                          selected: _selectedModality == modality,
                          onSelected: (_) {
                            setState(() {
                              _selectedModality =
                                  _selectedModality == modality
                                      ? null
                                      : modality;
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                EmptyState(
                  icon: Icons.medical_information_outlined,
                  title: _query.isNotEmpty || _selectedModality != null
                      ? 'No matching scans'
                      : 'No X-rays or scans yet',
                  message: _query.isNotEmpty || _selectedModality != null
                      ? 'Try clearing your search or modality filter.'
                      : 'Upload X-ray, MRI, CT scan, or ultrasound images and PDF reports with radiologist impressions.',
                  actionLabel: _query.isNotEmpty || _selectedModality != null
                      ? 'Clear filters'
                      : 'Upload Scan',
                  onAction: () {
                    if (_query.isNotEmpty || _selectedModality != null) {
                      _searchController.clear();
                      setState(() {
                        _query = '';
                        _selectedModality = null;
                      });
                    } else {
                      _openNewScan();
                    }
                  },
                )
              else
                ...filtered.map((record) {
                  final details = record.imagingDetails;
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
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: accent.withAlpha(isDark ? 60 : 24),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.medical_information_outlined,
                                      color: isDark ? Colors.white : accent,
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
                              if (details != null &&
                                  details.impression.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 10),
                                Text(
                                  details.impression,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurface.withAlpha(210),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                children: <Widget>[
                                  if (details != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            accent.withAlpha(isDark ? 55 : 22),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        details.badgeLabel,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: isDark
                                              ? const Color(0xFFDDD6FE)
                                              : accent,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  if (record.attachments.isNotEmpty) ...<Widget>[
                                    const SizedBox(width: 8),
                                    Text(
                                      record.attachments.length == 1
                                          ? '1 file uploaded'
                                          : '${record.attachments.length} files uploaded',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colorScheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: () => _uploadToScan(record.id),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.upload_file_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Attach'),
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
