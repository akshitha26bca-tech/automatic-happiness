import 'package:flutter_test/flutter_test.dart';
import 'package:health_record_locker/models/medical_history_entry.dart';
import 'package:health_record_locker/services/medical_history_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('MedicalHistoryEntry', () {
    final now = DateTime(2026, 6, 15);
    final entry = MedicalHistoryEntry(
      id: 'mh-1',
      type: MedicalHistoryType.surgery,
      title: 'Appendectomy',
      recordedDate: DateTime(2021, 8, 22),
      status: MedicalHistoryStatus.resolved,
      doctorOrHospital: 'City General Hospital',
      severity: 'Moderate',
      notes: 'Laparoscopic procedure with smooth recovery.',
      createdAt: now,
      updatedAt: now,
    );

    test('serializes and deserializes cleanly', () {
      final restored = MedicalHistoryEntry.fromJson(entry.toJson());
      expect(restored.id, entry.id);
      expect(restored.type, MedicalHistoryType.surgery);
      expect(restored.status, MedicalHistoryStatus.resolved);
      expect(restored.severity, 'Moderate');
      expect(restored.doctorOrHospital, 'City General Hospital');
    });

    test('matchesQuery searches across title, type, status, hospital, notes', () {
      expect(entry.matchesQuery('appendectomy'), isTrue);
      expect(entry.matchesQuery('surgery'), isTrue);
      expect(entry.matchesQuery('resolved'), isTrue);
      expect(entry.matchesQuery('city general'), isTrue);
      expect(entry.matchesQuery('laparoscopic'), isTrue);
      expect(entry.matchesQuery('migraine'), isFalse);
    });

    test('repository seeds per-user sample entries and persists updates',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final repo = MedicalHistoryRepository();

      final initial = await repo.loadEntries(userId: 'user-a');
      expect(initial.length, 3);

      await repo.saveEntries(<MedicalHistoryEntry>[entry], userId: 'user-a');
      final reloaded = await repo.loadEntries(userId: 'user-a');
      expect(reloaded.length, 1);
      expect(reloaded.first.title, 'Appendectomy');

      final otherUser = await repo.loadEntries(userId: 'user-b');
      expect(otherUser.length, 3);
    });
  });
}
