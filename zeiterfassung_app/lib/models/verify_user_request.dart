/// Request-Model für Benutzer-Verifizierung
/// 
/// Wird für die initiale Benutzer-Verifizierung mit temporärem Passwort verwendet
class VerifyUserRequest {
  final String firstName;
  final String lastName;
  final String initialPassword;

  VerifyUserRequest({
    required this.firstName,
    required this.lastName,
    required this.initialPassword,
  });

  /// Validiert die Request-Daten
  bool isValid() {
    return firstName.trim().isNotEmpty &&
           lastName.trim().isNotEmpty &&
           initialPassword.trim().isNotEmpty;
  }

  /// Gibt Validierungsfehler zurück
  List<String> getValidationErrors() {
    final errors = <String>[];
    
    if (firstName.trim().isEmpty) {
      errors.add('Vorname ist erforderlich');
    }
    if (lastName.trim().isEmpty) {
      errors.add('Nachname ist erforderlich');
    }
    if (initialPassword.trim().isEmpty) {
      errors.add('Temporäres Passwort ist erforderlich');
    }
    
    return errors;
  }

  /// Erstellt VerifyUserRequest aus JSON
  factory VerifyUserRequest.fromJson(Map<String, dynamic> json) {
    return VerifyUserRequest(
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      initialPassword: json['initialPassword'] as String? ?? '',
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'initialPassword': initialPassword.trim(),
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  VerifyUserRequest copyWith({
    String? firstName,
    String? lastName,
    String? initialPassword,
  }) {
    return VerifyUserRequest(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      initialPassword: initialPassword ?? this.initialPassword,
    );
  }

  @override
  String toString() {
    return 'VerifyUserRequest(firstName: $firstName, lastName: $lastName, initialPassword: [HIDDEN])';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VerifyUserRequest &&
        other.firstName == firstName &&
        other.lastName == lastName &&
        other.initialPassword == initialPassword;
  }

  @override
  int get hashCode {
    return Object.hash(firstName, lastName, initialPassword);
  }
}