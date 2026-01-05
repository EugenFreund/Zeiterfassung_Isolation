import '../models/location_info.dart';
import '../models/create_time_entry_request.dart';

class Validation {
  /// Validiert ob ein CreateTimeEntryRequest alle erforderlichen Felder hat
  static bool isValidTimeEntryRequest(CreateTimeEntryRequest request) {
    return request.entryType.trim().isNotEmpty &&
        isValidEntryType(request.entryType) &&
        isValidTimestamp(request.timestamp) &&
        (request.locationInfo == null || isValidLocationInfo(request.locationInfo!));
  }

  /// Validiert ob ein EntryType gültig ist
  static bool isValidEntryType(String entryType) {
    const validTypes = ['start', 'end', 'pause_start', 'pause_end'];
    return validTypes.contains(entryType.toLowerCase());
  }

  /// Validiert ob ein Zeitstempel gültig ist
  static bool isValidTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    // Zeitstempel darf nicht mehr als 5 Minuten in der Zukunft liegen
    return timestamp.isBefore(now.add(const Duration(minutes: 5)));
  }

  /// Validiert LocationInfo
  static bool isValidLocationInfo(LocationInfo locationInfo) {
    return isValidLatitude(locationInfo.latitude) &&
        isValidLongitude(locationInfo.longitude) &&
        (locationInfo.accuracy == null || locationInfo.accuracy! >= 0);
  }

  /// Validiert ob GPS-Koordinaten im gültigen Format sind
  static bool isValidCoordinate(double coordinate) {
    return coordinate.isFinite && !coordinate.isNaN;
  }

  /// Validiert Latitude (-90 bis 90)
  static bool isValidLatitude(double latitude) {
    if (!isValidCoordinate(latitude)) return false;
    return latitude >= -90 && latitude <= 90;
  }

  /// Validiert Longitude (-180 bis 180)
  static bool isValidLongitude(double longitude) {
    if (!isValidCoordinate(longitude)) return false;
    return longitude >= -180 && longitude <= 180;
  }

  /// Validiert User-ID (nicht leer)
  static bool isValidUserId(String id) {
    return id.trim().isNotEmpty;
  }

  /// Validiert Passwort-Stärke
  static bool isValidPassword(String password) {
    if (password.length < 8) return false;
    
    // Mindestens ein Großbuchstabe
    if (!password.contains(RegExp(r'[A-Z]'))) return false;
    
    // Mindestens ein Kleinbuchstabe
    if (!password.contains(RegExp(r'[a-z]'))) return false;
    
    // Mindestens eine Zahl
    if (!password.contains(RegExp(r'[0-9]'))) return false;
    
    return true;
  }

  /// Validiert E-Mail-Format
  static bool isValidEmail(String email) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email);
  }

  /// Validiert Namen (Vor- und Nachname)
  static bool isValidName(String name) {
    return name.trim().length >= 2 && 
        RegExp(r'^[a-zA-ZäöüÄÖÜß\s-]+$').hasMatch(name.trim());
  }
}
