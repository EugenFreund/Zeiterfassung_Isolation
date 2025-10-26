/// Request-Model für die Erstellung neuer Benutzer
/// 
/// Wird für POST /api/v1/admin/users verwendet
class CreateUserRequestNew {
  final String firstName;
  final String lastName;
  final String email;
  final String role;
  final bool isActivated;

  CreateUserRequestNew({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
    this.isActivated = true,
  });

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

    if (email.trim().isEmpty) {
      errors.add('E-Mail ist erforderlich');
    } else if (!_isValidEmail(email)) {
      errors.add('Ungültige E-Mail-Adresse');
    }

    if (role.trim().isEmpty) {
      errors.add('Rolle ist erforderlich');
    } else if (!['admin', 'user'].contains(role)) {
      errors.add('Ungültige Rolle: $role');
    }

    return errors;
  }

  /// Prüft ob die E-Mail-Adresse gültig ist
  bool _isValidEmail(String email) {
    return RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email);
  }

  /// Konvertiert zu JSON für API-Requests
  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'role': role,
      'isActivated': isActivated,
    };
  }

  /// Erstellt CreateUserRequestNew aus JSON
  factory CreateUserRequestNew.fromJson(Map<String, dynamic> json) {
    return CreateUserRequestNew(
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
      isActivated: json['isActivated'] as bool? ?? true,
    );
  }

  /// Erstellt eine Kopie mit geänderten Werten
  CreateUserRequestNew copyWith({
    String? firstName,
    String? lastName,
    String? email,
    String? role,
    bool? isActivated,
  }) {
    return CreateUserRequestNew(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      role: role ?? this.role,
      isActivated: isActivated ?? this.isActivated,
    );
  }

  @override
  String toString() {
    return 'CreateUserRequestNew(firstName: $firstName, lastName: $lastName, email: $email, role: $role, isActivated: $isActivated)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CreateUserRequestNew &&
        other.firstName == firstName &&
        other.lastName == lastName &&
        other.email == email &&
        other.role == role &&
        other.isActivated == isActivated;
  }

  @override
  int get hashCode {
    return Object.hash(firstName, lastName, email, role, isActivated);
  }
}