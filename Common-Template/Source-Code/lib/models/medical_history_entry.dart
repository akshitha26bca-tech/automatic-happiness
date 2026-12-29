import 'package:flutter/material.dart';

enum MedicalHistoryType {
  condition,
  surgery,
  allergy,
  hospitalization,
  familyHistory,
}

extension MedicalHistoryTypeX on MedicalHistoryType {
  String get id {
    switch (this) {
      case MedicalHistoryType.condition:
        return 'condition';
      case MedicalHistoryType.surgery:
        return 'surgery';
      case MedicalHistoryType.allergy:
        return 'allergy';
      case MedicalHistoryType.hospitalization:
        return 'hospitalization';
      case MedicalHistoryType.familyHistory:
        return 'family_history';
    }
  }

  String get label {
    switch (this) {
      case MedicalHistoryType.condition:
        return 'Condition';
      case MedicalHistoryType.surgery:
        return 'Surgery';
      case MedicalHistoryType.allergy:
        return 'Allergy';
      case MedicalHistoryType.hospitalization:
        return 'Hospitalization';
      case MedicalHistoryType.familyHistory:
        return 'Family History';
    }
  }

  IconData get icon {
    switch (this) {
      case MedicalHistoryType.condition:
        return Icons.monitor_heart_outlined;
      case MedicalHistoryType.surgery:
        return Icons.healing_outlined;
      case MedicalHistoryType.allergy:
        return Icons.warning_amber_rounded;
      case MedicalHistoryType.hospitalization:
        return Icons.local_hospital_outlined;
      case MedicalHistoryType.familyHistory:
        return Icons.family_restroom_outlined;
    }
  }

  Color get accentColor {
    switch (this) {
      case MedicalHistoryType.condition:
        return const Color(0xFF0F766E);
      case MedicalHistoryType.surgery:
        return const Color(0xFF2563EB);
      case MedicalHistoryType.allergy:
        return const Color(0xFFD97706);
      case MedicalHistoryType.hospitalization:
        return const Color(0xFFC2410C);
      case MedicalHistoryType.familyHistory:
        return const Color(0xFF7C3AED);
    }
  }

  static MedicalHistoryType fromId(String? value) {
    for (final type in MedicalHistoryType.values) {
      if (type.id == value) {
        return type;
      }
    }
    return MedicalHistoryType.condition;
  }
}

enum MedicalHistoryStatus {
  active,
  managed,
  resolved,
}

extension MedicalHistoryStatusX on MedicalHistoryStatus {
  String get id {
    switch (this) {
      case MedicalHistoryStatus.active:
        return 'active';
      case MedicalHistoryStatus.managed:
        return 'managed';
      case MedicalHistoryStatus.resolved:
        return 'resolved';
    }
  }

  String get label {
    switch (this) {
      case MedicalHistoryStatus.active:
        return 'Active';
      case MedicalHistoryStatus.managed:
        return 'Managed';
      case MedicalHistoryStatus.resolved:
        return 'Resolved';
    }
  }

  static MedicalHistoryStatus fromId(String? value) {
    for (final status in MedicalHistoryStatus.values) {
      if (status.id == value) {
        return status;
      }
    }
    return MedicalHistoryStatus.active;
  }
}

class MedicalHistoryEntry {
  const MedicalHistoryEntry({
    required this.id,
    required this.type,
    required this.title,
    required this.recordedDate,
    this.status = MedicalHistoryStatus.active,
    this.doctorOrHospital = '',
    this.severity = '',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  static const List<String> severityOptions = <String>[
    'Mild',
    'Moderate',
    'Severe',
  ];

  final String id;
  final MedicalHistoryType type;
  final String title;
  final DateTime recordedDate;
  final MedicalHistoryStatus status;
  final String doctorOrHospital;
  final String severity;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool matchesQuery(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    if (title.toLowerCase().contains(query)) return true;
    if (type.label.toLowerCase().contains(query)) return true;
    if (status.label.toLowerCase().contains(query)) return true;
    if (doctorOrHospital.toLowerCase().contains(query)) return true;
    if (severity.toLowerCase().contains(query)) return true;
    if (notes.toLowerCase().contains(query)) return true;
    return false;
  }

  MedicalHistoryEntry copyWith({
    String? id,
    MedicalHistoryType? type,
    String? title,
    DateTime? recordedDate,
    MedicalHistoryStatus? status,
    String? doctorOrHospital,
    String? severity,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MedicalHistoryEntry(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      recordedDate: recordedDate ?? this.recordedDate,
      status: status ?? this.status,
      doctorOrHospital: doctorOrHospital ?? this.doctorOrHospital,
      severity: severity ?? this.severity,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'type': type.id,
      'title': title,
      'recordedDate': recordedDate.toIso8601String(),
      'status': status.id,
      'doctorOrHospital': doctorOrHospital,
      'severity': severity,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory MedicalHistoryEntry.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final recordedDate =
        DateTime.tryParse(json['recordedDate']?.toString() ?? '') ?? now;
    final createdAt =
        DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? recordedDate;
    final updatedAt =
        DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? createdAt;

    return MedicalHistoryEntry(
      id: (json['id']?.toString().trim().isNotEmpty ?? false)
          ? json['id'].toString().trim()
          : 'mh-${now.microsecondsSinceEpoch}',
      type: MedicalHistoryTypeX.fromId(json['type']?.toString()),
      title: json['title']?.toString().trim() ?? 'Untitled Entry',
      recordedDate: recordedDate,
      status: MedicalHistoryStatusX.fromId(json['status']?.toString()),
      doctorOrHospital: json['doctorOrHospital']?.toString().trim() ?? '',
      severity: json['severity']?.toString().trim() ?? '',
      notes: json['notes']?.toString().trim() ?? '',
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MedicalHistoryEntry &&
        other.id == id &&
        other.type == type &&
        other.title == title &&
        other.recordedDate == recordedDate &&
        other.status == status &&
        other.doctorOrHospital == doctorOrHospital &&
        other.severity == severity &&
        other.notes == notes;
  }

  @override
  int get hashCode => Object.hash(
        id,
        type,
        title,
        recordedDate,
        status,
        doctorOrHospital,
        severity,
        notes,
      );
}
