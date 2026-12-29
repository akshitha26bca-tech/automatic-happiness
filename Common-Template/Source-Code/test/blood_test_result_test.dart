import 'package:flutter_test/flutter_test.dart';
import 'package:health_record_locker/models/blood_test_result.dart';
import 'package:health_record_locker/models/health_category.dart';
import 'package:health_record_locker/models/health_record.dart';

void main() {

  group('BloodTestResult', () {
    /*hi
    
    
    */
    test('infers status accurately for range, less-than, and greater-than', () {
      expect(
        BloodTestResult.inferStatus(value: '14.2', referenceRange: '12.0–17.0'),
        BloodResultStatus.normal,
      );
      expect(
        BloodTestResult.inferStatus(value: '10.5', referenceRange: '12.0-17.0'),
        BloodResultStatus.low,
      );
      expect(
        BloodTestResult.inferStatus(value: '18.4', referenceRange: '12.0-17.0'),
        BloodResultStatus.high,
      );
      expect(
        BloodTestResult.inferStatus(value: '5.4', referenceRange: '< 5.7'),
        BloodResultStatus.normal,
      );
      expect(
        BloodTestResult.inferStatus(value: '6.2', referenceRange: '< 5.7'),
        BloodResultStatus.high,
      );
      expect(
        BloodTestResult.inferStatus(value: '32', referenceRange: '> 40'),
        BloodResultStatus.low,
      );
    });

    test('serializes and integrates with HealthRecord search and counts', () {
      final now = DateTime(2026, 6, 15);
      final record = HealthRecord(
        id: 'blood-1',
        title: 'Annual Lab Panel',
        category: HealthCategory.labReport,
        recordDate: now,
        bloodTestResults: const <BloodTestResult>[
          BloodTestResult(
            name: 'Hemoglobin',
            value: '14.2',
            unit: 'g/dL',
            referenceRange: '12.0–17.0',
            status: BloodResultStatus.normal,
          ),
          BloodTestResult(
            name: 'HbA1c',
            value: '6.1',
            unit: '%',
            referenceRange: '< 5.7',
            status: BloodResultStatus.high,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final restored = HealthRecord.fromJson(record.toJson());
      expect(restored.bloodTestResults.length, 2);
      expect(restored.flaggedBloodResultsCount, 1);
      expect(restored.matchesQuery('hba1c'), isTrue);
      expect(restored.matchesQuery('14.2'), isTrue);
      expect(BloodTestPanelPreset.presets.isNotEmpty, isTrue);
    });
  });
}
