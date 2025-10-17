class LocationData {
  final String lat;
  final String lon;

  LocationData({
    required this.lat,
    required this.lon,
  });

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lon': lon,
      };

  factory LocationData.fromJson(Map<String, dynamic> json) {
    return LocationData(
      lat: json['lat'] as String? ??  '',
      lon: json['lon'] as String? ??  '',
    );
  }
}
