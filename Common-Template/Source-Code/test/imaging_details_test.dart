import 'package:flutter_test/flutter_test.dart';
import 'package:health_record_locker/models/health_category.dart';
import 'package:health_record_locker/models/health_record.dart';
import 'package:health_record_locker/models/imaging_details.dart';

void main() {
  group('ImagingDetails', () {
    test('formats badge and display summaries cleanly', () {
      const details = ImagingDetails(
        modality: ImagingModality.mri,
        bodyPart: 'Knee',
        viewProtocol: 'With Contrast',
        radiologist: 'Dr. Arvind Rao',
        impression: 'Mild meniscus strain.',
      );

      expect(details.badgeLabel, 'MRI • Knee');
      expect(details.displaySummary, 'MRI • Knee • With Contrast');
    });

    test('serializes and integrates with HealthRecord search', () {
      final now = DateTime(2026, 6, 15);
      final record = HealthRecord(
        id: 'img-1',
        title: 'Right Knee MRI',
        category: HealthCategory.imaging,
        recordDate: now,
        imagingDetails: const ImagingDetails(
          modality: ImagingModality.mri,
          bodyPart: 'Right Knee',
          viewProtocol: 'Sagittal T2',
          radiologist: 'Dr. Arvind Rao',
          impression: 'Intact ACL, mild effusion.',
        ),
        createdAt: now,
        updatedAt: now,
      );

      final restored = HealthRecord.fromJson(record.toJson());
      expect(restored.hasImagingDetails, isTrue);
      expect(restored.imagingDetails?.modality, ImagingModality.mri);
      expect(restored.matchesQuery('sagittal'), isTrue);
      expect(restored.matchesQuery('arvind rao'), isTrue);
      expect(restored.matchesQuery('effusion'), isTrue);
      expect(ImagingDetails.bodyPartPresets.isNotEmpty, isTrue);
    });
  });
}
