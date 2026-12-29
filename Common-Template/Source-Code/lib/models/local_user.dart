class LocalUser {
  const LocalUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.passwordSalt,
    required this.passwordHash,
    required this.createdAt,
    this.updatedAt,
    this.phone = '',
    this.dateOfBirth,
    this.bloodGroup = '',
    this.allergies = '',
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
  });

  static const List<String> bloodGroups = <String>[
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  final String id;
  final String fullName;
  final String email;
  final String passwordSalt;
  final String passwordHash;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String phone;
  final DateTime? dateOfBirth;
  final String bloodGroup;
  final String allergies;
  final String emergencyContactName;
  final String emergencyContactPhone;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return email.isNotEmpty ? email[0].toUpperCase() : '?';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  int? get age {
    final dob = dateOfBirth;
    if (dob == null) return null;
    final now = DateTime.now();
    var years = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      years--;
    }
    return years >= 0 ? years : null;
  }

  bool get hasEmergencyInfo =>
      bloodGroup.isNotEmpty ||
      allergies.isNotEmpty ||
      emergencyContactName.isNotEmpty ||
      emergencyContactPhone.isNotEmpty;

  LocalUser copyWith({
    String? id,
    String? fullName,
    String? email,
    String? passwordSalt,
    String? passwordHash,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? phone,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? bloodGroup,
    String? allergies,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) {
    return LocalUser(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      passwordHash: passwordHash ?? this.passwordHash,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      phone: phone ?? this.phone,
      dateOfBirth:
          clearDateOfBirth ? null : (dateOfBirth ?? this.dateOfBirth),
      bloodGroup: bloodGroup ?? this.bloodGroup,
      allergies: allergies ?? this.allergies,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'fullName': fullName,
      'email': email,
      'passwordSalt': passwordSalt,
      'passwordHash': passwordHash,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'phone': phone,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'bloodGroup': bloodGroup,
      'allergies': allergies,
      'emergencyContactName': emergencyContactName,
      'emergencyContactPhone': emergencyContactPhone,
    };
  }

  factory LocalUser.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return LocalUser(
      id: (json['id']?.toString().trim().isNotEmpty ?? false)
          ? json['id'].toString().trim()
          : 'user-${now.microsecondsSinceEpoch}',
      fullName: json['fullName']?.toString().trim() ?? 'User',
      email: json['email']?.toString().trim().toLowerCase() ?? '',
      passwordSalt: json['passwordSalt']?.toString() ?? '',
      passwordHash: json['passwordHash']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      phone: json['phone']?.toString().trim() ?? '',
      dateOfBirth: DateTime.tryParse(json['dateOfBirth']?.toString() ?? ''),
      bloodGroup: json['bloodGroup']?.toString().trim() ?? '',
      allergies: json['allergies']?.toString().trim() ?? '',
      emergencyContactName:
          json['emergencyContactName']?.toString().trim() ?? '',
      emergencyContactPhone:
          json['emergencyContactPhone']?.toString().trim() ?? '',
    );
  }
}
