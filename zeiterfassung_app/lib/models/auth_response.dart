/// Response-Model für die Backend-Verifizierung
/// 
/// Enthält das Ergebnis der User-Verifizierung
class AuthResponse {
  final bool success;
  final String? mitarbeiterId;
  final String? firstName;
  final String? lastName;
  final String? email;
  final String? errorMessage;

  AuthResponse({
    required this.success,
    this.mitarbeiterId,
    this.firstName,
    this.lastName,
    this.email,
    this.errorMessage,
  });

  /// Erstellt eine AuthResponse aus JSON
  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      success: json['success'] as bool? ?? false,
      mitarbeiterId: json['mitarbeiterId'] as String?,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      email: json['email'] as String?,
      errorMessage: json['errorMessage'] as String?,
    );
  }

  /// Konvertiert die Response zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'mitarbeiterId': mitarbeiterId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'errorMessage': errorMessage,
    };
  }

  /// Prüft ob die Verifizierung erfolgreich war und alle nötigen Daten vorhanden sind
  bool isValidSuccess() {
    return success && mitarbeiterId != null && mitarbeiterId!.isNotEmpty;
  }

  @override
  String toString() {
    return 'AuthResponse(success: $success, mitarbeiterId: $mitarbeiterId, firstName: $firstName, lastName: $lastName, email: $email, errorMessage: $errorMessage)';
  }
}
