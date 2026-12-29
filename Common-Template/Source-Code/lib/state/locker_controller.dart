import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/blood_test_result.dart';
import '../models/health_category.dart';
import '../models/health_record.dart';
import '../models/imaging_details.dart';
import '../models/medical_history_entry.dart';
import '../models/prescription_medication.dart';
import '../models/report_attachment.dart';
import '../services/medical_history_repository.dart';
import '../services/record_repository.dart';
import '../services/report_file_service.dart';

class LockerController extends ChangeNotifier {
  LockerController({
    RecordRepository? repository,
    ReportFileService? fileService,
    MedicalHistoryRepository? historyRepository,
  })  : _repository = repository ?? RecordRepository(),
        _fileService = fileService ?? ReportFileService(),
        _historyRepository = historyRepository ?? MedicalHistoryRepository();

  final RecordRepository _repository;
  final ReportFileService _fileService;
  final MedicalHistoryRepository _historyRepository;

  final List<HealthRecord> _records = <HealthRecord>[];
  final List<MedicalHistoryEntry> _historyEntries = <MedicalHistoryEntry>[];
  String? _activeUserId;
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  HealthCategory? _selectedCategory;
  RecordSortOption _sortOption = RecordSortOption.pinnedFirst;
  ThemeMode _themeMode = ThemeMode.system;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  HealthCategory? get selectedCategory => _selectedCategory;
  RecordSortOption get sortOption => _sortOption;
  ThemeMode get themeMode => _themeMode;

  List<HealthRecord> get allRecords => List<HealthRecord>.unmodifiable(_records);

  int get totalCount => _records.length;

  int get pinnedCount => _records.where((record) => record.isPinned).length;

  int get totalAttachmentsCount {
    var count = 0;
    for (final record in _records) {
      count += record.attachments.length;
    }
    return count;
  }

  List<HealthRecord> get bloodTestRecords {
    final matches = _records
        .where(
          (record) =>
              record.hasBloodTestResults ||
              record.category == HealthCategory.labReport,
        )
        .toList();
    matches.sort((a, b) => b.recordDate.compareTo(a.recordDate));
    return matches;
  }

  int get totalBloodMarkersCount {
    var count = 0;
    for (final record in _records) {
      count += record.bloodTestResults.length;
    }
    return count;
  }

  int get flaggedBloodMarkersCount {
    var count = 0;
    for (final record in _records) {
      count += record.flaggedBloodResultsCount;
    }
    return count;
  }

  List<HealthRecord> get prescriptionRecords {
    final matches = _records
        .where(
          (record) =>
              record.hasMedications ||
              record.category == HealthCategory.prescription,
        )
        .toList();
    matches.sort((a, b) => b.recordDate.compareTo(a.recordDate));
    return matches;
  }

  int get totalMedicationsCount {
    var count = 0;
    for (final record in _records) {
      count += record.medications.length;
    }
    return count;
  }

  int get activeMedicationsCount {
    var count = 0;
    for (final record in _records) {
      count += record.activeMedicationsCount;
    }
    return count;
  }

  List<HealthRecord> get imagingRecords {
    final matches = _records
        .where(
          (record) =>
              record.hasImagingDetails ||
              record.category == HealthCategory.imaging,
        )
        .toList();
    matches.sort((a, b) => b.recordDate.compareTo(a.recordDate));
    return matches;
  }

  int get imagingFilesCount {
    var count = 0;
    for (final record in imagingRecords) {
      count += record.attachments.length;
    }
    return count;
  }

  int get imagingModalitiesCount {
    final seen = <ImagingModality>{};
    for (final record in imagingRecords) {
      final details = record.imagingDetails;
      if (details != null) {
        seen.add(details.modality);
      }
    }
    return seen.length;
  }

  List<MedicalHistoryEntry> get historyEntries {
    final copy = List<MedicalHistoryEntry>.from(_historyEntries);
    copy.sort((a, b) => b.recordedDate.compareTo(a.recordedDate));
    return copy;
  }

  int get historyCount => _historyEntries.length;

  int get activeHistoryCount => _historyEntries
      .where((entry) => entry.status == MedicalHistoryStatus.active)
      .length;

  int get allergyHistoryCount => _historyEntries
      .where((entry) => entry.type == MedicalHistoryType.allergy)
      .length;

  ReportFileService get fileService => _fileService;

  Future<Uint8List?> loadAttachmentBytes(String attachmentId) {
    return _fileService.loadFileBytes(
      userId: _activeUserId,
      attachmentId: attachmentId,
    );
  }

  int get categoriesUsedCount =>
      _records.map((record) => record.category).toSet().length;

  DateTime? get latestRecordDate {
    if (_records.isEmpty) {
      return null;
    }
    var latest = _records.first.recordDate;
    for (final record in _records.skip(1)) {
      if (record.recordDate.isAfter(latest)) {
        latest = record.recordDate;
      }
    }
    return latest;
  }

  List<HealthRecord> get filteredRecords {
    final matches = _records.where((record) {
      if (_selectedCategory != null && record.category != _selectedCategory) {
        return false;
      }
      return record.matchesQuery(_searchQuery);
    }).toList();

    _sortList(matches, _sortOption);
    return matches;
  }

  List<HealthRecord> recordsForCategory(
    HealthCategory category, {
    String query = '',
    RecordSortOption? sort,
  }) {
    final matches = _records.where((record) {
      if (record.category != category) {
        return false;
      }
      return record.matchesQuery(query);
    }).toList();

    _sortList(matches, sort ?? RecordSortOption.newestFirst);
    return matches;
  }

  int countForCategory(HealthCategory category) {
    var count = 0;
    for (final record in _records) {
      if (record.category == category) {
        count++;
      }
    }
    return count;
  }

  DateTime? latestDateForCategory(HealthCategory category) {
    DateTime? latest;
    for (final record in _records) {
      if (record.category != category) {
        continue;
      }
      if (latest == null || record.recordDate.isAfter(latest)) {
        latest = record.recordDate;
      }
    }
    return latest;
  }

  HealthRecord? findById(String id) {
    for (final record in _records) {
      if (record.id == id) {
        return record;
      }
    }
    return null;
  }

  List<HealthRecord> get recentRecords {
    final copy = List<HealthRecord>.from(_records);
    copy.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return copy.take(3).toList();
  }

  Future<void> initialize({String? userId}) async {
    if (userId != null) {
      _activeUserId = userId;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _repository.loadRecords(userId: _activeUserId);
      final loadedHistory =
          await _historyRepository.loadEntries(userId: _activeUserId);
      final theme = await _repository.loadThemeMode();
      _records
        ..clear()
        ..addAll(loaded);
      _historyEntries
        ..clear()
        ..addAll(loadedHistory);
      _themeMode = theme;
    } catch (error) {
      _errorMessage = 'Could not load local health records: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadThemePreference() async {
    try {
      _themeMode = await _repository.loadThemeMode();
      notifyListeners();
    } catch (_) {
      // Keep default system theme if preferences cannot be read.
    }
  }

  Future<void> setActiveUser(String? userId) async {
    if (userId == null) {
      _activeUserId = null;
      _records.clear();
      _historyEntries.clear();
      _searchQuery = '';
      _selectedCategory = null;
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    if (_activeUserId == userId && !_isLoading) {
      return;
    }

    _activeUserId = userId;
    _searchQuery = '';
    _selectedCategory = null;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _repository.loadRecords(userId: _activeUserId);
      final loadedHistory =
          await _historyRepository.loadEntries(userId: _activeUserId);
      _records
        ..clear()
        ..addAll(loaded);
      _historyEntries
        ..clear()
        ..addAll(loadedHistory);
    } catch (error) {
      _errorMessage = 'Could not load local health records: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    notifyListeners();
  }

  void setSelectedCategory(HealthCategory? category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void setSortOption(RecordSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    notifyListeners();
  }

  void clearFilters() {
    if (_searchQuery.isEmpty && _selectedCategory == null) return;
    _searchQuery = '';
    _selectedCategory = null;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _repository.saveThemeMode(mode);
  }

  void _validatePickedFiles(List<PickedReportFile> files) {
    for (final picked in files) {
      final error = ReportFileService.validatePickedFile(
        fileName: picked.attachment.fileName,
        sizeBytes: picked.bytes.length,
        extension: picked.attachment.extension,
      );
      if (error != null) {
        throw FormatException(error);
      }
    }
  }

  Future<void> addRecord({
    required String title,
    required HealthCategory category,
    required DateTime recordDate,
    String provider = '',
    String hospitalName = '',
    String doctorName = '',
    String documentRef = '',
    String notes = '',
    List<String> tags = const <String>[],
    List<PickedReportFile> newFiles = const <PickedReportFile>[],
    List<BloodTestResult> bloodTestResults = const <BloodTestResult>[],
    List<PrescriptionMedication> medications =
        const <PrescriptionMedication>[],
    ImagingDetails? imagingDetails,
    bool isPinned = false,
  }) async {
    _validatePickedFiles(newFiles);
    final now = DateTime.now();
    final attachments = <ReportAttachment>[];
    for (final picked in newFiles) {
      await _fileService.saveFileBytes(
        userId: _activeUserId,
        attachmentId: picked.attachment.id,
        bytes: picked.bytes,
      );
      attachments.add(picked.attachment);
    }

    final record = HealthRecord(
      id: 'rec-${now.microsecondsSinceEpoch}',
      title: title.trim(),
      category: category,
      recordDate: recordDate,
      provider: provider.trim(),
      hospitalName: hospitalName.trim(),
      doctorName: doctorName.trim(),
      documentRef: documentRef.trim(),
      notes: notes.trim(),
      tags: tags,
      attachments: attachments,
      bloodTestResults: bloodTestResults,
      medications: medications,
      imagingDetails: imagingDetails,
      isPinned: isPinned,
      createdAt: now,
      updatedAt: now,
    );

    _records.add(record);
    notifyListeners();
    await _persist();
  }

  Future<void> updateRecord(
    HealthRecord updated, {
    List<PickedReportFile> newFiles = const <PickedReportFile>[],
    List<String> removedAttachmentIds = const <String>[],
  }) async {
    final index = _records.indexWhere((record) => record.id == updated.id);
    if (index == -1) return;

    _validatePickedFiles(newFiles);
    if (removedAttachmentIds.isNotEmpty) {
      await _fileService.deleteMultipleFiles(
        userId: _activeUserId,
        attachmentIds: removedAttachmentIds,
      );
    }

    final mergedAttachments = List<ReportAttachment>.from(updated.attachments);
    for (final picked in newFiles) {
      await _fileService.saveFileBytes(
        userId: _activeUserId,
        attachmentId: picked.attachment.id,
        bytes: picked.bytes,
      );
      mergedAttachments.add(picked.attachment);
    }

    _records[index] = updated.copyWith(
      attachments: mergedAttachments,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> addAttachmentsToRecord(
    String recordId,
    List<PickedReportFile> files,
  ) async {
    if (files.isEmpty) return;
    final index = _records.indexWhere((record) => record.id == recordId);
    if (index == -1) return;

    final current = _records[index];
    _validatePickedFiles(files);
    final nextAttachments = List<ReportAttachment>.from(current.attachments);
    for (final picked in files) {
      await _fileService.saveFileBytes(
        userId: _activeUserId,
        attachmentId: picked.attachment.id,
        bytes: picked.bytes,
      );
      nextAttachments.add(picked.attachment);
    }

    _records[index] = current.copyWith(
      attachments: nextAttachments,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> removeAttachmentFromRecord(
    String recordId,
    String attachmentId,
  ) async {
    final index = _records.indexWhere((record) => record.id == recordId);
    if (index == -1) return;

    final current = _records[index];
    final nextAttachments = current.attachments
        .where((item) => item.id != attachmentId)
        .toList();
    if (nextAttachments.length == current.attachments.length) return;

    await _fileService.deleteFileBytes(
      userId: _activeUserId,
      attachmentId: attachmentId,
    );
    _records[index] = current.copyWith(
      attachments: nextAttachments,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> togglePin(String id) async {
    final index = _records.indexWhere((record) => record.id == id);
    if (index == -1) return;

    final current = _records[index];
    _records[index] = current.copyWith(
      isPinned: !current.isPinned,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> deleteRecord(String id) async {
    final index = _records.indexWhere((record) => record.id == id);
    if (index == -1) return;

    final removed = _records.removeAt(index);
    if (removed.attachments.isNotEmpty) {
      await _fileService.deleteMultipleFiles(
        userId: _activeUserId,
        attachmentIds: removed.attachments.map((item) => item.id),
      );
    }

    notifyListeners();
    await _persist();
  }

  String exportRecordsJson() {
    return RecordRepository.encodeExport(
      _records,
      historyEntries: _historyEntries,
    );
  }

  Future<int> importRecordsJson(String rawJson, {bool replaceAll = false}) async {
    final backup = RecordRepository.decodeBackup(rawJson);

    if (replaceAll) {
      _records
        ..clear()
        ..addAll(backup.records);
      _historyEntries
        ..clear()
        ..addAll(backup.historyEntries);
    } else {
      final existingIds = _records.map((r) => r.id).toSet();
      for (final record in backup.records) {
        if (existingIds.contains(record.id)) {
          final index = _records.indexWhere((r) => r.id == record.id);
          if (index != -1) {
            _records[index] = record;
          }
        } else {
          _records.add(record);
          existingIds.add(record.id);
        }
      }

      final existingHistoryIds = _historyEntries.map((e) => e.id).toSet();
      for (final entry in backup.historyEntries) {
        if (existingHistoryIds.contains(entry.id)) {
          final index = _historyEntries.indexWhere((e) => e.id == entry.id);
          if (index != -1) {
            _historyEntries[index] = entry;
          }
        } else {
          _historyEntries.add(entry);
          existingHistoryIds.add(entry.id);
        }
      }
    }

    notifyListeners();
    await _persist();
    await _historyRepository.saveEntries(_historyEntries, userId: _activeUserId);
    return backup.records.length + backup.historyEntries.length;
  }

  Future<int> restoreSampleRecords() async {
    final samples = RecordRepository.buildSampleRecords();
    final existingIds = _records.map((r) => r.id).toSet();
    var added = 0;

    for (final sample in samples) {
      if (existingIds.add(sample.id)) {
        _records.add(sample);
        added++;
      }
    }

    if (added > 0) {
      notifyListeners();
      await _persist();
    }
    return added;
  }

  Future<void> addHistoryEntry({
    required MedicalHistoryType type,
    required String title,
    required DateTime recordedDate,
    MedicalHistoryStatus status = MedicalHistoryStatus.active,
    String doctorOrHospital = '',
    String severity = '',
    String notes = '',
  }) async {
    final now = DateTime.now();
    final entry = MedicalHistoryEntry(
      id: 'mh-${now.microsecondsSinceEpoch}',
      type: type,
      title: title.trim(),
      recordedDate: recordedDate,
      status: status,
      doctorOrHospital: doctorOrHospital.trim(),
      severity: severity.trim(),
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
    );
    _historyEntries.add(entry);
    notifyListeners();
    await _historyRepository.saveEntries(_historyEntries, userId: _activeUserId);
  }

  Future<void> updateHistoryEntry(MedicalHistoryEntry updated) async {
    final index =
        _historyEntries.indexWhere((entry) => entry.id == updated.id);
    if (index == -1) return;
    _historyEntries[index] = updated.copyWith(updatedAt: DateTime.now());
    notifyListeners();
    await _historyRepository.saveEntries(_historyEntries, userId: _activeUserId);
  }

  Future<void> deleteHistoryEntry(String id) async {
    final before = _historyEntries.length;
    _historyEntries.removeWhere((entry) => entry.id == id);
    if (_historyEntries.length == before) return;
    notifyListeners();
    await _historyRepository.saveEntries(_historyEntries, userId: _activeUserId);
  }

  Future<void> clearAllRecords() async {
    await _fileService.deleteAllForUser(_activeUserId);
    _records.clear();
    _historyEntries.clear();
    _searchQuery = '';
    _selectedCategory = null;
    notifyListeners();
    await _persist();
    await _historyRepository.saveEntries(_historyEntries, userId: _activeUserId);
  }

  Future<void> _persist() async {
    await _repository.saveRecords(_records, userId: _activeUserId);
  }

  static void _sortList(List<HealthRecord> list, RecordSortOption option) {
    list.sort((a, b) {
      switch (option) {
        case RecordSortOption.newestFirst:
          final dateCompare = b.recordDate.compareTo(a.recordDate);
          if (dateCompare != 0) return dateCompare;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case RecordSortOption.oldestFirst:
          final dateCompare = a.recordDate.compareTo(b.recordDate);
          if (dateCompare != 0) return dateCompare;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case RecordSortOption.titleAZ:
          final titleCompare =
              a.title.toLowerCase().compareTo(b.title.toLowerCase());
          if (titleCompare != 0) return titleCompare;
          return b.recordDate.compareTo(a.recordDate);
        case RecordSortOption.pinnedFirst:
          if (a.isPinned != b.isPinned) {
            return a.isPinned ? -1 : 1;
          }
          final dateCompare = b.recordDate.compareTo(a.recordDate);
          if (dateCompare != 0) return dateCompare;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
    });
  }
}


