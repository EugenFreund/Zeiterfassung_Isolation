/// Request-Model für den regulären Login
/// 
/// Wird an das Backend gesendet für bereits aktivierte Benutzer
class LoginRequest {
  final String firstName;
  final String lastName;
  final String password;

  LoginRequest({
    required this.firstName,
    required this.lastName,
    required this.password,
  });

  /// Konvertiert den Request zu JSON für die Backend-Kommunikation
  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'password': password,
    };
  }

  /// Validiert die Eingaben
  bool isValid() {
    return firstName.trim().isNotEmpty &&
           lastName.trim().isNotEmpty &&
           password.isNotEmpty;
  }

  @override
  String toString() {
    return 'LoginRequest(firstName: $firstName, lastName: $lastName)';
  }
}