enum ImagingModality {
  xray,
  mri,
  ctScan,
  ultrasound,
  mammogram,
  petScan,
  other,
}

extension ImagingModalityX on ImagingModality {
  String get id {
    switch (this) {
      case ImagingModality.xray:
        return 'xray';
      case ImagingModality.mri:
        return 'mri';
      case ImagingModality.ctScan:
        return 'ct_scan';
      case ImagingModality.ultrasound:
        return 'ultrasound';
      case ImagingModality.mammogram:
        return 'mammogram';
      case ImagingModality.petScan:
        return 'pet_scan';
      case ImagingModality.other:
        return 'other';
    }
  }

  String get label {
    switch (this) {
      case ImagingModality.xray:
        return 'X-Ray';
      case ImagingModality.mri:
        return 'MRI';
      case ImagingModality.ctScan:
        return 'CT Scan';
      case ImagingModality.ultrasound:
        return 'Ultrasound';
      case ImagingModality.mammogram:
        return 'Mammogram';
      case ImagingModality.petScan:
        return 'PET Scan';
      case ImagingModality.other:
        return 'Other Scan';
    }
  }

  static ImagingModality fromId(String? value) {
    for (final modality in ImagingModality.values) {
      if (modality.id == value) {
        return modality;
      }
    }
    return ImagingModality.other;
  }
}

class ImagingDetails {
  const ImagingDetails({
    required this.modality,
    this.bodyPart = '',
    this.viewProtocol = '',
    this.radiologist = '',
    this.impression = '',
  });

  static const List<String> bodyPartPresets = <String>[
    'Chest',
    'Knee',
    'Spine',
    'Abdomen',
    'Brain',
    'Shoulder',
    'Dental',
  ];

  final ImagingModality modality;
  final String bodyPart;
  final String viewProtocol;
  final String radiologist;
  final String impression;

  String get badgeLabel {
    if (bodyPart.trim().isEmpty) {
      return modality.label;
    }
    return '${modality.label} • ${bodyPart.trim()}';
  }

  String get displaySummary {
    final parts = <String>[modality.label];
    if (bodyPart.trim().isNotEmpty) parts.add(bodyPart.trim());
    if (viewProtocol.trim().isNotEmpty) parts.add(viewProtocol.trim());
    return parts.join(' • ');
  }

  ImagingDetails copyWith({
    ImagingModality? modality,
    String? bodyPart,
    String? viewProtocol,
    String? radiologist,
    String? impression,
  }) {
    return ImagingDetails(
      modality: modality ?? this.modality,
      bodyPart: bodyPart ?? this.bodyPart,
      viewProtocol: viewProtocol ?? this.viewProtocol,
      radiologist: radiologist ?? this.radiologist,
      impression: impression ?? this.impression,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'modality': modality.id,
      'bodyPart': bodyPart,
      'viewProtocol': viewProtocol,
      'radiologist': radiologist,
      'impression': impression,
    };
  }

  factory ImagingDetails.fromJson(Map<String, dynamic> json) {
    return ImagingDetails(
      modality: ImagingModalityX.fromId(json['modality']?.toString()),
      bodyPart: json['bodyPart']?.toString().trim() ?? '',
      viewProtocol: json['viewProtocol']?.toString().trim() ?? '',
      radiologist: json['radiologist']?.toString().trim() ?? '',
      impression: json['impression']?.toString().trim() ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ImagingDetails &&
        other.modality == modality &&
        other.bodyPart == bodyPart &&
        other.viewProtocol == viewProtocol &&
        other.radiologist == radiologist &&
        other.impression == impression;
  }

  @override
  int get hashCode =>
      Object.hash(modality, bodyPart, viewProtocol, radiologist, impression);
}
