import 'action_type.dart';

/// Response-Model für Zeiteinträge-Abfrage
class TimeEntryResponse {
  final bool success;
  final int count;
  final List<TimeEntryData> entries;
  final String? errorMessage;
  final String? message;

  TimeEntryResponse({
    required this.success,
    required this.count,
    required this.entries,
    this.errorMessage,
    this.message,
  });

  factory TimeEntryResponse.fromJson(Map<String, dynamic> json) {
    try {
      print('🔵 [PARSING] Parsing TimeEntryResponse...');
      print('   Success: ${json['success']}');

      // n8n sendet Daten in 'entries' Array (neues Format) oder 'timeEntries' Array (altes Format)
      final entriesArray = json['entries'] as List<dynamic>? ?? json['timeEntries'] as List<dynamic>?;
      print('   Entries length: ${entriesArray?.length ?? 0}');

      final entries = entriesArray?.map((item) {
            try {
              // Neues Format: direktes Array von Objekten
              if (item is Map<String, dynamic> && !item.containsKey('json')) {
                return TimeEntryData.fromJson(item);
              }
              // Altes n8n Format: {"json": {...}, "pairedItem": {...}}
              else if (item is Map<String, dynamic> && item.containsKey('json')) {
                final jsonData = item['json'] as Map<String, dynamic>;
                return TimeEntryData.fromJson(jsonData);
              }
              // Fallback
              else {
                return TimeEntryData.fromJson(item as Map<String, dynamic>);
              }
            } catch (parseError) {
              print('🔴 [PARSING] Error parsing entry: $item');
              print('   Error: $parseError');
              rethrow;
            }
          }).toList() ?? [];

      print('🟢 [PARSING] Successfully parsed ${entries.length} entries');

      return TimeEntryResponse(
        success: json['success'] as bool? ?? false,
        count: entries.length,
        entries: entries,
        errorMessage: json['errorMessage'] as String?,
        message: json['message'] as String?,
      );
    } catch (e) {
      print('🔴 [PARSING] Error parsing TimeEntryResponse: $e');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'count': count,
      'entries': entries.map((e) => e.toJson()).toList(),
      'errorMessage': errorMessage,
      'message': message,
    };
  }
}

/// Einzelner Zeiteintrag
class TimeEntryData {
  final String id;
  final String userId;
  final String datum;
  final String uhrzeit;
  final ActionType aktion;
  final String? gpsLink;
  final String? lat;
  final String? lon;
  final String erfasstAm;
  final String erfasstAmFormatted;

  TimeEntryData({
    required this.id,
    required this.userId,
    required this.datum,
    required this.uhrzeit,
    required this.aktion,
    this.gpsLink,
    this.lat,
    this.lon,
    required this.erfasstAm,
    required this.erfasstAmFormatted,
  });

  factory TimeEntryData.fromJson(Map<String, dynamic> json) {
    // Backend sendet: entry_type, timestamp_entry, created_at, work_date, location_info
    final timestampEntry = json['timestamp_entry'] as String?;
    final workDate = json['work_date'] as String?;
    final createdAt = json['created_at'] as String?;
    
    // Location-Daten aus location_info extrahieren
    final locationInfo = json['location_info'] as Map<String, dynamic>?;
    final lat = locationInfo?['lat']?.toString() ?? json['lat']?.toString();
    final lon = locationInfo?['lon']?.toString() ?? json['lon']?.toString();

    return TimeEntryData(
      id: json['id']?.toString() ?? '',
      userId: json['user_id'] as String? ?? '',
      datum: workDate?.split('T')[0] ?? '', // Extrahiere Datum aus work_date
      uhrzeit: timestampEntry != null ? _formatTime(timestampEntry) : '',
      aktion: ActionTypeExtension.fromApiName(
        json['entry_type'] as String? ?? json['aktion'] as String? ?? 'start',
      ),
      gpsLink: _generateGoogleMapsLink(lat, lon),
      lat: lat,
      lon: lon,
      erfasstAm: createdAt ?? json['erfasst_am'] as String? ?? '',
      erfasstAmFormatted: createdAt != null ? _formatDateTime(createdAt) : '',
    );
  }

  // Hilfsfunktion zum Formatieren der Zeit
  static String _formatTime(String timestamp) {
    try {
      final dateTime = DateTime.parse(timestamp);
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return timestamp;
    }
  }

  // Hilfsfunktion zum Formatieren von Datum und Zeit
  static String _formatDateTime(String timestamp) {
    try {
      final dateTime = DateTime.parse(timestamp);
      return '${dateTime.day.toString().padLeft(2, '0')}.${dateTime.month.toString().padLeft(2, '0')}.${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return timestamp;
    }
  }

  // Hilfsfunktion zum Generieren von Google Maps Links mit 10km Zoom
  static String? _generateGoogleMapsLink(String? lat, String? lon) {
    if (lat == null || lon == null || 
        lat.isEmpty || lon.isEmpty ||
        lat == '0.0' || lon == '0.0') {
      return null;
    }
    
    try {
      // Validiere dass es echte Koordinaten sind
      final latValue = double.parse(lat);
      final lonValue = double.parse(lon);
      
      if (latValue == 0.0 && lonValue == 0.0) {
        return null;
      }
      
      // Zoom Level 14 entspricht ca. 10km Umkreis
      return 'https://www.google.com/maps?q=$lat,$lon&z=14';
    } catch (e) {
      return null;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'datum': datum,
      'uhrzeit': uhrzeit,
      'aktion': aktion.apiName,
      'gps_link': gpsLink,
      'lat': lat,
      'lon': lon,
      'erfasst_am': erfasstAm,
      'erfasst_am_formatted': erfasstAmFormatted,
    };
  }

  /// Gibt ein Icon für die Aktion zurück
  String get actionIcon {
    switch (aktion) {
      case ActionType.start:
        return '🟢';
      case ActionType.end:
        return '🔴';
      case ActionType.pauseStart:
        return '⏸️';
      case ActionType.pauseEnd:
        return '▶️';
    }
  }

  /// Gibt eine lesbare Beschreibung der Aktion zurück
  String get actionDescription {
    return aktion.displayName;
  }

  @override
  String toString() {
    return 'TimeEntryData(id: $id, datum: $datum, uhrzeit: $uhrzeit, aktion: $aktion)';
  }
}
