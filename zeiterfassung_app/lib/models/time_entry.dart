import 'action_type.dart';

class TimeEntry {
  final String id;
  final String timestamp;
  final ActionType aktion;
  final String lat;
  final String lon;
  final String userId;
  final bool synced;

  TimeEntry({
    required this.id,
    required this.timestamp,
    required this.aktion,
    required this.lat,
    required this.lon,
    required this.userId,
    this.synced = false,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp,
    'aktion': aktion.apiName, // Use API-compatible name
    'lat': lat,
    'lon': lon,
    'user_id': userId,
  };

  factory TimeEntry.fromJson(Map<String, dynamic> json, String id) {
    return TimeEntry(
      id: id,
      timestamp: json['timestamp'] as String,
      aktion: ActionTypeExtension.fromApiName(json['aktion'] as String),
      lat: json['lat'] as String? ??  '',
      lon: json['lon'] as String? ??  '',
      userId: json['user_id'] as String, // Backward compatibility
      synced: json['synced'] as bool? ?? false,
    );
  }

  TimeEntry copyWith({
    String? id,
    String? timestamp,
    ActionType? aktion,
    String? lat,
    String? lon,
    String? userId,
    bool? synced,
  }) {
    return TimeEntry(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      aktion: aktion ?? this.aktion,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      userId: userId ?? this.userId,
      synced: synced ?? this.synced,
    );
  }
}
