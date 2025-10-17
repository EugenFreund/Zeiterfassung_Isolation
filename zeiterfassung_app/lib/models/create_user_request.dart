/// Request-Model für die Erstellung neuer Benutzer
/// 
/// Enthält alle notwendigen Daten für die Benutzer-Erstellung
/// über die Admin-API
class CreateUserRequest {
  final String vorname;
  final String nachname;
  final String rolle;
  final String adminId;

  const CreateUserRequest({
    required this.vorname,
    required this.nachname,
    required this.rolle,
    required this.adminId,
  });

  /// Erstellt CreateUserRequest aus JSON-Daten
  factory CreateUserRequest.fromJson(Map<String, dynamic> json) {
    return CreateUserRequest(
      vorname: json['vorname'] as String? ?? '',
      nachname: json['nachname'] as String? ?? '',
      rolle: json['rolle'] as String? ?? 'user',
      adminId: json['adminId'] as String? ?? '',
    );
  }

  /// Konvertiert CreateUserRequest zu JSON
  Map<String, dynamic> toJson() {
    return {
      'vorname': vorname,
      'nachname': nachname,
      'rolle': rolle,
      'adminId': adminId,
    };
  }

  /// Validiert die Request-Daten
  bool isValid() {
    return vorname.trim().isNotEmpty &&
           nachname.trim().isNotEmpty &&
           rolle.trim().isNotEmpty &&
           adminId.trim().isNotEmpty &&
           ['admin', 'user'].contains(rolle);
  }

  /// Gibt eine Liste der Validierungsfehler zurück
  List<String> getValidationErrors() {
    final errors = <String>[];

    if (vorname.trim().isEmpty) {
      errors.add('Vorname ist erforderlich');
    }

    if (nachname.trim().isEmpty) {
      errors.add('Nachname ist erforderlich');
    }

    if (rolle.trim().isEmpty) {
      errors.add('Rolle ist erforderlich');
    } else if (!['admin', 'user'].contains(rolle)) {
      errors.add('Ungültige Rolle: $rolle');
    }

    if (adminId.trim().isEmpty) {
      errors.add('Admin-ID ist erforderlich');
    }

    return errors;
  }

  /// Erstellt eine Kopie mit geänderten Werten
  CreateUserRequest copyWith({
    String? vorname,
    String? nachname,
    String? rolle,
    String? adminId,
  }) {
    return CreateUserRequest(
      vorname: vorname ?? this.vorname,
      nachname: nachname ?? this.nachname,
      rolle: rolle ?? this.rolle,
      adminId: adminId ?? this.adminId,
    );
  }

  @override
  String toString() {
    return 'CreateUserRequest(vorname: $vorname, nachname: $nachname, rolle: $rolle, adminId: $adminId)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CreateUserRequest &&
           other.vorname == vorname &&
           other.nachname == nachname &&
           other.rolle == rolle &&
           other.adminId == adminId;
  }

  @override
  int get hashCode {
    return Object.hash(vorname, nachname, rolle, adminId);
  }
}