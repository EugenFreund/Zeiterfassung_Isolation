import 'location_info.dart';

/// Request-Model für die Erstellung von Zeiterfassungseinträgen
/// 
/// Wird für POST /api/v1/timeentries verwendet
class CreateTimeEntryRequest {
  final String entryType;
  final DateTime timestamp;
  final String? notes;
  final LocationInfo? locationInfo;
  final String? deviceInfo;

  CreateTimeEntryRequest({
    required this.entryType,
    required this.timestamp,
    this.notes,
    this.locationInfo,
    this.deviceInfo,
  });

  /// Validiert die Request-Daten
  bool isValid() {
    return entryType.trim().isNotEmpty &&
           _isValidEntryType(entryType) &&
           timestamp.isBefore(DateTime.now().add(const Duration(minutes: 5))); // Max 5 Min in Zukunft
  }

  /// Prüft ob der Entry-Type gültig ist
  bool _isValidEntryType(String type) {
    const validTypes = ['start', 'end', 'pause_start', 'pause_end'];
    return validTypes.contains(type.toLowerCase());
  }

  /// Gibt Validierungsfehler zurück
  List<String> getValidationErrors() {
    final errors = <String>[];
    
    if (entryType.trim().isEmpty) {
      errors.add('Entry-Type ist erforderlich');
    } else if (!_isValidEntryType(entryType)) {
      errors.add('Ungültiger Entry-Type: $entryType');
    }
    
    final now = DateTime.now();
    if (timestamp.isAfter(now.add(const Duration(minutes: 5)))) {
      errors.add('Zeitstempel darf nicht mehr als 5 Minuten in der Zukunft liegen');
    }
    
    if (locationInfo != null && !locationInfo!.isValid) {
      errors.add('Ungültige GPS-Koordinaten');
    }
    
    return errors;
  }

  /// Erstellt CreateTimeEntryRequest aus JSON
  factory CreateTimeEntryRequest.fromJson(Map<String, dynamic> json) {
    return CreateTimeEntryRequest(
      entryType: json['entryType'] as String? ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
      notes: json['notes'] as String?,
      locationInfo: json['locationInfo'] != null
          ? LocationInfo.fromJson(json['locationInfo'] as Map<String, dynamic>)
          : null,
      deviceInfo: json['deviceInfo'] as String?,
    );
  }

  /// Konvertiert zu JSON
  Map<String, dynamic> toJson() {
    return {
      'entryType': entryType.trim(),
      'timestamp': timestamp.toUtc().toIso8601String(),
      'notes': notes?.trim(),
      'locationInfo': locationInfo?.toJson(),
      'deviceInfo': deviceInfo?.trim(),
    };
  }

  /// Erstellt eine Kopie mit geänderten Werten
  CreateTimeEntryRequest copyWith({
    String? entryType,
    DateTime? timestamp,
    String? notes,
    LocationInfo? locationInfo,
    String? deviceInfo,
  }) {
    return CreateTimeEntryRequest(
      entryType: entryType ?? this.entryType,
      timestamp: timestamp ?? this.timestamp,
      notes: notes ?? this.notes,
      locationInfo: locationInfo ?? this.locationInfo,
      deviceInfo: deviceInfo ?? this.deviceInfo,
    );
  }

  @override
  String toString() {
    return 'CreateTimeEntryRequest(entryType: $entryType, timestamp: $timestamp, notes: $notes, hasLocation: ${locationInfo != null}, deviceInfo: $deviceInfo)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CreateTimeEntryRequest &&
        other.entryType == entryType &&
        other.timestamp == timestamp &&
        other.notes == notes &&
        other.locationInfo == locationInfo &&
        other.deviceInfo == deviceInfo;
  }

  @override
  int get hashCode {
    return Object.hash(entryType, timestamp, notes, locationInfo, deviceInfo);
  }
}