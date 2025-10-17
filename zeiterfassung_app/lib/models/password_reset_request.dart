/// Request-Model für Passwort-Reset durch Administratoren
/// 
/// Enthält die notwendigen Informationen für das Zurücksetzen
/// eines Benutzerpassworts durch einen Administrator
class PasswordResetRequest {
  final String userId;
  final String adminId;

  PasswordResetRequest({
    required this.userId,
    required this.adminId,
  });

  /// Konvertiert das Request-Objekt zu JSON für API-Aufrufe
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'adminId': adminId,
    };
  }

  /// Erstellt ein PasswordResetRequest aus JSON
  factory PasswordResetRequest.fromJson(Map<String, dynamic> json) {
    return PasswordResetRequest(
      userId: json['userId'] as String,
      adminId: json['adminId'] as String,
    );
  }

  @override
  String toString() {
    return 'PasswordResetRequest(userId: $userId, adminId: $adminId)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PasswordResetRequest &&
        other.userId == userId &&
        other.adminId == adminId;
  }

  @override
  int get hashCode => Object.hash(userId, adminId);
}