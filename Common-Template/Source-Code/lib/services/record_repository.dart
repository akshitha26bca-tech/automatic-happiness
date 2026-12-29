import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/blood_test_result.dart';
import '../models/health_category.dart';
import '../models/health_record.dart';
import '../models/medical_history_entry.dart';
import '../models/imaging_details.dart';
import '../models/prescription_medication.dart';

class LockerBackup {
  const LockerBackup({
    required this.records,
    required this.historyEntries,
  });

  final List<HealthRecord> records;
  final List<MedicalHistoryEntry> historyEntries;
}

class RecordRepository {
  static const String _recordsKeyBase = 'health_locker_records_v1';
  static const String _seededKeyBase = 'health_locker_seeded_v1';
  static const String _themeModeKey = 'health_locker_theme_mode_v1';

  String _recordsKey(String? userId) =>
      userId == null || userId.isEmpty ? _recordsKeyBase : '${_recordsKeyBase}_$userId';

  String _seededKey(String? userId) =>
      userId == null || userId.isEmpty ? _seededKeyBase : '${_seededKeyBase}_$userId';

  Future<List<HealthRecord>> loadRecords({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final recordsKey = _recordsKey(userId);
    final seededKey = _seededKey(userId);
    final seeded = prefs.getBool(seededKey) ?? false;
    final raw = prefs.getString(recordsKey);

    if (raw == null) {
      if (!seeded) {
        final samples = buildSampleRecords();
        await saveRecords(samples, userId: userId);
        await prefs.setBool(seededKey, true);
        return samples;
      }
      return <HealthRecord>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <HealthRecord>[];
      }
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(HealthRecord.fromJson)
          .toList();
    } catch (_) {
      return <HealthRecord>[];
    }
  }

  Future<void> saveRecords(List<HealthRecord> records, {String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      records.map((record) => record.toJson()).toList(),
    );
    await prefs.setString(_recordsKey(userId), encoded);
    await prefs.setBool(_seededKey(userId), true);
  }

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_themeModeKey);
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode.name);
  }

  static String encodeExport(
    List<HealthRecord> records, {
    List<MedicalHistoryEntry> historyEntries = const <MedicalHistoryEntry>[],
  }) {
    const encoder = JsonEncoder.withIndent('  ');
    final payload = <String, dynamic>{
      'app': 'health_record_locker',
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'records': records.map((record) => record.toJson()).toList(),
      'historyEntries': historyEntries.map((entry) => entry.toJson()).toList(),
    };
    return encoder.convert(payload);
  }

  static LockerBackup decodeBackup(String rawJson) {
    final decoded = jsonDecode(rawJson);
    List<dynamic> recordList;
    List<dynamic> historyList = const <dynamic>[];

    if (decoded is List) {
      recordList = decoded;
    } else if (decoded is Map<String, dynamic>) {
      if (decoded['records'] is List) {
        recordList = decoded['records'] as List<dynamic>;
      } else {
        throw const FormatException(
          'Expected a JSON list of records or an export object containing \"records\".',
        );
      }
      if (decoded['historyEntries'] is List) {
        historyList = decoded['historyEntries'] as List<dynamic>;
      } else if (decoded['medicalHistory'] is List) {
        historyList = decoded['medicalHistory'] as List<dynamic>;
      }
    } else if (decoded is Map) {
      final map = decoded.map((key, value) => MapEntry(key.toString(), value));
      if (map['records'] is List) {
        recordList = map['records'] as List<dynamic>;
      } else {
        throw const FormatException(
          'Expected a JSON list of records or an export object containing \"records\".',
        );
      }
      if (map['historyEntries'] is List) {
        historyList = map['historyEntries'] as List<dynamic>;
      } else if (map['medicalHistory'] is List) {
        historyList = map['medicalHistory'] as List<dynamic>;
      }
    } else {
      throw const FormatException(
        'Expected a JSON list of records or an export object containing \"records\".',
      );
    }

    final parsedRecords = <HealthRecord>[];
    for (final entry in recordList) {
      if (entry is Map<String, dynamic>) {
        parsedRecords.add(HealthRecord.fromJson(entry));
      } else if (entry is Map) {
        parsedRecords.add(
          HealthRecord.fromJson(
            entry.map((key, value) => MapEntry(key.toString(), value)),
          ),
        );
      }
    }

    final parsedHistory = <MedicalHistoryEntry>[];
    for (final entry in historyList) {
      if (entry is Map<String, dynamic>) {
        parsedHistory.add(MedicalHistoryEntry.fromJson(entry));
      } else if (entry is Map) {
        parsedHistory.add(
          MedicalHistoryEntry.fromJson(
            entry.map((key, value) => MapEntry(key.toString(), value)),
          ),
        );
      }
    }

    return LockerBackup(
      records: parsedRecords,
      historyEntries: parsedHistory,
    );
  }

  static List<HealthRecord> decodeImport(String rawJson) {
    return decodeBackup(rawJson).records;
  }
  static List<HealthRecord> buildSampleRecords() {
    final now = DateTime.now();
    return <HealthRecord>[
      HealthRecord(
        id: 'sample-cbc-2026',
        title: 'Annual Complete Blood Count (CBC)',
        category: HealthCategory.labReport,
        recordDate: DateTime(now.year, now.month, 12),
        provider: 'City Diagnostics Lab',
        documentRef: 'Documents/Health/Labs/CBC_${now.year}.pdf',
        notes:
            'Fasting sample. Hemoglobin, WBC, and platelet counts are all within normal reference range. Re-check Vitamin D at next annual visit.',
        tags: const <String>['fasting', 'annual', 'bloodwork'],
        bloodTestResults: const <BloodTestResult>[
          BloodTestResult(
            name: 'Hemoglobin',
            value: '14.2',
            unit: 'g/dL',
            referenceRange: '12.0–17.0',
            status: BloodResultStatus.normal,
          ),
          BloodTestResult(
            name: 'WBC Count',
            value: '6.8',
            unit: '10³/µL',
            referenceRange: '4.0–11.0',
            status: BloodResultStatus.normal,
          ),
          BloodTestResult(
            name: 'Platelets',
            value: '245',
            unit: '10³/µL',
            referenceRange: '150–450',
            status: BloodResultStatus.normal,
          ),
          BloodTestResult(
            name: 'Vitamin D (25-OH)',
            value: '24',
            unit: 'ng/mL',
            referenceRange: '30–100',
            status: BloodResultStatus.low,
          ),
        ],
        isPinned: true,
        createdAt: now.subtract(const Duration(days: 14)),
        updatedAt: now.subtract(const Duration(days: 14)),
      ),
      HealthRecord(
        id: 'sample-rx-allergy',
        title: 'Seasonal Allergy Prescription',
        category: HealthCategory.prescription,
        recordDate: DateTime(now.year, now.month, 4),
        provider: 'Dr. Meera Nair — Greenview Clinic',
        documentRef: 'Photos/Prescriptions/allergy_rx_${now.year}.jpg',
        notes:
            'Cetirizine 10 mg once daily at bedtime for 30 days during pollen season. Follow up if symptoms persist past 4 weeks.',
        tags: const <String>['allergy', 'active'],
        medications: const <PrescriptionMedication>[
          PrescriptionMedication(
            name: 'Cetirizine',
            dosage: '10 mg',
            frequency: 'At bedtime',
            duration: '30 days',
            instructions: 'Take with water before sleep.',
            isActive: true,
          ),
          PrescriptionMedication(
            name: 'Saline Nasal Spray',
            dosage: '2 sprays',
            frequency: 'Twice daily',
            duration: '14 days',
            instructions: 'Use in each nostril morning and evening.',
            isActive: true,
          ),
        ],
        isPinned: false,
        createdAt: now.subtract(const Duration(days: 22)),
        updatedAt: now.subtract(const Duration(days: 20)),
      ),
      HealthRecord(
        id: 'sample-xray-chest',
        title: 'Chest X-Ray (PA View)',
        category: HealthCategory.imaging,
        recordDate: DateTime(now.year, now.month - 1, 18),
        provider: 'Metro Imaging Center',
        documentRef: 'Drive/Medical/Imaging/chest_xray_report.pdf',
        notes:
            'Clear lung fields, normal cardiac silhouette. Routine pre-travel checkup.',
        tags: const <String>['xray', 'routine'],
        imagingDetails: const ImagingDetails(
          modality: ImagingModality.xray,
          bodyPart: 'Chest',
          viewProtocol: 'PA View',
          radiologist: 'Dr. Arvind Rao',
          impression:
              'No acute cardiopulmonary abnormality. Normal lung fields and heart size.',
        ),
        isPinned: false,
        createdAt: now.subtract(const Duration(days: 40)),
        updatedAt: now.subtract(const Duration(days: 40)),
      ),
      HealthRecord(
        id: 'sample-vax-flu',
        title: 'Influenza Booster Certificate',
        category: HealthCategory.vaccination,
        recordDate: DateTime(now.year, now.month - 2, 9),
        provider: 'Community Health Pharmacy',
        documentRef: 'Downloads/flu_vaccine_certificate_${now.year}.pdf',
        notes:
            'Quadrivalent seasonal flu shot administered in left arm. Next dose due next autumn.',
        tags: const <String>['vaccine', 'flu', 'annual'],
        isPinned: true,
        createdAt: now.subtract(const Duration(days: 65)),
        updatedAt: now.subtract(const Duration(days: 65)),
      ),
      HealthRecord(
        id: 'sample-insurance-card',
        title: 'Family Health Policy Card & Summary',
        category: HealthCategory.insurance,
        recordDate: DateTime(now.year, 1, 15),
        provider: 'CareShield Health Insurance',
        documentRef: 'Documents/Health/Insurance/policy_summary_${now.year}.pdf',
        notes:
            'Policy renewal date in January. Keep TPA helpline number handy for cashless hospitalization.',
        tags: const <String>['policy', 'emergency'],
        isPinned: false,
        createdAt: now.subtract(const Duration(days: 90)),
        updatedAt: now.subtract(const Duration(days: 90)),
      ),
    ];
  }
}




