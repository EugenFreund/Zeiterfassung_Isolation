import 'action_type.dart';

class TimeEntry {
  final String id;
  final String timestamp;
  final ActionType aktion;
  final String latitude;
  final String longitude;
  final String mitarbeiterId;
  final bool synced;

  TimeEntry({
    required this.id,
    required this.timestamp,
    required this.aktion,
    required this.latitude,
    required this.longitude,
    required this.mitarbeiterId,
    this.synced = false,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp,
        'aktion': aktion.name,
        'latitude': latitude,
        'longitude': longitude,
        'mitarbeiter_id': mitarbeiterId,
      };

  factory TimeEntry.fromJson(Map<String, dynamic> json, String id) {
    return TimeEntry(
      id: id,
      timestamp: json['timestamp'] as String,
      aktion: ActionType.values.firstWhere(
        (e) => e.name == json['aktion'],
      ),
      latitude: json['latitude'] as String,
      longitude: json['longitude'] as String,
      mitarbeiterId: json['mitarbeiter_id'] as String,
      synced: json['synced'] as bool? ?? false,
    );
  }

  TimeEntry copyWith({
    String? id,
    String? timestamp,
    ActionType? aktion,
    String? latitude,
    String? longitude,
    String? mitarbeiterId,
    bool? synced,
  }) {
    return TimeEntry(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      aktion: aktion ?? this.aktion,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      mitarbeiterId: mitarbeiterId ?? this.mitarbeiterId,
      synced: synced ?? this.synced,
    );
  }
}
