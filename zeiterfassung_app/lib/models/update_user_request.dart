/// Request-Model für die Aktualisierung von Benutzerdaten durch Admins
/// 
/// Wird für PUT /api/v1/admin/users/{id} verwendet
class UpdateUserRequest {
  final String? firstName;
  final String? lastName;
  final String? email;
  final String? role;
  final bool? isActivated;

  UpdateUserRequest({
    this.firstName,
    this.lastName,
    this.email,
    this.role,
    this.isActivated,
  });

  /// Prüft ob mindestens ein Feld zum Update vorhanden ist
  bool hasUpdates() {
    return firstName != null ||
        lastName != null ||
        email != null ||
        role != null ||
        isActivated != null;
  }

  /// Validiert die Request-Daten
  bool isValid() {
    return getValidationErrors().isEmpty;
  }

  /// Gibt eine Liste der Validierungsfehler zurück
  List<String> getValidationErrors() {
    final errors = <String>[];

    if (firstName != null && firstName!.trim().isEmpty) {
      errors.add('Vorname darf nicht leer sein');
    }

    if (lastName != null && lastName!.trim().isEmpty) {
      errors.add('Nachname darf nicht leer sein');
    }

    if (email != null) {
      if (email!.trim().isEmpty) {
        errors.add('E-Mail darf nicht leer sein');
      } else if (!_isValidEmail(email!)) {
        errors.add('Ungültige E-Mail-Adresse');
      }
    }

    if (role != null) {
      if (role!.trim().isEmpty) {
        errors.add('Rolle darf nicht leer sein');
      } else if (!['admin', 'user'].contains(role)) {
        errors.add('Ungültige Rolle: $role');
      }
    }

    return errors;
  }

  /// Prüft ob die E-Mail-Adresse gültig ist
  bool _isValidEmail(String email) {
    return RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email);
  }

  /// Konvertiert zu JSON für API-Requests (nur gesetzte Felder)
  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};

    if (firstName != null) json['firstName'] = firstName;
    if (lastName != null) json['lastName'] = lastName;
    if (email != null) json['email'] = email;
    if (role != null) json['role'] = role;
    if (isActivated != null) json['isActivated'] = isActivated;

    return json;
  }

  /// Erstellt UpdateUserRequest aus JSON
  factory UpdateUserRequest.fromJson(Map<String, dynamic> json) {
    return UpdateUserRequest(
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      email: json['email'] as String?,
      role: json['role'] as String?,
      isActivated: json['isActivated'] as bool?,
    );
  }

  /// Erstellt eine Kopie mit geänderten Werten
  UpdateUserRequest copyWith({
    String? firstName,
    String? lastName,
    String? email,
    String? role,
    bool? isActivated,
  }) {
    return UpdateUserRequest(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      role: role ?? this.role,
      isActivated: isActivated ?? this.isActivated,
    );
  }

  @override
  String toString() {
    return 'UpdateUserRequest(firstName: $firstName, lastName: $lastName, email: $email, role: $role, isActivated: $isActivated)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UpdateUserRequest &&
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