/// Model für Admin-Benutzerverwaltung
/// 
/// Repräsentiert einen Benutzer in der Admin-Übersicht mit allen
/// relevanten Informationen für die Verwaltung
class AdminUser {
  final String id;
  final String vorname;
  final String nachname;
  final String rolle;
  final bool isActivated;
  final DateTime? lastLogin;

  AdminUser({
    required this.id,
    required this.vorname,
    required this.nachname,
    required this.rolle,
    required this.isActivated,
    this.lastLogin,
  });

  /// Vollständiger Name des Benutzers
  String get fullName => '$vorname $nachname';

  /// Prüft ob der Benutzer ein Administrator ist
  bool get isAdmin => rolle.toLowerCase() == 'admin';

  /// Prüft ob der Benutzer ein normaler Benutzer ist
  bool get isUser => rolle.toLowerCase() == 'user';

  /// Gibt eine benutzerfreundliche Darstellung der Rolle zurück
  String get roleDisplayName {
    switch (rolle.toLowerCase()) {
      case 'admin':
        return 'Administrator';
      case 'user':
        return 'Benutzer';
      default:
        return rolle;
    }
  }

  /// Gibt den Status als benutzerfreundlichen Text zurück
  String get statusDisplayName {
    return isActivated ? 'Aktiviert' : 'Deaktiviert';
  }

  /// Prüft ob der Benutzer kürzlich aktiv war (innerhalb der letzten 30 Tage)
  bool get isRecentlyActive {
    if (lastLogin == null) return false;
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    return lastLogin!.isAfter(thirtyDaysAgo);
  }

  /// Erstellt ein AdminUser aus JSON (API Response)
  factory AdminUser.fromJson(Map<String, dynamic> json) {
    // Validierung der Pflichtfelder
    if (json['id'] == null || json['id'].toString().isEmpty) {
      throw ArgumentError('id ist erforderlich');
    }
    if (json['vorname'] == null || json['vorname'].toString().isEmpty) {
      throw ArgumentError('vorname ist erforderlich');
    }
    if (json['nachname'] == null || json['nachname'].toString().isEmpty) {
      throw ArgumentError('nachname ist erforderlich');
    }

    return AdminUser(
      id: json['id'] as String,
      vorname: json['vorname'] as String,
      nachname: json['nachname'] as String,
      rolle: json['rolle'] as String? ?? 'user', // Standardrolle wenn nicht vorhanden
      isActivated: json['isActivated'] as bool? ?? true, // Standard aktiviert
      lastLogin: json['lastLogin'] != null 
          ? DateTime.parse(json['lastLogin'] as String)
          : null,
    );
  }

  /// Konvertiert AdminUser zu JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vorname': vorname,
      'nachname': nachname,
      'rolle': rolle,
      'isActivated': isActivated,
      'lastLogin': lastLogin?.toIso8601String(),
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  AdminUser copyWith({
    String? id,
    String? vorname,
    String? nachname,
    String? rolle,
    bool? isActivated,
    DateTime? lastLogin,
  }) {
    return AdminUser(
      id: id ?? this.id,
      vorname: vorname ?? this.vorname,
      nachname: nachname ?? this.nachname,
      rolle: rolle ?? this.rolle,
      isActivated: isActivated ?? this.isActivated,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }

  @override
  String toString() {
    return 'AdminUser(id: $id, fullName: $fullName, rolle: $rolle, isActivated: $isActivated)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdminUser &&
        other.id == id &&
        other.vorname == vorname &&
        other.nachname == nachname &&
        other.rolle == rolle &&
        other.isActivated == isActivated &&
        other.lastLogin == lastLogin;
  }

  @override
  int get hashCode {
    return Object.hash(id, vorname, nachname, rolle, isActivated, lastLogin);
  }
}