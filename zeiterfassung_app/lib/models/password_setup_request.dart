/// Request-Model für das Passwort-Setup
/// 
/// Wird an das Backend gesendet um ein neues Passwort zu setzen
class PasswordSetupRequest {
  final String userId;
  final String newPassword;

  PasswordSetupRequest({
    required this.userId,
    required this.newPassword,
  });

  /// Konvertiert den Request zu JSON für die Backend-Kommunikation
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'newPassword': newPassword,
    };
  }

  /// Validiert die Eingaben
  bool isValid() {
    return userId.isNotEmpty && newPassword.isNotEmpty;
  }

  @override
  String toString() {
    return 'PasswordSetupRequest(userId: $userId)';
  }
}
