import 'package:geolocator/geolocator.dart';
import '../models/location_info.dart';

class GPSService {
  /// Prüft ob Standortdienste aktiviert sind
  Future<bool> isLocationEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Fordert Standort-Berechtigungen an
  Future<bool> requestPermissions() async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// Ruft die aktuellen GPS-Koordinaten ab
  Future<LocationInfo> getCurrentLocation() async {
    // Prüfe ob Standortdienste aktiviert sind
    final serviceEnabled = await isLocationEnabled();
    if (!serviceEnabled) {
      throw Exception('Standortdienste sind deaktiviert');
    }

    // Prüfe Berechtigungen
    final hasPermission = await requestPermissions();
    if (!hasPermission) {
      throw Exception('Standort-Berechtigung wurde verweigert');
    }

    try {
      // Hole aktuelle Position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      return LocationInfo(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
      );
    } catch (e) {
      throw Exception('Fehler beim Abrufen der GPS-Koordinaten: $e');
    }
  }

  /// Prüft den aktuellen Berechtigungsstatus
  Future<LocationPermission> checkPermissionStatus() async {
    return await Geolocator.checkPermission();
  }

  /// Öffnet die App-Einstellungen für Berechtigungen
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }
}
