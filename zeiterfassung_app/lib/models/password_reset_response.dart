/// Response-Model für Passwort-Reset durch Administratoren
/// 
/// Enthält die Antwort des Backends nach einem Passwort-Reset,
/// einschließlich des temporären Passworts bei Erfolg
class PasswordResetResponse {
  final bool success;
  final String? temporaryPassword;
  final String? errorMessage;

  PasswordResetResponse({
    required this.success,
    this.temporaryPassword,
    this.errorMessage,
  });

  /// Erstellt ein PasswordResetResponse aus JSON (API Response)
  factory PasswordResetResponse.fromJson(Map<String, dynamic> json) {
    return PasswordResetResponse(
      success: json['success'] as bool? ?? false,
      temporaryPassword: json['temporaryPassword'] as String?,
      errorMessage: json['errorMessage'] as String?,
    );
  }

  /// Konvertiert das Response-Objekt zu JSON
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'temporaryPassword': temporaryPassword,
      'errorMessage': errorMessage,
    };
  }

  @override
  String toString() {
    return 'PasswordResetResponse(success: $success, temporaryPassword: ${temporaryPassword != null ? '[HIDDEN]' : null}, errorMessage: $errorMessage)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PasswordResetResponse &&
        other.success == success &&
        other.temporaryPassword == temporaryPassword &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(success, temporaryPassword, errorMessage);
}