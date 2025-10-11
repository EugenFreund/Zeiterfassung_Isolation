/// Model für das User-Profil
/// 
/// Speichert die Benutzerdaten lokal verschlüsselt
class UserProfile {
  final String mitarbeiterId;
  final String firstName;
  final String lastName;
  final String? email;
  final DateTime createdAt;

  UserProfile({
    required this.mitarbeiterId,
    required this.firstName,
    required this.lastName,
    this.email,
    required this.createdAt,
  });

  /// Validiert die Pflichtfelder
  bool isValid() {
    return mitarbeiterId.isNotEmpty && 
           firstName.isNotEmpty && 
           lastName.isNotEmpty;
  }

  /// Konvertiert das Profil zu JSON für die Speicherung
  Map<String, dynamic> toJson() {
    return {
      'mitarbeiterId': mitarbeiterId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Erstellt ein UserProfile aus JSON
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    // Validierung der Pflichtfelder
    final mitarbeiterIdValue = json['mitarbeiterId'] ?? json['userId']; // Backward compatibility
    if (mitarbeiterIdValue == null || mitarbeiterIdValue.toString().isEmpty) {
      throw ArgumentError('mitarbeiterId ist erforderlich');
    }
    if (json['firstName'] == null || json['firstName'].toString().isEmpty) {
      throw ArgumentError('firstName ist erforderlich');
    }
    if (json['lastName'] == null || json['lastName'].toString().isEmpty) {
      throw ArgumentError('lastName ist erforderlich');
    }
    if (json['createdAt'] == null) {
      throw ArgumentError('createdAt ist erforderlich');
    }

    return UserProfile(
      mitarbeiterId: mitarbeiterIdValue as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      email: json['email'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  /// Erstellt eine Kopie mit geänderten Werten
  UserProfile copyWith({
    String? mitarbeiterId,
    String? firstName,
    String? lastName,
    String? email,
    DateTime? createdAt,
  }) {
    return UserProfile(
      mitarbeiterId: mitarbeiterId ?? this.mitarbeiterId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'UserProfile(mitarbeiterId: $mitarbeiterId, firstName: $firstName, lastName: $lastName, email: $email)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfile &&
        other.mitarbeiterId == mitarbeiterId &&
        other.firstName == firstName &&
        other.lastName == lastName &&
        other.email == email &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(mitarbeiterId, firstName, lastName, email, createdAt);
  }
}
