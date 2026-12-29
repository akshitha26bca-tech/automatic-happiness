class ReportAttachment {
  const ReportAttachment({
    required this.id,
    required this.fileName,
    required this.extension,
    required this.sizeBytes,
    required this.uploadedAt,
  });

  final String id;
  final String fileName;
  final String extension;
  final int sizeBytes;
  final DateTime uploadedAt;

  String get normalizedExtension => extension.trim().toLowerCase();

  bool get isImage {
    switch (normalizedExtension) {
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'webp':
      case 'gif':
        return true;
      default:
        return false;
    }
  }

  bool get isPdf => normalizedExtension == 'pdf';

  String get formattedSize {
    if (sizeBytes < 1024) {
      return '$sizeBytes B';
    }
    final kb = sizeBytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(kb >= 100 ? 0 : 1)} KB';
    }
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(2)} MB';
  }

  String get typeLabel {
    if (normalizedExtension.isEmpty) return 'FILE';
    return normalizedExtension.toUpperCase();
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'fileName': fileName,
      'extension': normalizedExtension,
      'sizeBytes': sizeBytes,
      'uploadedAt': uploadedAt.toIso8601String(),
    };
  }

  factory ReportAttachment.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final name = json['fileName']?.toString().trim() ?? 'report';
    final rawExt = json['extension']?.toString().trim() ?? '';
    final inferredExt = rawExt.isNotEmpty ? rawExt : extractExtension(name);
    final rawSize = json['sizeBytes'];
    final size = rawSize is num ? rawSize.toInt() : 0;

    return ReportAttachment(
      id: (json['id']?.toString().trim().isNotEmpty ?? false)
          ? json['id'].toString().trim()
          : 'att-${now.microsecondsSinceEpoch}',
      fileName: name,
      extension: inferredExt.toLowerCase(),
      sizeBytes: size < 0 ? 0 : size,
      uploadedAt: DateTime.tryParse(json['uploadedAt']?.toString() ?? '') ?? now,
    );
  }

  static String extractExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex == fileName.length - 1) {
      return '';
    }
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  static String titleFromFileName(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    final base = dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
    final cleaned = base
        .replaceAll(RegExp(r'[_\-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return fileName;
    return cleaned[0].toUpperCase() + cleaned.substring(1);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReportAttachment &&
        other.id == id &&
        other.fileName == fileName &&
        other.extension == extension &&
        other.sizeBytes == sizeBytes;
  }

  @override
  int get hashCode => Object.hash(id, fileName, extension, sizeBytes);
}
