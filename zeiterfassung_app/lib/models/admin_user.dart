/// Model für Admin-Benutzer
/// 
/// Repräsentiert einen Benutzer in der Admin-Übersicht mit allen
/// relevanten Informationen für die Verwaltung
class AdminUser {
  final String id;
  final String firstName;
  final String lastName;
  final String role;
  final bool isActivated;
  final DateTime? lastLogin;
  final bool isDeleted;
  final DateTime? deletedAt;
  final String? deletedBy;

  AdminUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.isActivated,
    this.lastLogin,
    this.isDeleted = false,
    this.deletedAt,
    this.deletedBy,
  });

  /// Vollständiger Name des Benutzers
  String get fullName => '$firstName $lastName';

  /// Prüft ob der Benutzer ein Administrator ist
  bool get isAdmin => role.toLowerCase() == 'admin';

  /// Prüft ob der Benutzer ein normaler Benutzer ist
  bool get isUser => role.toLowerCase() == 'user';

  /// Gibt eine benutzerfreundliche Darstellung der Rolle zurück
  String get roleDisplayName {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'Administrator';
      case 'user':
        return 'Benutzer';
      default:
        return role;
    }
  }

  /// Gibt den Status als benutzerfreundlichen Text zurück
  String get statusDisplayName {
    if (isDeleted) return 'Gelöscht';
    return isActivated ? 'Aktiv' : 'Deaktiviert';
  }

  /// Status-Icon für die Anzeige
  String get statusIcon {
    if (isDeleted) return '⛔';
    return isActivated ? '🟢' : '🔴';
  }

  /// Prüft ob der Benutzer kürzlich aktiv war (innerhalb der letzten 30 Tage)
  bool get isRecentlyActive {
    if (lastLogin == null) return false;
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    return lastLogin!.isAfter(thirtyDaysAgo);
  }

  /// Formatiertes letztes Login-Datum
  String get formattedLastLogin {
    if (lastLogin == null) return 'Nie';
    return '${lastLogin!.day.toString().padLeft(2, '0')}.${lastLogin!.month.toString().padLeft(2, '0')}.${lastLogin!.year} ${lastLogin!.hour.toString().padLeft(2, '0')}:${lastLogin!.minute.toString().padLeft(2, '0')}';
  }

  /// Erstellt ein AdminUser aus JSON (API Response)
  factory AdminUser.fromJson(Map<String, dynamic> json) {
    // Validierung der Pflichtfelder
    if (json['id'] == null || json['id'].toString().isEmpty) {
      throw ArgumentError('id ist erforderlich');
    }
    if (json['firstName'] == null || json['firstName'].toString().isEmpty) {
      throw ArgumentError('firstName ist erforderlich');
    }
    if (json['lastName'] == null || json['lastName'].toString().isEmpty) {
      throw ArgumentError('lastName ist erforderlich');
    }

    return AdminUser(
      id: json['id'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      role: json['role'] as String? ?? 'user',
      isActivated: json['isActivated'] as bool? ?? true,
      lastLogin: json['lastLogin'] != null
          ? DateTime.parse(json['lastLogin'] as String)
          : null,
      isDeleted: json['isDeleted'] as bool? ?? false,
      deletedAt: json['deletedAt'] != null
          ? DateTime.parse(json['deletedAt'] as String)
          : null,
      deletedBy: json['deletedBy'] as String?,
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'role': role,
      'isActivated': isActivated,
      'lastLogin': lastLogin?.toIso8601String(),
      'isDeleted': isDeleted,
      'deletedAt': deletedAt?.toIso8601String(),
      'deletedBy': deletedBy,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  AdminUser copyWith({
    String? id,
    String? firstName,
    String? lastName,
    String? role,
    bool? isActivated,
    DateTime? lastLogin,
    bool? isDeleted,
    DateTime? deletedAt,
    String? deletedBy,
  }) {
    return AdminUser(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role ?? this.role,
      isActivated: isActivated ?? this.isActivated,
      lastLogin: lastLogin ?? this.lastLogin,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      deletedBy: deletedBy ?? this.deletedBy,
    );
  }

  @override
  String toString() {
    return 'AdminUser(id: $id, fullName: $fullName, role: $role, isActivated: $isActivated, isDeleted: $isDeleted)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdminUser &&
        other.id == id &&
        other.firstName == firstName &&
        other.lastName == lastName &&
        other.role == role &&
        other.isActivated == isActivated &&
        other.lastLogin == lastLogin &&
        other.isDeleted == isDeleted &&
        other.deletedAt == deletedAt &&
        other.deletedBy == deletedBy;
  }

  @override
  int get hashCode {
    return Object.hash(id, firstName, lastName, role, isActivated, lastLogin, isDeleted, deletedAt, deletedBy);
  }
}