import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/report_attachment.dart';

class PickedReportFile {
  const PickedReportFile({
    required this.attachment,
    required this.bytes,
  });

  final ReportAttachment attachment;
  final Uint8List bytes;
}

class ReportPickResult {
  const ReportPickResult({
    this.files = const <PickedReportFile>[],
    this.rejectedMessages = const <String>[],
    this.cancelled = false,
  });

  final List<PickedReportFile> files;
  final List<String> rejectedMessages;
  final bool cancelled;
}

class ReportFileService {
  static const int maxFileSizeBytes = 2 * 1024 * 1024; // 2 MB per file
  static const String maxFileSizeLabel = '2 MB';
  static const String storageKeyPrefix = 'health_locker_file_v1_';

  static const List<String> allowedExtensions = <String>[
    'pdf',
    'png',
    'jpg',
    'jpeg',
    'webp',
    'gif',
    'doc',
    'docx',
    'txt',
  ];

  static String get supportedExtensionsLabel =>
      allowedExtensions.map((extension) => extension.toUpperCase()).join(', ');

  static String normalizeExtension(String? extension) {
    var value = extension?.trim().toLowerCase() ?? '';
    if (value.startsWith('.')) {
      value = value.substring(1);
    }
    return value;
  }

  static String extensionFor({String? extension, required String fileName}) {
    final fromField = normalizeExtension(extension);
    return fromField.isNotEmpty
        ? fromField
        : ReportAttachment.extractExtension(fileName);
  }

  static bool isSupportedExtension(String? extension) =>
      allowedExtensions.contains(normalizeExtension(extension));

  /// Returns a user-facing validation error, or null when the file can be
  /// stored. The same rules apply to medical reports, prescriptions,
  /// laboratory reports, scan reports, and PDF documents.
  static String? validatePickedFile({
    required String fileName,
    required int sizeBytes,
    String? extension,
  }) {
    final displayName = fileName.trim().isEmpty ? 'Selected file' : fileName;
    final normalizedExtension = extensionFor(
      extension: extension,
      fileName: fileName,
    );

    if (normalizedExtension.isEmpty) {
      return '$displayName has no file extension. '
          'Supported types: $supportedExtensionsLabel.';
    }
    if (!allowedExtensions.contains(normalizedExtension)) {
      return '$displayName is not a supported file type. '
          'Supported types: $supportedExtensionsLabel.';
    }
    if (sizeBytes <= 0) {
      return '$displayName is empty. Choose a file with content.';
    }
    if (sizeBytes > maxFileSizeBytes) {
      return '$displayName exceeds the $maxFileSizeLabel per-file limit.';
    }
    return null;
  }

  Future<ReportPickResult> pickReportFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
      allowMultiple: true,
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return const ReportPickResult(cancelled: true);
    }

    final accepted = <PickedReportFile>[];
    final rejected = <String>[];
    var counter = 0;

    for (final file in result.files) {
      final bytes = file.bytes;
      if (bytes == null) {
        rejected.add('${file.name} could not be read.');
        continue;
      }

      final ext = extensionFor(extension: file.extension, fileName: file.name);
      final effectiveSize = file.size > bytes.length ? file.size : bytes.length;
      final validationError = validatePickedFile(
        fileName: file.name,
        sizeBytes: effectiveSize,
        extension: ext,
      );
      if (validationError != null) {
        rejected.add(validationError);
        continue;
      }
      final now = DateTime.now();
      counter++;
      final attachment = ReportAttachment(
        id: 'att-${now.microsecondsSinceEpoch}-$counter',
        fileName: file.name,
        extension: ext,
        sizeBytes: bytes.length,
        uploadedAt: now,
      );
      accepted.add(PickedReportFile(attachment: attachment, bytes: bytes));
    }

    return ReportPickResult(
      files: accepted,
      rejectedMessages: rejected,
    );
  }

  String _keyFor(String? userId, String attachmentId) {
    final scope = (userId == null || userId.isEmpty) ? 'default' : userId;
    return '$storageKeyPrefix${scope}_$attachmentId';
  }

  Future<void> saveFileBytes({
    String? userId,
    required String attachmentId,
    required Uint8List bytes,
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError('Cannot store an empty file.');
    }
    if (bytes.length > maxFileSizeBytes) {
      throw ArgumentError(
        'File exceeds the $maxFileSizeLabel per-file limit.',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFor(userId, attachmentId), base64Encode(bytes));
  }

  Future<Uint8List?> loadFileBytes({
    String? userId,
    required String attachmentId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyFor(userId, attachmentId));
    if (raw == null || raw.isEmpty) return null;

    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteFileBytes({
    String? userId,
    required String attachmentId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyFor(userId, attachmentId));
  }

  Future<void> deleteMultipleFiles({
    String? userId,
    required Iterable<String> attachmentIds,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    for (final id in attachmentIds) {
      await prefs.remove(_keyFor(userId, id));
    }
  }

  Future<void> deleteAllForUser(String? userId) async {
    final prefs = await SharedPreferences.getInstance();
    final scope = (userId == null || userId.isEmpty) ? 'default' : userId;
    final prefix = '$storageKeyPrefix${scope}_';
    final keysToRemove =
        prefs.getKeys().where((key) => key.startsWith(prefix)).toList();
    for (final key in keysToRemove) {
      await prefs.remove(key);
    }
  }
}
