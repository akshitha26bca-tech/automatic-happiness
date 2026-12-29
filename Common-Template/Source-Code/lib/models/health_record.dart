import 'blood_test_result.dart';
import 'health_category.dart';
import 'imaging_details.dart';
import 'prescription_medication.dart';
import 'report_attachment.dart';

class HealthRecord {
  const HealthRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.recordDate,
    this.provider = '',
    this.hospitalName = '',
    this.doctorName = '',
    this.documentRef = '',
    this.notes = '',
    this.tags = const <String>[],
    this.attachments = const <ReportAttachment>[],
    this.bloodTestResults = const <BloodTestResult>[],
    this.medications = const <PrescriptionMedication>[],
    this.imagingDetails,
    this.isPinned = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final HealthCategory category;
  final DateTime recordDate;

  /// Legacy single-line care provider label kept for older saved records.
  final String provider;

  /// Hospital, clinic, or lab where the record was created.
  final String hospitalName;

  /// Treating doctor or specialist named on the record.
  final String doctorName;
  final String documentRef;
  final String notes;
  final List<String> tags;
  final List<ReportAttachment> attachments;
  final List<BloodTestResult> bloodTestResults;
  final List<PrescriptionMedication> medications;
  final ImagingDetails? imagingDetails;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Combined doctor/hospital label for cards and summaries, falling back to
  /// the legacy [provider] value for records saved before those fields existed.
  String get providerLabel {
    final hospital = hospitalName.trim();
    final doctor = doctorName.trim();
    final legacy = provider.trim();
    final parts = <String>[
      if (doctor.isNotEmpty) doctor,
      if (hospital.isNotEmpty) hospital,
    ];
    if (parts.isNotEmpty) {
      // Older records store a single provider string; keep showing it when a
      // doctor has been added later but no structured hospital is set.
      if (hospital.isEmpty && legacy.isNotEmpty) {
        parts.add(legacy);
      }
      return parts.join(' • ');
    }
    return legacy;
  }

  bool get hasBloodTestResults => bloodTestResults.isNotEmpty;

  int get flaggedBloodResultsCount =>
      bloodTestResults.where((item) => item.status.isFlagged).length;

  bool get hasMedications => medications.isNotEmpty;

  int get activeMedicationsCount =>
      medications.where((item) => item.isActive).length;

  bool get hasImagingDetails => imagingDetails != null;

  HealthRecord copyWith({
    String? id,
    String? title,
    HealthCategory? category,
    DateTime? recordDate,
    String? provider,
    String? hospitalName,
    String? doctorName,
    String? documentRef,
    String? notes,
    List<String>? tags,
    List<ReportAttachment>? attachments,
    List<BloodTestResult>? bloodTestResults,
    List<PrescriptionMedication>? medications,
    ImagingDetails? imagingDetails,
    bool clearImagingDetails = false,
    bool? isPinned,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HealthRecord(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      recordDate: recordDate ?? this.recordDate,
      provider: provider ?? this.provider,
      hospitalName: hospitalName ?? this.hospitalName,
      doctorName: doctorName ?? this.doctorName,
      documentRef: documentRef ?? this.documentRef,
      notes: notes ?? this.notes,
      tags: tags ?? this.tags,
      attachments: attachments ?? this.attachments,
      bloodTestResults: bloodTestResults ?? this.bloodTestResults,
      medications: medications ?? this.medications,
      imagingDetails:
          clearImagingDetails ? null : (imagingDetails ?? this.imagingDetails),
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static const List<String> _monthShortNames = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _monthFullNames = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String _dateSearchText(DateTime date) {
    final monthShort = _monthShortNames[date.month - 1].toLowerCase();
    final monthFull = _monthFullNames[date.month - 1].toLowerCase();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return <String>[
      '$day $monthShort ${date.year}',
      '$day $monthFull ${date.year}',
      '$monthShort $day ${date.year}',
      '$monthFull $day ${date.year}',
      '${date.year}-$month-$day',
      '${date.year}-$month',
      '$day/$month/${date.year}',
      '$month/$day/${date.year}',
      '$month/${date.year}',
      '$day-$monthShort-${date.year}',
      '$monthShort-${date.year}',
      '${date.year}',
      monthShort,
      monthFull,
    ].join(' ').toLowerCase();
  }

  bool matchesQuery(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return true;
    }

    final searchable = StringBuffer()
      ..write('${title.toLowerCase()} ')
      ..write('${category.label.toLowerCase()} ')
      ..write('${category.id.replaceAll('_', ' ')} ')
      ..write('${provider.toLowerCase()} ')
      ..write('${providerLabel.toLowerCase()} ')
      ..write('${hospitalName.toLowerCase()} ')
      ..write('${doctorName.toLowerCase()} ')
      ..write('${documentRef.toLowerCase()} ')
      ..write('${notes.toLowerCase()} ')
      ..write('${_dateSearchText(recordDate)} ');

    for (final tag in tags) {
      searchable.write('${tag.toLowerCase()} ');
    }
    for (final attachment in attachments) {
      searchable.write('${attachment.fileName.toLowerCase()} ');
    }
    for (final result in bloodTestResults) {
      searchable
        ..write('${result.name.toLowerCase()} ')
        ..write('${result.value.toLowerCase()} ')
        ..write('${result.unit.toLowerCase()} ')
        ..write('${result.formattedValue.toLowerCase()} ');
    }
    for (final med in medications) {
      searchable
        ..write('${med.name.toLowerCase()} ')
        ..write('${med.dosage.toLowerCase()} ')
        ..write('${med.frequency.toLowerCase()} ')
        ..write('${med.duration.toLowerCase()} ')
        ..write('${med.instructions.toLowerCase()} ')
        ..write('${med.displayTitle.toLowerCase()} ')
        ..write('${med.scheduleSummary.toLowerCase()} ');
    }
    final imaging = imagingDetails;
    if (imaging != null) {
      searchable
        ..write('${imaging.modality.label.toLowerCase()} ')
        ..write('${imaging.modality.id} ')
        ..write('${imaging.bodyPart.toLowerCase()} ')
        ..write('${imaging.viewProtocol.toLowerCase()} ')
        ..write('${imaging.radiologist.toLowerCase()} ')
        ..write('${imaging.impression.toLowerCase()} ')
        ..write('${imaging.badgeLabel.toLowerCase()} ');
    }

    final searchableText = searchable.toString();
    if (searchableText.contains(query)) {
      return true;
    }

    // Allow queries whose words are spread across fields, e.g.
    // "meera city general" (doctor + hospital) or "meera jun 2026".
    final tokens = query
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty);
    return tokens.every((token) => searchableText.contains(token));
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'category': category.id,
      'recordDate': recordDate.toIso8601String(),
      'provider': provider,
      'hospitalName': hospitalName,
      'doctorName': doctorName,
      'documentRef': documentRef,
      'notes': notes,
      'tags': tags,
      'attachments': attachments.map((item) => item.toJson()).toList(),
      'bloodTestResults':
          bloodTestResults.map((item) => item.toJson()).toList(),
      'medications': medications.map((item) => item.toJson()).toList(),
      'imagingDetails': imagingDetails?.toJson(),
      'isPinned': isPinned,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory HealthRecord.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final parsedTags = <String>[];
    if (rawTags is List) {
      for (final item in rawTags) {
        final cleaned = item.toString().trim();
        if (cleaned.isNotEmpty) {
          parsedTags.add(cleaned);
        }
      }
    }

    final rawAttachments = json['attachments'];
    final parsedAttachments = <ReportAttachment>[];
    if (rawAttachments is List) {
      for (final item in rawAttachments) {
        if (item is Map<String, dynamic>) {
          parsedAttachments.add(ReportAttachment.fromJson(item));
        } else if (item is Map) {
          parsedAttachments.add(
            ReportAttachment.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          );
        }
      }
    }

    final rawBloodResults = json['bloodTestResults'];
    final parsedBloodResults = <BloodTestResult>[];
    if (rawBloodResults is List) {
      for (final item in rawBloodResults) {
        if (item is Map<String, dynamic>) {
          parsedBloodResults.add(BloodTestResult.fromJson(item));
        } else if (item is Map) {
          parsedBloodResults.add(
            BloodTestResult.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          );
        }
      }
    }

    final rawMedications = json['medications'];
    final parsedMedications = <PrescriptionMedication>[];
    if (rawMedications is List) {
      for (final item in rawMedications) {
        if (item is Map<String, dynamic>) {
          parsedMedications.add(PrescriptionMedication.fromJson(item));
        } else if (item is Map) {
          parsedMedications.add(
            PrescriptionMedication.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          );
        }
      }
    }

    ImagingDetails? parsedImaging;
    final rawImaging = json['imagingDetails'];
    if (rawImaging is Map<String, dynamic>) {
      parsedImaging = ImagingDetails.fromJson(rawImaging);
    } else if (rawImaging is Map) {
      parsedImaging = ImagingDetails.fromJson(
        rawImaging.map((key, value) => MapEntry(key.toString(), value)),
      );
    }

    final now = DateTime.now();
    final recordDate =
        DateTime.tryParse(json['recordDate']?.toString() ?? '') ?? now;
    final createdAt =
        DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? recordDate;
    final updatedAt =
        DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? createdAt;

    return HealthRecord(
      id: (json['id']?.toString().trim().isNotEmpty ?? false)
          ? json['id'].toString().trim()
          : '${now.microsecondsSinceEpoch}',
      title: json['title']?.toString().trim() ?? 'Untitled Record',
      category: HealthCategoryX.fromId(json['category']?.toString()),
      recordDate: recordDate,
      provider: json['provider']?.toString().trim() ?? '',
      hospitalName: json['hospitalName']?.toString().trim() ?? '',
      doctorName: json['doctorName']?.toString().trim() ?? '',
      documentRef: json['documentRef']?.toString().trim() ?? '',
      notes: json['notes']?.toString().trim() ?? '',
      tags: parsedTags,
      attachments: parsedAttachments,
      bloodTestResults: parsedBloodResults,
      medications: parsedMedications,
      imagingDetails: parsedImaging,
      isPinned: json['isPinned'] == true,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static List<String> parseTags(String input) {
    final seen = <String>{};
    final result = <String>[];
    for (final part in input.split(',')) {
      final cleaned = part.trim();
      if (cleaned.isNotEmpty && seen.add(cleaned.toLowerCase())) {
        result.add(cleaned);
      }
    }
    return result;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HealthRecord &&
        other.id == id &&
        other.title == title &&
        other.category == category &&
        other.recordDate == recordDate &&
        other.provider == provider &&
        other.hospitalName == hospitalName &&
        other.doctorName == doctorName &&
        other.documentRef == documentRef &&
        other.notes == notes &&
        other.isPinned == isPinned &&
        _listEquals(other.tags, tags);
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        category,
        recordDate,
        provider,
        hospitalName,
        doctorName,
        documentRef,
        notes,
        isPinned,
        Object.hashAll(tags),
      );

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

enum RecordSortOption {
  newestFirst,
  oldestFirst,
  titleAZ,
  pinnedFirst,
}

extension RecordSortOptionX on RecordSortOption {
  String get label {
    switch (this) {
      case RecordSortOption.newestFirst:
        return 'Newest first';
      case RecordSortOption.oldestFirst:
        return 'Oldest first';
      case RecordSortOption.titleAZ:
        return 'Title A–Z';
      case RecordSortOption.pinnedFirst:
        return 'Pinned first';
    }
  }
}
