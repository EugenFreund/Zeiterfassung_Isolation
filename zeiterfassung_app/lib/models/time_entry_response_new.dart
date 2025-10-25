import 'location_info.dart';

/// Response-Model für einzelne Zeiterfassungseinträge (ASP.NET API Format)
/// 
/// Erweiterte Version für die neue REST API
class TimeEntryResponseNew {
  final String id;
  final String entryType;
  final DateTime timestamp;
  final DateTime workDate;
  final String? notes;
  final LocationInfo? locationInfo;
  final String? deviceInfo;
  final DateTime createdAt;
  final DateTime? updatedAt;

  TimeEntryResponseNew({
    required this.id,
    required this.entryType,
    required this.timestamp,
    required this.workDate,
    this.notes,
    this.locationInfo,
    this.deviceInfo,
    required this.createdAt,
    this.updatedAt,
  });

  /// Formatierte Zeit für Anzeige (HH:mm)
  String get formattedTime {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }

  /// Formatiertes Datum für Anzeige (dd.MM.yyyy)
  String get formattedDate {
    return '${workDate.day.toString().padLeft(2, '0')}.${workDate.month.toString().padLeft(2, '0')}.${workDate.year}';
  }

  /// Formatierte Erstellungszeit für Anzeige
  String get formattedCreatedAt {
    return '${createdAt.day.toString().padLeft(2, '0')}.${createdAt.month.toString().padLeft(2, '0')}.${createdAt.year} ${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';
  }

  /// Icon für den Entry-Type
  String get actionIcon {
    switch (entryType.toLowerCase()) {
      case 'start':
        return '🟢';
      case 'end':
        return '🔴';
      case 'pause_start':
        return '⏸️';
      case 'pause_end':
        return '▶️';
      default:
        return '⚪';
    }
  }

  /// Beschreibung für den Entry-Type
  String get actionDescription {
    switch (entryType.toLowerCase()) {
      case 'start':
        return 'Arbeitsbeginn';
      case 'end':
        return 'Arbeitsende';
      case 'pause_start':
        return 'Pause begonnen';
      case 'pause_end':
        return 'Pause beendet';
      default:
        return entryType;
    }
  }

  /// Prüft ob der Eintrag GPS-Daten hat
  bool get hasLocation => locationInfo != null && locationInfo!.isValid;

  /// Google Maps Link (falls GPS-Daten vorhanden)
  String? get googleMapsLink => locationInfo?.googleMapsLink;

  /// Erstellt TimeEntryResponseNew aus JSON
  factory TimeEntryResponseNew.fromJson(Map<String, dynamic> json) {
    return TimeEntryResponseNew(
      id: json['id'] as String? ?? '',
      entryType: json['entryType'] as String? ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
      workDate: json['workDate'] != null
          ? DateTime.parse(json['workDate'] as String)
          : DateTime.now(),
      notes: json['notes'] as String?,
      locationInfo: json['locationInfo'] != null
          ? LocationInfo.fromJson(json['locationInfo'] as Map<String, dynamic>)
          : null,
      deviceInfo: json['deviceInfo'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'entryType': entryType,
      'timestamp': timestamp.toIso8601String(),
      'workDate': workDate.toIso8601String(),
      'notes': notes,
      'locationInfo': locationInfo?.toJson(),
      'deviceInfo': deviceInfo,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  TimeEntryResponseNew copyWith({
    String? id,
    String? entryType,
    DateTime? timestamp,
    DateTime? workDate,
    String? notes,
    LocationInfo? locationInfo,
    String? deviceInfo,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TimeEntryResponseNew(
      id: id ?? this.id,
      entryType: entryType ?? this.entryType,
      timestamp: timestamp ?? this.timestamp,
      workDate: workDate ?? this.workDate,
      notes: notes ?? this.notes,
      locationInfo: locationInfo ?? this.locationInfo,
      deviceInfo: deviceInfo ?? this.deviceInfo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'TimeEntryResponseNew(id: $id, entryType: $entryType, timestamp: $timestamp, workDate: $workDate, hasLocation: $hasLocation)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TimeEntryResponseNew &&
        other.id == id &&
        other.entryType == entryType &&
        other.timestamp == timestamp &&
        other.workDate == workDate &&
        other.notes == notes &&
        other.locationInfo == locationInfo &&
        other.deviceInfo == deviceInfo &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      entryType,
      timestamp,
      workDate,
      notes,
      locationInfo,
      deviceInfo,
      createdAt,
      updatedAt,
    );
  }
}