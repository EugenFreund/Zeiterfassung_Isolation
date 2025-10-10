/// Response-Model für die Backend-Verifizierung
/// 
/// Enthält das Ergebnis der User-Verifizierung
class AuthResponse {
  final bool success;
  final String? userId;
  final String? email;
  final String? errorMessage;

  AuthResponse({
    required this.success,
    this.userId,
    this.email,
    this.errorMessage,
  });

  /// Erstellt eine AuthResponse aus JSON
  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      success: json['success'] as bool? ?? false,
      userId: json['userId'] as String?,
      email: json['email'] as String?,
      errorMessage: json['errorMessage'] as String?,
    );
  }

  /// Konvertiert die Response zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'userId': userId,
      'email': email,
      'errorMessage': errorMessage,
    };
  }

  /// Prüft ob die Verifizierung erfolgreich war und alle nötigen Daten vorhanden sind
  bool isValidSuccess() {
    return success && userId != null && userId!.isNotEmpty;
  }

  @override
  String toString() {
    return 'AuthResponse(success: $success, userId: $userId, email: $email, errorMessage: $errorMessage)';
  }
}
