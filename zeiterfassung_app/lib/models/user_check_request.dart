/// Request-Model für die User-Überprüfung
/// 
/// Wird an das Backend gesendet um zu prüfen ob der Benutzer existiert
/// und ob er bereits aktiviert ist
class UserCheckRequest {
  final String firstName;
  final String lastName;

  UserCheckRequest({
    required this.firstName,
    required this.lastName,
  });

  /// Konvertiert den Request zu JSON für die Backend-Kommunikation
  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
    };
  }

  /// Validiert die Eingaben
  bool isValid() {
    return firstName.trim().isNotEmpty && lastName.trim().isNotEmpty;
  }

  @override
  String toString() {
    return 'UserCheckRequest(firstName: $firstName, lastName: $lastName)';
  }
}