/// Request-Model für Passwort-Setup
/// 
/// Wird verwendet um nach der Verifizierung ein neues Passwort zu setzen
class SetPasswordRequest {
  final String userId;
  final String newPassword;
  final String confirmPassword;

  SetPasswordRequest({
    required this.userId,
    required this.newPassword,
    required this.confirmPassword,
  });

  /// Validiert die Request-Daten
  bool isValid() {
    return userId.trim().isNotEmpty &&
           newPassword.trim().isNotEmpty &&
           confirmPassword.trim().isNotEmpty &&
           newPassword == confirmPassword &&
           _isPasswordStrong(newPassword);
  }

  /// Gibt Validierungsfehler zurück
  List<String> getValidationErrors() {
    final errors = <String>[];
    
    if (userId.trim().isEmpty) {
      errors.add('Benutzer-ID ist erforderlich');
    }
    if (newPassword.trim().isEmpty) {
      errors.add('Neues Passwort ist erforderlich');
    }
    if (confirmPassword.trim().isEmpty) {
      errors.add('Passwort-Bestätigung ist erforderlich');
    }
    if (newPassword.isNotEmpty && confirmPassword.isNotEmpty && newPassword != confirmPassword) {
      errors.add('Passwörter stimmen nicht überein');
    }
    if (newPassword.isNotEmpty && !_isPasswordStrong(newPassword)) {
      errors.add('Passwort muss mindestens 8 Zeichen lang sein und Groß-/Kleinbuchstaben, Zahlen und Sonderzeichen enthalten');
    }
    
    return errors;
  }

  /// Prüft ob das Passwort den Sicherheitsanforderungen entspricht
  bool _isPasswordStrong(String password) {
    if (password.length < 8) return false;
    
    final hasUppercase = password.contains(RegExp(r'[A-Z]'));
    final hasLowercase = password.contains(RegExp(r'[a-z]'));
    final hasDigits = password.contains(RegExp(r'[0-9]'));
    final hasSpecialCharacters = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    
    return hasUppercase && hasLowercase && hasDigits && hasSpecialCharacters;
  }

  /// Erstellt SetPasswordRequest aus JSON
  factory SetPasswordRequest.fromJson(Map<String, dynamic> json) {
    return SetPasswordRequest(
      userId: json['userId'] as String? ?? '',
      newPassword: json['newPassword'] as String? ?? '',
      confirmPassword: json['confirmPassword'] as String? ?? '',
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'userId': userId.trim(),
      'newPassword': newPassword.trim(),
      'confirmPassword': confirmPassword.trim(),
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  SetPasswordRequest copyWith({
    String? userId,
    String? newPassword,
    String? confirmPassword,
  }) {
    return SetPasswordRequest(
      userId: userId ?? this.userId,
      newPassword: newPassword ?? this.newPassword,
      confirmPassword: confirmPassword ?? this.confirmPassword,
    );
  }

  @override
  String toString() {
    return 'SetPasswordRequest(userId: $userId, newPassword: [HIDDEN], confirmPassword: [HIDDEN])';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SetPasswordRequest &&
        other.userId == userId &&
        other.newPassword == newPassword &&
        other.confirmPassword == confirmPassword;
  }

  @override
  int get hashCode {
    return Object.hash(userId, newPassword, confirmPassword);
  }
}