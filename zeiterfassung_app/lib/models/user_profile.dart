/// Model für das User-Profil
/// 
/// Speichert die Benutzerdaten lokal verschlüsselt
class UserProfile {
  final String userId;
  final String firstName;
  final String lastName;
  final String? email;
  final String rolle; // Benutzerrolle: 'admin' oder 'user'
  final DateTime createdAt;

  UserProfile({
    required this.userId,
    required this.firstName,
    required this.lastName,
    this.email,
    this.rolle = 'user', // Standardrolle ist 'user'
    required this.createdAt,
  });

  /// Validiert die Pflichtfelder
  bool isValid() {
    return userId.isNotEmpty && 
           firstName.isNotEmpty && 
           lastName.isNotEmpty;
  }

  /// Konvertiert das Profil zu JSON für die Speicherung
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'rolle': rolle,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Erstellt ein UserProfile aus JSON
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    // Validierung der Pflichtfelder
    final userIdValue = json['userId'];
    if (userIdValue == null || userIdValue.toString().isEmpty) {
      throw ArgumentError('userId ist erforderlich');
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
      userId: userIdValue as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      email: json['email'] as String?,
      rolle: json['rolle'] as String? ?? 'user', // Standardrolle wenn nicht vorhanden
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  /// Erstellt eine Kopie mit geänderten Werten
  UserProfile copyWith({
    String? userId,
    String? firstName,
    String? lastName,
    String? email,
    String? rolle,
    DateTime? createdAt,
  }) {
    return UserProfile(
      userId: userId ?? this.userId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      rolle: rolle ?? this.rolle,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'UserProfile(userId: $userId, firstName: $firstName, lastName: $lastName, email: $email, rolle: $rolle)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfile &&
        other.userId == userId &&
        other.firstName == firstName &&
        other.lastName == lastName &&
        other.email == email &&
        other.rolle == rolle &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(userId, firstName, lastName, email, rolle, createdAt);
  }
}
