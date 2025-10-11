/// Response-Model für Zeiteinträge-Abfrage
class TimeEntryResponse {
  final bool success;
  final int count;
  final List<TimeEntryData> entries;
  final String? errorMessage;

  TimeEntryResponse({
    required this.success,
    required this.count,
    required this.entries,
    this.errorMessage,
  });

  factory TimeEntryResponse.fromJson(Map<String, dynamic> json) {
    try {
      print('🔵 [PARSING] Parsing TimeEntryResponse...');
      print('   Success: ${json['success']}');
      print('   Count: ${json['count']}');
      print('   Entries length: ${(json['entries'] as List<dynamic>?)?.length ?? 0}');
      
      final entries = (json['entries'] as List<dynamic>?)
              ?.map((e) {
                try {
                  return TimeEntryData.fromJson(e as Map<String, dynamic>);
                } catch (parseError) {
                  print('🔴 [PARSING] Error parsing entry: $e');
                  print('   Error: $parseError');
                  rethrow;
                }
              })
              .toList() ??
          [];
      
      print('🟢 [PARSING] Successfully parsed ${entries.length} entries');
      
      return TimeEntryResponse(
        success: json['success'] as bool? ?? false,
        count: json['count'] as int? ?? 0,
        entries: entries,
        errorMessage: json['errorMessage'] as String?,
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
    };
  }
}

/// Einzelner Zeiteintrag
class TimeEntryData {
  final String id;
  final String mitarbeiterId;
  final String datum;
  final String uhrzeit;
  final String aktion;
  final String? gpsLink;
  final String? latitude;
  final String? longitude;
  final String erfasstAm;
  final String erfasstAmFormatted;

  TimeEntryData({
    required this.id,
    required this.mitarbeiterId,
    required this.datum,
    required this.uhrzeit,
    required this.aktion,
    this.gpsLink,
    this.latitude,
    this.longitude,
    required this.erfasstAm,
    required this.erfasstAmFormatted,
  });

  factory TimeEntryData.fromJson(Map<String, dynamic> json) {
    return TimeEntryData(
      id: json['id']?.toString() ?? '',
      mitarbeiterId: json['mitarbeiter_id'] as String? ?? '',
      datum: json['datum'] as String? ?? '',
      uhrzeit: json['uhrzeit'] as String? ?? '',
      aktion: json['aktion'] as String? ?? '',
      gpsLink: json['gps_link'] as String?,
      latitude: json['latitude'] as String?,
      longitude: json['longitude'] as String?,
      erfasstAm: json['erfasst_am'] as String? ?? '',
      erfasstAmFormatted: json['erfasst_am_formatted'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'mitarbeiter_id': mitarbeiterId,
      'datum': datum,
      'uhrzeit': uhrzeit,
      'aktion': aktion,
      'gps_link': gpsLink,
      'latitude': latitude,
      'longitude': longitude,
      'erfasst_am': erfasstAm,
      'erfasst_am_formatted': erfasstAmFormatted,
    };
  }

  /// Gibt ein Icon für die Aktion zurück
  String get actionIcon {
    switch (aktion.toLowerCase()) {
      case 'arbeitsbeginn':
      case 'kommen':
        return '🟢';
      case 'arbeitsende':
      case 'gehen':
        return '🔴';
      case 'pausenbeginn':
      case 'pausestart':
        return '⏸️';
      case 'pausenende':
        return '▶️';
      default:
        return '⏰';
    }
  }

  /// Gibt eine lesbare Beschreibung der Aktion zurück
  String get actionDescription {
    switch (aktion.toLowerCase()) {
      case 'arbeitsbeginn':
      case 'kommen':
        return 'Arbeitsbeginn';
      case 'arbeitsende':
      case 'gehen':
        return 'Arbeitsende';
      case 'pausenbeginn':
      case 'pausestart':
        return 'Pausenbeginn';
      case 'pausenende':
        return 'Pausenende';
      default:
        return aktion;
    }
  }

  @override
  String toString() {
    return 'TimeEntryData(id: $id, datum: $datum, uhrzeit: $uhrzeit, aktion: $aktion)';
  }
}