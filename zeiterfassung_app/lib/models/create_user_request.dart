/// Request-Model für die Erstellung neuer Benutzer
/// 
/// Enthält alle notwendigen Daten für die Benutzer-Erstellung
/// über die Admin-API
class CreateUserRequest {
  final String firstName;
  final String lastName;
  final String role;
  final String adminId;
  final bool isActivated;

  const CreateUserRequest({
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.adminId,
    this.isActivated = false,
  });

  /// Erstellt CreateUserRequest aus JSON-Daten
  factory CreateUserRequest.fromJson(Map<String, dynamic> json) {
    return CreateUserRequest(
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
      adminId: json['adminId'] as String? ?? '',
      isActivated: json['isActivated'] as bool? ?? false,
    );
  }

  /// Konvertiert CreateUserRequest zu JSON
  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'role': role,
      'adminId': adminId,
      'isActivated': isActivated,
    };
  }

  /// Validiert die Request-Daten
  bool isValid() {
    return getValidationErrors().isEmpty;
  }

  /// Gibt eine Liste der Validierungsfehler zurück
  List<String> getValidationErrors() {
    final errors = <String>[];

    if (firstName.trim().isEmpty) {
      errors.add('Vorname ist erforderlich');
    }

    if (lastName.trim().isEmpty) {
      errors.add('Nachname ist erforderlich');
    }

    if (adminId.trim().isEmpty) {
      errors.add('Admin-ID ist erforderlich');
    }

    if (role.trim().isEmpty) {
      errors.add('Rolle ist erforderlich');
    } else if (!['admin', 'user'].contains(role)) {
      errors.add('Ungültige Rolle: $role');
    }

    return errors;
  }

  /// Erstellt eine Kopie mit geänderten Werten
  CreateUserRequest copyWith({
    String? firstName,
    String? lastName,
    String? role,
    String? adminId,
    bool? isActivated,
  }) {
    return CreateUserRequest(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role ?? this.role,
      adminId: adminId ?? this.adminId,
      isActivated: isActivated ?? this.isActivated,
    );
  }

  @override
  String toString() {
    return 'CreateUserRequest(firstName: $firstName, lastName: $lastName, role: $role, adminId: $adminId, isActivated: $isActivated)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CreateUserRequest &&
        other.firstName == firstName &&
        other.lastName == lastName &&
        other.role == role &&
        other.adminId == adminId &&
        other.isActivated == isActivated;
  }

  @override
  int get hashCode {
    return Object.hash(firstName, lastName, role, adminId, isActivated);
  }
}