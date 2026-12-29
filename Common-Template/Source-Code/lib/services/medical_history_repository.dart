import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/medical_history_entry.dart';

class MedicalHistoryRepository {
  static const String _historyKeyBase = 'health_locker_history_v1';
  static const String _seededKeyBase = 'health_locker_history_seeded_v1';

  String _historyKey(String? userId) =>
      userId == null || userId.isEmpty ? _historyKeyBase : '${_historyKeyBase}_$userId';

  String _seededKey(String? userId) =>
      userId == null || userId.isEmpty ? _seededKeyBase : '${_seededKeyBase}_$userId';

  Future<List<MedicalHistoryEntry>> loadEntries({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final historyKey = _historyKey(userId);
    final seededKey = _seededKey(userId);
    final seeded = prefs.getBool(seededKey) ?? false;
    final raw = prefs.getString(historyKey);

    if (raw == null) {
      if (!seeded) {
        final samples = buildSampleEntries();
        await saveEntries(samples, userId: userId);
        await prefs.setBool(seededKey, true);
        return samples;
      }
      return <MedicalHistoryEntry>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <MedicalHistoryEntry>[];
      }
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(MedicalHistoryEntry.fromJson)
          .toList();
    } catch (_) {
      return <MedicalHistoryEntry>[];
    }
  }

  Future<void> saveEntries(
    List<MedicalHistoryEntry> entries, {
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(entries.map((item) => item.toJson()).toList());
    await prefs.setString(_historyKey(userId), encoded);
    await prefs.setBool(_seededKey(userId), true);
  }

  static List<MedicalHistoryEntry> buildSampleEntries() {
    final now = DateTime.now();
    return <MedicalHistoryEntry>[
      MedicalHistoryEntry(
        id: 'sample-history-allergy',
        type: MedicalHistoryType.allergy,
        title: 'Seasonal Pollen Allergy',
        recordedDate: DateTime(now.year - 2, 3, 10),
        status: MedicalHistoryStatus.managed,
        doctorOrHospital: 'Greenview Clinic',
        severity: 'Mild',
        notes: 'Triggered in spring; managed with nightly Cetirizine 10 mg.',
        createdAt: now.subtract(const Duration(days: 60)),
        updatedAt: now.subtract(const Duration(days: 20)),
      ),
      MedicalHistoryEntry(
        id: 'sample-history-surgery',
        type: MedicalHistoryType.surgery,
        title: 'Appendectomy',
        recordedDate: DateTime(now.year - 5, 8, 22),
        status: MedicalHistoryStatus.resolved,
        doctorOrHospital: 'City General Hospital',
        severity: 'Moderate',
        notes: 'Laparoscopic procedure with uncomplicated recovery.',
        createdAt: now.subtract(const Duration(days: 120)),
        updatedAt: now.subtract(const Duration(days: 120)),
      ),
      MedicalHistoryEntry(
        id: 'sample-history-family',
        type: MedicalHistoryType.familyHistory,
        title: 'Hypertension (Father)',
        recordedDate: DateTime(now.year - 1, 1, 5),
        status: MedicalHistoryStatus.active,
        doctorOrHospital: '',
        severity: 'Moderate',
        notes: 'Check blood pressure and lipid profile annually.',
        createdAt: now.subtract(const Duration(days: 90)),
        updatedAt: now.subtract(const Duration(days: 90)),
      ),
    ];
  }
}
