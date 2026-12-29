enum BloodResultStatus {
  normal,
  low,
  high,
  borderline,
  unknown,
}

extension BloodResultStatusX on BloodResultStatus {
  String get id {
    switch (this) {
      case BloodResultStatus.normal:
        return 'normal';
      case BloodResultStatus.low:
        return 'low';
      case BloodResultStatus.high:
        return 'high';
      case BloodResultStatus.borderline:
        return 'borderline';
      case BloodResultStatus.unknown:
        return 'unknown';
    }
  }

  String get label {
    switch (this) {
      case BloodResultStatus.normal:
        return 'Normal';
      case BloodResultStatus.low:
        return 'Low';
      case BloodResultStatus.high:
        return 'High';
      case BloodResultStatus.borderline:
        return 'Borderline';
      case BloodResultStatus.unknown:
        return 'Unmarked';
    }
  }

  bool get isFlagged =>
      this == BloodResultStatus.low ||
      this == BloodResultStatus.high ||
      this == BloodResultStatus.borderline;

  static BloodResultStatus fromId(String? value) {
    for (final status in BloodResultStatus.values) {
      if (status.id == value) {
        return status;
      }
    }
    return BloodResultStatus.unknown;
  }
}

class BloodTestResult {
  const BloodTestResult({
    required this.name,
    required this.value,
    this.unit = '',
    this.referenceRange = '',
    this.status = BloodResultStatus.unknown,
  });

  final String name;
  final String value;
  final String unit;
  final String referenceRange;
  final BloodResultStatus status;

  String get formattedValue =>
      unit.trim().isEmpty ? value.trim() : '${value.trim()} ${unit.trim()}';

  BloodTestResult copyWith({
    String? name,
    String? value,
    String? unit,
    String? referenceRange,
    BloodResultStatus? status,
  }) {
    return BloodTestResult(
      name: name ?? this.name,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      referenceRange: referenceRange ?? this.referenceRange,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'value': value,
      'unit': unit,
      'referenceRange': referenceRange,
      'status': status.id,
    };
  }

  factory BloodTestResult.fromJson(Map<String, dynamic> json) {
    return BloodTestResult(
      name: json['name']?.toString().trim() ?? '',
      value: json['value']?.toString().trim() ?? '',
      unit: json['unit']?.toString().trim() ?? '',
      referenceRange: json['referenceRange']?.toString().trim() ?? '',
      status: BloodResultStatusX.fromId(json['status']?.toString()),
    );
  }

  static BloodResultStatus inferStatus({
    required String value,
    required String referenceRange,
  }) {
    final numeric = double.tryParse(value.trim());
    if (numeric == null) {
      return BloodResultStatus.unknown;
    }

    final range = referenceRange
        .trim()
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll(',', '');
    if (range.isEmpty) {
      return BloodResultStatus.unknown;
    }

    final betweenMatch =
        RegExp(r'^(-?\d+(?:\.\d+)?)\s*-\s*(-?\d+(?:\.\d+)?)$').firstMatch(range);
    if (betweenMatch != null) {
      final minVal = double.tryParse(betweenMatch.group(1)!);
      final maxVal = double.tryParse(betweenMatch.group(2)!);
      if (minVal != null && maxVal != null && minVal <= maxVal) {
        if (numeric < minVal) return BloodResultStatus.low;
        if (numeric > maxVal) return BloodResultStatus.high;
        return BloodResultStatus.normal;
      }
    }

    final lessMatch = RegExp(r'^<\s*=?\s*(-?\d+(?:\.\d+)?)$').firstMatch(range);
    if (lessMatch != null) {
      final upper = double.tryParse(lessMatch.group(1)!);
      if (upper != null) {
        return numeric <= upper
            ? BloodResultStatus.normal
            : BloodResultStatus.high;
      }
    }

    final greaterMatch =
        RegExp(r'^>\s*=?\s*(-?\d+(?:\.\d+)?)$').firstMatch(range);
    if (greaterMatch != null) {
      final lower = double.tryParse(greaterMatch.group(1)!);
      if (lower != null) {
        return numeric >= lower
            ? BloodResultStatus.normal
            : BloodResultStatus.low;
      }
    }

    return BloodResultStatus.unknown;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BloodTestResult &&
        other.name == name &&
        other.value == value &&
        other.unit == unit &&
        other.referenceRange == referenceRange &&
        other.status == status;
  }

  @override
  int get hashCode => Object.hash(name, value, unit, referenceRange, status);
}

class BloodTestPanelPreset {
  const BloodTestPanelPreset({
    required this.id,
    required this.label,
    required this.markers,
  });

  final String id;
  final String label;
  final List<BloodTestResult> markers;

  static const List<BloodTestPanelPreset> presets = <BloodTestPanelPreset>[
    BloodTestPanelPreset(
      id: 'cbc',
      label: 'CBC',
      markers: <BloodTestResult>[
        BloodTestResult(
          name: 'Hemoglobin',
          value: '',
          unit: 'g/dL',
          referenceRange: '12.0–17.0',
        ),
        BloodTestResult(
          name: 'WBC Count',
          value: '',
          unit: '10³/µL',
          referenceRange: '4.0–11.0',
        ),
        BloodTestResult(
          name: 'RBC Count',
          value: '',
          unit: '10⁶/µL',
          referenceRange: '4.2–5.9',
        ),
        BloodTestResult(
          name: 'Platelets',
          value: '',
          unit: '10³/µL',
          referenceRange: '150–450',
        ),
      ],
    ),
    BloodTestPanelPreset(
      id: 'lipid',
      label: 'Lipid Profile',
      markers: <BloodTestResult>[
        BloodTestResult(
          name: 'Total Cholesterol',
          value: '',
          unit: 'mg/dL',
          referenceRange: '< 200',
        ),
        BloodTestResult(
          name: 'LDL Cholesterol',
          value: '',
          unit: 'mg/dL',
          referenceRange: '< 100',
        ),
        BloodTestResult(
          name: 'HDL Cholesterol',
          value: '',
          unit: 'mg/dL',
          referenceRange: '> 40',
        ),
        BloodTestResult(
          name: 'Triglycerides',
          value: '',
          unit: 'mg/dL',
          referenceRange: '< 150',
        ),
      ],
    ),
    BloodTestPanelPreset(
      id: 'diabetes',
      label: 'Blood Sugar',
      markers: <BloodTestResult>[
        BloodTestResult(
          name: 'Fasting Glucose',
          value: '',
          unit: 'mg/dL',
          referenceRange: '70–99',
        ),
        BloodTestResult(
          name: 'Post-Meal Glucose',
          value: '',
          unit: 'mg/dL',
          referenceRange: '< 140',
        ),
        BloodTestResult(
          name: 'HbA1c',
          value: '',
          unit: '%',
          referenceRange: '< 5.7',
        ),
      ],
    ),
    BloodTestPanelPreset(
      id: 'thyroid',
      label: 'Thyroid',
      markers: <BloodTestResult>[
        BloodTestResult(
          name: 'TSH',
          value: '',
          unit: 'mIU/L',
          referenceRange: '0.4–4.0',
        ),
        BloodTestResult(
          name: 'Free T3',
          value: '',
          unit: 'pg/mL',
          referenceRange: '2.3–4.2',
        ),
        BloodTestResult(
          name: 'Free T4',
          value: '',
          unit: 'ng/dL',
          referenceRange: '0.8–1.8',
        ),
      ],
    ),
    BloodTestPanelPreset(
      id: 'vitamins',
      label: 'Vitamins',
      markers: <BloodTestResult>[
        BloodTestResult(
          name: 'Vitamin D (25-OH)',
          value: '',
          unit: 'ng/mL',
          referenceRange: '30–100',
        ),
        BloodTestResult(
          name: 'Vitamin B12',
          value: '',
          unit: 'pg/mL',
          referenceRange: '200–900',
        ),
        BloodTestResult(
          name: 'Ferritin',
          value: '',
          unit: 'ng/mL',
          referenceRange: '30–300',
        ),
      ],
    ),
  ];
}
