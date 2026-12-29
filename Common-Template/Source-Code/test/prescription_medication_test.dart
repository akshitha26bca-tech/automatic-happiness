import 'package:flutter_test/flutter_test.dart';
import 'package:health_record_locker/models/health_category.dart';
import 'package:health_record_locker/models/health_record.dart';
import 'package:health_record_locker/models/prescription_medication.dart';

void main() {
  group('PrescriptionMedication', () {
    test('formats title and schedule summary cleanly', () {
      const med = PrescriptionMedication(
        name: 'Cetirizine',
        dosage: '10 mg',
        frequency: 'At bedtime',
        duration: '30 days',
        instructions: 'Take with water',
        isActive: true,
      );

      expect(med.displayTitle, 'Cetirizine 10 mg');
      expect(med.scheduleSummary, 'At bedtime • 30 days');
    });

    test('serializes and integrates with HealthRecord search and counts', () {
      final now = DateTime(2026, 6, 15);
      final record = HealthRecord(
        id: 'rx-1',
        title: 'Allergy Visit',
        category: HealthCategory.prescription,
        recordDate: now,
        medications: const <PrescriptionMedication>[
          PrescriptionMedication(
            name: 'Cetirizine',
            dosage: '10 mg',
            frequency: 'At bedtime',
            duration: '30 days',
            instructions: 'After dinner',
            isActive: true,
          ),
          PrescriptionMedication(
            name: 'Amoxicillin',
            dosage: '500 mg',
            frequency: 'Twice daily',
            duration: '5 days',
            isActive: false,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final restored = HealthRecord.fromJson(record.toJson());
      expect(restored.medications.length, 2);
      expect(restored.activeMedicationsCount, 1);
      expect(restored.matchesQuery('cetirizine'), isTrue);
      expect(restored.matchesQuery('500 mg'), isTrue);
      expect(restored.matchesQuery('after dinner'), isTrue);
      expect(PrescriptionMedication.frequencyPresets.isNotEmpty, isTrue);
    });
  });
}
