import 'package:flutter/material.dart';

enum HealthCategory {
  labReport,
  prescription,
  imaging,
  vaccination,
  dischargeSummary,
  insurance,
  other,
}

extension HealthCategoryX on HealthCategory {
  String get id {
    switch (this) {
      case HealthCategory.labReport:
        return 'lab_report';
      case HealthCategory.prescription:
        return 'prescription';
      case HealthCategory.imaging:
        return 'imaging';
      case HealthCategory.vaccination:
        return 'vaccination';
      case HealthCategory.dischargeSummary:
        return 'discharge_summary';
      case HealthCategory.insurance:
        return 'insurance';
      case HealthCategory.other:
        return 'other';
    }
  }

  String get label {
    switch (this) {
      case HealthCategory.labReport:
        return 'Lab Report';
      case HealthCategory.prescription:
        return 'Prescription';
      case HealthCategory.imaging:
        return 'Imaging';
      case HealthCategory.vaccination:
        return 'Vaccination';
      case HealthCategory.dischargeSummary:
        return 'Discharge Summary';
      case HealthCategory.insurance:
        return 'Insurance';
      case HealthCategory.other:
        return 'Other';
    }
  }

  String get description {
    switch (this) {
      case HealthCategory.labReport:
        return 'Blood tests, panels, pathology, and urinalysis results.';
      case HealthCategory.prescription:
        return 'Active and past medication prescriptions and dosage notes.';
      case HealthCategory.imaging:
        return 'X-rays, MRI, CT scans, and ultrasound reports.';
      case HealthCategory.vaccination:
        return 'Immunization certificates and booster schedules.';
      case HealthCategory.dischargeSummary:
        return 'Hospital visits, procedure notes, and discharge letters.';
      case HealthCategory.insurance:
        return 'Policy cards, claim receipts, and pre-authorizations.';
      case HealthCategory.other:
        return 'Referrals, dental records, receipts, and miscellaneous notes.';
    }
  }

  IconData get icon {
    switch (this) {
      case HealthCategory.labReport:
        return Icons.science_outlined;
      case HealthCategory.prescription:
        return Icons.medication_outlined;
      case HealthCategory.imaging:
        return Icons.medical_information_outlined;
      case HealthCategory.vaccination:
        return Icons.vaccines_outlined;
      case HealthCategory.dischargeSummary:
        return Icons.local_hospital_outlined;
      case HealthCategory.insurance:
        return Icons.health_and_safety_outlined;
      case HealthCategory.other:
        return Icons.folder_outlined;
    }
  }

  Color get accentColor {
    switch (this) {
      case HealthCategory.labReport:
        return const Color(0xFF0F766E);
      case HealthCategory.prescription:
        return const Color(0xFF2563EB);
      case HealthCategory.imaging:
        return const Color(0xFF7C3AED);
      case HealthCategory.vaccination:
        return const Color(0xFF15803D);
      case HealthCategory.dischargeSummary:
        return const Color(0xFFC2410C);
      case HealthCategory.insurance:
        return const Color(0xFF0369A1);
      case HealthCategory.other:
        return const Color(0xFF475569);
    }
  }

  static HealthCategory fromId(String? value) {
    for (final category in HealthCategory.values) {
      if (category.id == value) {
        return category;
      }
    }
    return HealthCategory.other;
  }
}
