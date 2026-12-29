class PrescriptionMedication {
  const PrescriptionMedication({
    required this.name,
    this.dosage = '',
    this.frequency = '',
    this.duration = '',
    this.instructions = '',
    this.isActive = true,
  });

  static const List<String> frequencyPresets = <String>[
    'Once daily',
    'Twice daily',
    '3x daily',
    'At bedtime',
    'As needed',
    'Weekly',
  ];

  final String name;
  final String dosage;
  final String frequency;
  final String duration;
  final String instructions;
  final bool isActive;

  String get displayTitle =>
      dosage.trim().isEmpty ? name.trim() : '${name.trim()} ${dosage.trim()}';

  String get scheduleSummary {
    final parts = <String>[];
    if (frequency.trim().isNotEmpty) parts.add(frequency.trim());
    if (duration.trim().isNotEmpty) parts.add(duration.trim());
    return parts.join(' • ');
  }

  PrescriptionMedication copyWith({
    String? name,
    String? dosage,
    String? frequency,
    String? duration,
    String? instructions,
    bool? isActive,
  }) {
    return PrescriptionMedication(
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      duration: duration ?? this.duration,
      instructions: instructions ?? this.instructions,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'duration': duration,
      'instructions': instructions,
      'isActive': isActive,
    };
  }

  factory PrescriptionMedication.fromJson(Map<String, dynamic> json) {
    return PrescriptionMedication(
      name: json['name']?.toString().trim() ?? '',
      dosage: json['dosage']?.toString().trim() ?? '',
      frequency: json['frequency']?.toString().trim() ?? '',
      duration: json['duration']?.toString().trim() ?? '',
      instructions: json['instructions']?.toString().trim() ?? '',
      isActive: json['isActive'] != false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PrescriptionMedication &&
        other.name == name &&
        other.dosage == dosage &&
        other.frequency == frequency &&
        other.duration == duration &&
        other.instructions == instructions &&
        other.isActive == isActive;
  }

  @override
  int get hashCode =>
      Object.hash(name, dosage, frequency, duration, instructions, isActive);
}
