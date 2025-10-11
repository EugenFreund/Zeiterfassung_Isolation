/// Request-Model für das Passwort-Setup
/// 
/// Wird an das Backend gesendet um ein neues Passwort zu setzen
class PasswordSetupRequest {
  final String mitarbeiterId;
  final String newPassword;

  PasswordSetupRequest({
    required this.mitarbeiterId,
    required this.newPassword,
  });

  /// Konvertiert den Request zu JSON für die Backend-Kommunikation
  Map<String, dynamic> toJson() {
    return {
      'mitarbeiterId': mitarbeiterId,
      'newPassword': newPassword,
    };
  }

  /// Validiert die Eingaben
  bool isValid() {
    return mitarbeiterId.isNotEmpty && newPassword.isNotEmpty;
  }

  @override
  String toString() {
    return 'PasswordSetupRequest(mitarbeiterId: $mitarbeiterId)';
  }
}
