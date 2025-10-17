/// Response-Model für die Backend-Verifizierung
/// 
/// Enthält das Ergebnis der User-Verifizierung
class AuthResponse {
  final bool success;
  final String? userId;
  final String? firstName;
  final String? lastName;
  final String? email;
  final String? rolle; // Benutzerrolle aus Backend-Response
  final String? errorMessage;

  AuthResponse({
    required this.success,
    this.userId,
    this.firstName,
    this.lastName,
    this.email,
    this.rolle,
    this.errorMessage,
  });

  /// Erstellt eine AuthResponse aus JSON
  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      success: json['success'] as bool? ?? false,
      userId: json['userId'] as String?,
      firstName: json['firstName'] as String? ?? json['vorname'] as String?,
      lastName: json['lastName'] as String? ?? json['nachname'] as String?,
      email: json['email'] as String?,
      rolle: json['rolle'] as String? ?? 'user', // Standardrolle wenn nicht vorhanden
      errorMessage: json['errorMessage'] as String? ?? json['message'] as String?,
    );
  }

  /// Konvertiert die Response zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'rolle': rolle,
      'errorMessage': errorMessage,
    };
  }

  /// Prüft ob die Verifizierung erfolgreich war und alle nötigen Daten vorhanden sind
  bool isValidSuccess() {
    return success && userId != null && userId!.isNotEmpty;
  }

  @override
  String toString() {
    return 'AuthResponse(success: $success, userId: $userId, firstName: $firstName, lastName: $lastName, email: $email, rolle: $rolle, errorMessage: $errorMessage)';
  }
}
