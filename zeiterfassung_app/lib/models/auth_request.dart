/// Request-Model für die User-Verifizierung
/// 
/// Wird an das Backend gesendet um den Benutzer zu verifizieren
class AuthRequest {
  final String firstName;
  final String lastName;
  final String initialPassword;

  AuthRequest({
    required this.firstName,
    required this.lastName,
    required this.initialPassword,
  });

  /// Konvertiert den Request zu JSON für die Backend-Kommunikation
  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'initialPassword': initialPassword,
    };
  }

  /// Validiert die Eingaben
  bool isValid() {
    return firstName.trim().isNotEmpty &&
           lastName.trim().isNotEmpty &&
           initialPassword.isNotEmpty;
  }

  @override
  String toString() {
    return 'AuthRequest(firstName: $firstName, lastName: $lastName)';
  }
}
