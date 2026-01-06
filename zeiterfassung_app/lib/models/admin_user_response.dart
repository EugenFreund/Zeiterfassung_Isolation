/// Response-Model für Admin-Benutzerliste
/// 
/// Erweiterte Version für die ASP.NET API mit zusätzlichen Admin-Informationen
class AdminUserResponse {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String role;
  final bool isActivated;
  final bool isVerified;
  final DateTime? lastLogin;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int totalTimeEntries;
  final DateTime? lastTimeEntry;
  final bool isDeleted;
  final DateTime? deletedAt;
  final String? deletedBy;

  AdminUserResponse({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
    required this.isActivated,
    required this.isVerified,
    this.lastLogin,
    required this.createdAt,
    this.updatedAt,
    required this.totalTimeEntries,
    this.lastTimeEntry,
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
    if (!isActivated) return 'Deaktiviert';
    if (!isVerified) return 'Nicht verifiziert';
    return 'Aktiv';
  }

  /// Status-Icon für die Anzeige
  String get statusIcon {
    if (isDeleted) return '⛔';
    if (!isActivated) return '🔴';
    if (!isVerified) return '🟡';
    return '🟢';
  }

  /// Prüft ob der Benutzer kürzlich aktiv war (innerhalb der letzten 30 Tage)
  bool get isRecentlyActive {
    if (lastLogin == null) return false;
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    return lastLogin!.isAfter(thirtyDaysAgo);
  }

  /// Prüft ob der Benutzer kürzlich Zeiteinträge erstellt hat (innerhalb der letzten 7 Tage)
  bool get hasRecentTimeEntries {
    if (lastTimeEntry == null) return false;
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    return lastTimeEntry!.isAfter(sevenDaysAgo);
  }

  /// Formatiertes letztes Login-Datum
  String get formattedLastLogin {
    if (lastLogin == null) return 'Nie';
    return '${lastLogin!.day.toString().padLeft(2, '0')}.${lastLogin!.month.toString().padLeft(2, '0')}.${lastLogin!.year} ${lastLogin!.hour.toString().padLeft(2, '0')}:${lastLogin!.minute.toString().padLeft(2, '0')}';
  }

  /// Formatiertes Erstellungsdatum
  String get formattedCreatedAt {
    return '${createdAt.day.toString().padLeft(2, '0')}.${createdAt.month.toString().padLeft(2, '0')}.${createdAt.year}';
  }

  /// Erstellt AdminUserResponse aus JSON
  factory AdminUserResponse.fromJson(Map<String, dynamic> json) {
    return AdminUserResponse(
      id: json['id'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
      isActivated: json['isActivated'] as bool? ?? true,
      isVerified: json['isVerified'] as bool? ?? false,
      lastLogin: json['lastLogin'] != null
          ? DateTime.parse(json['lastLogin'] as String)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
      totalTimeEntries: json['totalTimeEntries'] as int? ?? 0,
      lastTimeEntry: json['lastTimeEntry'] != null
          ? DateTime.parse(json['lastTimeEntry'] as String)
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
      'email': email,
      'role': role,
      'isActivated': isActivated,
      'isVerified': isVerified,
      'lastLogin': lastLogin?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'totalTimeEntries': totalTimeEntries,
      'lastTimeEntry': lastTimeEntry?.toIso8601String(),
      'isDeleted': isDeleted,
      'deletedAt': deletedAt?.toIso8601String(),
      'deletedBy': deletedBy,
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  AdminUserResponse copyWith({
    String? id,
    String? firstName,
    String? lastName,
    String? email,
    String? role,
    bool? isActivated,
    bool? isVerified,
    DateTime? lastLogin,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? totalTimeEntries,
    DateTime? lastTimeEntry,
    bool? isDeleted,
    DateTime? deletedAt,
    String? deletedBy,
  }) {
    return AdminUserResponse(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      role: role ?? this.role,
      isActivated: isActivated ?? this.isActivated,
      isVerified: isVerified ?? this.isVerified,
      lastLogin: lastLogin ?? this.lastLogin,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      totalTimeEntries: totalTimeEntries ?? this.totalTimeEntries,
      lastTimeEntry: lastTimeEntry ?? this.lastTimeEntry,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      deletedBy: deletedBy ?? this.deletedBy,
    );
  }

  @override
  String toString() {
    return 'AdminUserResponse(id: $id, fullName: $fullName, role: $role, isActivated: $isActivated, isVerified: $isVerified, isDeleted: $isDeleted, totalTimeEntries: $totalTimeEntries)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdminUserResponse &&
        other.id == id &&
        other.firstName == firstName &&
        other.lastName == lastName &&
        other.email == email &&
        other.role == role &&
        other.isActivated == isActivated &&
        other.isVerified == isVerified &&
        other.lastLogin == lastLogin &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.totalTimeEntries == totalTimeEntries &&
        other.lastTimeEntry == lastTimeEntry &&
        other.isDeleted == isDeleted &&
        other.deletedAt == deletedAt &&
        other.deletedBy == deletedBy;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      firstName,
      lastName,
      email,
      role,
      isActivated,
      isVerified,
      lastLogin,
      createdAt,
      updatedAt,
      totalTimeEntries,
      lastTimeEntry,
      isDeleted,
      deletedAt,
      deletedBy,
    );
  }
}