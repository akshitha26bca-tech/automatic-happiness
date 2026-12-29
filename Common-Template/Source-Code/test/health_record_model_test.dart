import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:health_record_locker/models/health_category.dart';
import 'package:health_record_locker/models/health_record.dart';
import 'package:health_record_locker/models/medical_history_entry.dart';
import 'package:health_record_locker/models/report_attachment.dart';
import 'package:health_record_locker/services/record_repository.dart';
import 'package:health_record_locker/services/report_file_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('HealthRecord model', () {
    final now = DateTime(2026, 6, 15, 10, 30);
    final sample = HealthRecord(
      id: 'rec-1',
      title: 'Annual Blood Panel',
      category: HealthCategory.labReport,
      recordDate: DateTime(2026, 6, 12),
      provider: 'City Diagnostics',
      documentRef: 'Documents/Labs/blood_panel_2026.pdf',
      notes: 'Hemoglobin and cholesterol within normal range.',
      tags: const <String>['annual', 'fasting'],
      isPinned: true,
      createdAt: now,
      updatedAt: now,
    );

    test('serializes and deserializes cleanly', () {
      final json = sample.toJson();
      final restored = HealthRecord.fromJson(json);

      expect(restored.id, sample.id);
      expect(restored.title, sample.title);
      expect(restored.category, sample.category);
      expect(restored.provider, sample.provider);
      expect(restored.documentRef, sample.documentRef);
      expect(restored.notes, sample.notes);
      expect(restored.tags, sample.tags);
      expect(restored.isPinned, isTrue);
    });

    test('matchesQuery searches across title, category, notes, path, and tags', () {
      expect(sample.matchesQuery('blood'), isTrue);
      expect(sample.matchesQuery('lab report'), isTrue);
      expect(sample.matchesQuery('city diagnostics'), isTrue);
      expect(sample.matchesQuery('blood_panel_2026'), isTrue);
      expect(sample.matchesQuery('cholesterol'), isTrue);
      expect(sample.matchesQuery('fasting'), isTrue);
      expect(sample.matchesQuery('dental'), isFalse);
    });

    test('serializes and deserializes hospital and doctor names', () {
      final structured = sample.copyWith(
        hospitalName: 'City General Hospital',
        doctorName: 'Dr. Meera Nair',
      );

      final json = structured.toJson();
      expect(json['hospitalName'], 'City General Hospital');
      expect(json['doctorName'], 'Dr. Meera Nair');
      expect(json['provider'], 'City Diagnostics');

      final restored = HealthRecord.fromJson(json);
      expect(restored.hospitalName, 'City General Hospital');
      expect(restored.doctorName, 'Dr. Meera Nair');
      expect(restored.provider, 'City Diagnostics');
      expect(restored.providerLabel, 'Dr. Meera Nair • City General Hospital');

      final backup = RecordRepository.decodeBackup(
        RecordRepository.encodeExport(<HealthRecord>[structured]),
      );
      expect(backup.records.single.hospitalName, 'City General Hospital');
      expect(backup.records.single.doctorName, 'Dr. Meera Nair');
    });

    test('loads legacy JSON without hospital or doctor fields', () {
      final legacyJson = Map<String, dynamic>.from(sample.toJson())
        ..remove('hospitalName')
        ..remove('doctorName');

      final restored = HealthRecord.fromJson(legacyJson);
      expect(restored.provider, 'City Diagnostics');
      expect(restored.hospitalName, isEmpty);
      expect(restored.doctorName, isEmpty);
      expect(restored.providerLabel, 'City Diagnostics');
    });

    test('providerLabel combines structured fields and legacy fallbacks', () {
      expect(sample.providerLabel, 'City Diagnostics');

      final doctorAndHospital = sample.copyWith(
        hospitalName: 'City General Hospital',
        doctorName: 'Dr. Meera Nair',
      );
      expect(
        doctorAndHospital.providerLabel,
        'Dr. Meera Nair • City General Hospital',
      );

      final hospitalOnly = sample.copyWith(
        hospitalName: 'City General Hospital',
        doctorName: '',
      );
      expect(hospitalOnly.providerLabel, 'City General Hospital');

      final doctorOnly = sample.copyWith(
        provider: '',
        hospitalName: '',
        doctorName: 'Dr. Meera Nair',
      );
      expect(doctorOnly.providerLabel, 'Dr. Meera Nair');

      final doctorWithLegacy = sample.copyWith(
        hospitalName: '',
        doctorName: 'Dr. Meera Nair',
      );
      expect(
        doctorWithLegacy.providerLabel,
        'Dr. Meera Nair • City Diagnostics',
      );

      final legacyOnly = sample.copyWith(
        hospitalName: '',
        doctorName: '',
      );
      expect(legacyOnly.providerLabel, 'City Diagnostics');
    });

    test('matchesQuery searches hospital and doctor fields', () {
      final structured = sample.copyWith(
        hospitalName: 'City General Hospital',
        doctorName: 'Dr. Meera Nair',
      );

      expect(structured.matchesQuery('city general'), isTrue);
      expect(structured.matchesQuery('general hospital'), isTrue);
      expect(structured.matchesQuery('meera'), isTrue);
      expect(structured.matchesQuery('dr. meera nair'), isTrue);
      expect(structured.matchesQuery('dental'), isFalse);
      expect(sample.matchesQuery('meera'), isFalse);
    });

    test('matchesQuery combines tokens across title, hospital, doctor, and category', () {
      final structured = sample.copyWith(
        hospitalName: 'City General Hospital',
        doctorName: 'Dr. Meera Nair',
      );

      expect(structured.matchesQuery('meera city general'), isTrue);
      expect(structured.matchesQuery('lab meera'), isTrue);
      expect(structured.matchesQuery('annual blood diagnostics'), isTrue);
      expect(structured.matchesQuery('meera dental'), isFalse);
    });

    test('matchesQuery searches record dates in common formats', () {
      expect(sample.matchesQuery('2026'), isTrue);
      expect(sample.matchesQuery('2026-06-12'), isTrue);
      expect(sample.matchesQuery('2026-06'), isTrue);
      expect(sample.matchesQuery('12 jun 2026'), isTrue);
      expect(sample.matchesQuery('june 2026'), isTrue);
      expect(sample.matchesQuery('jun 12 2026'), isTrue);
      expect(sample.matchesQuery('12/06/2026'), isTrue);
      expect(sample.matchesQuery('06/2026'), isTrue);
      expect(sample.matchesQuery('12-jun-2026'), isTrue);
      expect(sample.matchesQuery('2025'), isFalse);
      expect(sample.matchesQuery('2026-07'), isFalse);
    });

    test('matchesQuery combines doctor and date tokens', () {
      final structured = sample.copyWith(
        hospitalName: 'City General Hospital',
        doctorName: 'Dr. Meera Nair',
      );

      expect(structured.matchesQuery('meera jun 2026'), isTrue);
      expect(structured.matchesQuery('city general 12/06/2026'), isTrue);
      expect(structured.matchesQuery('meera 2025'), isFalse);
    });

    test('parseTags trims, deduplicates, and drops empty entries', () {
      final tags = HealthRecord.parseTags(' fasting, Annual, , annual, Lab ');
      expect(tags, <String>['fasting', 'Annual', 'Lab']);
    });

    test('export and import round-trip preserves records and history', () {
      final history = <MedicalHistoryEntry>[
        MedicalHistoryEntry(
          id: 'mh-1',
          type: MedicalHistoryType.allergy,
          title: 'Peanut allergy',
          recordedDate: DateTime(2025, 3, 10),
          status: MedicalHistoryStatus.active,
          severity: 'Severe',
          notes: 'Carry epipen.',
          createdAt: DateTime(2025, 3, 10),
          updatedAt: DateTime(2025, 3, 10),
        ),
      ];

      final exported = RecordRepository.encodeExport(
        <HealthRecord>[sample],
        historyEntries: history,
      );
      final backup = RecordRepository.decodeBackup(exported);

      expect(backup.records.length, 1);
      expect(backup.records.first.title, sample.title);
      expect(backup.records.first.category, HealthCategory.labReport);
      expect(backup.historyEntries.length, 1);
      expect(backup.historyEntries.first.title, 'Peanut allergy');
      expect(backup.historyEntries.first.type, MedicalHistoryType.allergy);
    });

    test('serializes attachments and matches attachment filenames in search', () {
      final attachment = ReportAttachment(
        id: 'att-1',
        fileName: 'lipid_profile_2026.pdf',
        extension: 'pdf',
        sizeBytes: 256000,
        uploadedAt: now,
      );
      final withFile = sample.copyWith(
        attachments: <ReportAttachment>[attachment],
      );

      final restored = HealthRecord.fromJson(withFile.toJson());
      expect(restored.attachments.length, 1);
      expect(restored.attachments.first.fileName, 'lipid_profile_2026.pdf');
      expect(restored.attachments.first.isPdf, isTrue);
      expect(restored.attachments.first.formattedSize, '250 KB');
      expect(restored.matchesQuery('lipid_profile'), isTrue);
      expect(
        ReportAttachment.titleFromFileName('CBC_Report_2026.pdf'),
        'CBC Report 2026',
      );
    });

    test('ReportFileService saves, loads, and deletes attachment bytes', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final service = ReportFileService();
      final payload = Uint8List.fromList(<int>[1, 2, 3, 4, 5]);

      await service.saveFileBytes(
        userId: 'user-1',
        attachmentId: 'att-1',
        bytes: payload,
      );
      final loaded = await service.loadFileBytes(
        userId: 'user-1',
        attachmentId: 'att-1',
      );
      expect(loaded, payload);

      await service.deleteFileBytes(userId: 'user-1', attachmentId: 'att-1');
      final afterDelete = await service.loadFileBytes(
        userId: 'user-1',
        attachmentId: 'att-1',
      );
      expect(afterDelete, isNull);
    });

    test('ReportFileService validates supported file types and sizes', () {
      expect(ReportFileService.isSupportedExtension('PDF'), isTrue);
      expect(ReportFileService.isSupportedExtension('.Jpg'), isTrue);
      expect(ReportFileService.isSupportedExtension('webp'), isTrue);
      expect(ReportFileService.isSupportedExtension('exe'), isFalse);
      expect(ReportFileService.isSupportedExtension(null), isFalse);
      expect(
        ReportFileService.extensionFor(fileName: 'CBC_Report.PDF'),
        'pdf',
      );
      expect(
        ReportFileService.extensionFor(extension: ' PNG ', fileName: 'scan'),
        'png',
      );

      expect(
        ReportFileService.validatePickedFile(
          fileName: 'blood_report.pdf',
          sizeBytes: 1024,
        ),
        isNull,
      );
      expect(
        ReportFileService.validatePickedFile(
          fileName: 'prescription_photo.jpg',
          sizeBytes: ReportFileService.maxFileSizeBytes,
        ),
        isNull,
      );
      expect(
        ReportFileService.validatePickedFile(
          fileName: 'scan_report.png',
          sizeBytes: ReportFileService.maxFileSizeBytes + 1,
        ),
        contains('exceeds the 2 MB per-file limit'),
      );
      expect(
        ReportFileService.validatePickedFile(
          fileName: 'malware.exe',
          sizeBytes: 10,
        ),
        contains('is not a supported file type'),
      );
      expect(
        ReportFileService.validatePickedFile(
          fileName: 'noextension',
          sizeBytes: 10,
        ),
        contains('has no file extension'),
      );
      expect(
        ReportFileService.validatePickedFile(
          fileName: 'empty_lab_report.pdf',
          sizeBytes: 0,
        ),
        contains('is empty'),
      );
    });

    test('ReportFileService rejects empty and oversized files before storage',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final service = ReportFileService();

      await expectLater(
        service.saveFileBytes(
          userId: 'user-1',
          attachmentId: 'att-empty',
          bytes: Uint8List(0),
        ),
        throwsArgumentError,
      );
      await expectLater(
        service.saveFileBytes(
          userId: 'user-1',
          attachmentId: 'att-oversized',
          bytes: Uint8List(ReportFileService.maxFileSizeBytes + 1),
        ),
        throwsArgumentError,
      );
    });
  });
}
