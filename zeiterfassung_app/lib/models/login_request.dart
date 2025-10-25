/// Request-Model für Benutzer-Anmeldung
/// 
/// Wird für die JWT-basierte Anmeldung verwendet
class LoginRequest {
  final String firstName;
  final String lastName;
  final String password;

  LoginRequest({
    required this.firstName,
    required this.lastName,
    required this.password,
  });

  /// Validiert die Request-Daten
  bool isValid() {
    return firstName.trim().isNotEmpty &&
           lastName.trim().isNotEmpty &&
           password.trim().isNotEmpty;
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
    if (password.trim().isEmpty) {
      errors.add('Passwort ist erforderlich');
    }
    
    return errors;
  }

  /// Erstellt LoginRequest aus JSON
  factory LoginRequest.fromJson(Map<String, dynamic> json) {
    return LoginRequest(
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      password: json['password'] as String? ?? '',
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'password': password.trim(),
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  LoginRequest copyWith({
    String? firstName,
    String? lastName,
    String? password,
  }) {
    return LoginRequest(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      password: password ?? this.password,
    );
  }

  @override
  String toString() {
    return 'LoginRequest(firstName: $firstName, lastName: $lastName, password: [HIDDEN])';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LoginRequest &&
        other.firstName == firstName &&
        other.lastName == lastName &&
        other.password == password;
  }

  @override
  int get hashCode {
    return Object.hash(firstName, lastName, password);
  }
}