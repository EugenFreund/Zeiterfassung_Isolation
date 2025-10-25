/// Response-Model für Admin-Benutzerliste
/// 
/// Erweiterte Version für die ASP.NET API mit zusätzlichen Admin-Informationen
class AdminUserResponse {
  final String id;
  final String vorname;
  final String nachname;
  final String email;
  final String rolle;
  final bool isActivated;
  final bool isVerified;
  final DateTime? lastLogin;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int totalTimeEntries;
  final DateTime? lastTimeEntry;

  AdminUserResponse({
    required this.id,
    required this.vorname,
    required this.nachname,
    required this.email,
    required this.rolle,
    required this.isActivated,
    required this.isVerified,
    this.lastLogin,
    required this.createdAt,
    this.updatedAt,
    required this.totalTimeEntries,
    this.lastTimeEntry,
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
    if (!isActivated) return 'Deaktiviert';
    if (!isVerified) return 'Nicht verifiziert';
    return 'Aktiv';
  }

  /// Status-Icon für die Anzeige
  String get statusIcon {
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
      vorname: json['vorname'] as String? ?? '',
      nachname: json['nachname'] as String? ?? '',
      email: json['email'] as String? ?? '',
      rolle: json['rolle'] as String? ?? 'user',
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
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vorname': vorname,
      'nachname': nachname,
      'email': email,
      'rolle': rolle,
      'isActivated': isActivated,
      'isVerified': isVerified,
      'lastLogin': lastLogin?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'totalTimeEntries': totalTimeEntries,
      'lastTimeEntry': lastTimeEntry?.toIso8601String(),
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  AdminUserResponse copyWith({
    String? id,
    String? vorname,
    String? nachname,
    String? email,
    String? rolle,
    bool? isActivated,
    bool? isVerified,
    DateTime? lastLogin,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? totalTimeEntries,
    DateTime? lastTimeEntry,
  }) {
    return AdminUserResponse(
      id: id ?? this.id,
      vorname: vorname ?? this.vorname,
      nachname: nachname ?? this.nachname,
      email: email ?? this.email,
      rolle: rolle ?? this.rolle,
      isActivated: isActivated ?? this.isActivated,
      isVerified: isVerified ?? this.isVerified,
      lastLogin: lastLogin ?? this.lastLogin,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      totalTimeEntries: totalTimeEntries ?? this.totalTimeEntries,
      lastTimeEntry: lastTimeEntry ?? this.lastTimeEntry,
    );
  }

  @override
  String toString() {
    return 'AdminUserResponse(id: $id, fullName: $fullName, rolle: $rolle, isActivated: $isActivated, isVerified: $isVerified, totalTimeEntries: $totalTimeEntries)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdminUserResponse &&
        other.id == id &&
        other.vorname == vorname &&
        other.nachname == nachname &&
        other.email == email &&
        other.rolle == rolle &&
        other.isActivated == isActivated &&
        other.isVerified == isVerified &&
        other.lastLogin == lastLogin &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.totalTimeEntries == totalTimeEntries &&
        other.lastTimeEntry == lastTimeEntry;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      vorname,
      nachname,
      email,
      rolle,
      isActivated,
      isVerified,
      lastLogin,
      createdAt,
      updatedAt,
      totalTimeEntries,
      lastTimeEntry,
    );
  }
}