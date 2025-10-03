import '../models/time_entry.dart';
import 'time_utils.dart';

class Validation {
  /// Validiert ob ein TimeEntry alle erforderlichen Felder hat
  static bool isValidTimeEntry(TimeEntry entry) {
    return entry.id.isNotEmpty &&
        TimeUtils.isValidTimestamp(entry.timestamp) &&
        entry.latitude.isNotEmpty &&
        entry.longitude.isNotEmpty &&
        entry.mitarbeiterId.isNotEmpty;
  }

  /// Validiert ob GPS-Koordinaten im gültigen Format sind
  static bool isValidCoordinate(String coordinate) {
    if (coordinate.isEmpty) return false;
    
    try {
      final value = double.parse(coordinate);
      return value.isFinite;
    } catch (e) {
      return false;
    }
  }

  /// Validiert Latitude (-90 bis 90)
  static bool isValidLatitude(String latitude) {
    if (!isValidCoordinate(latitude)) return false;
    
    final value = double.parse(latitude);
    return value >= -90 && value <= 90;
  }

  /// Validiert Longitude (-180 bis 180)
  static bool isValidLongitude(String longitude) {
    if (!isValidCoordinate(longitude)) return false;
    
    final value = double.parse(longitude);
    return value >= -180 && value <= 180;
  }

  /// Validiert Mitarbeiter-ID (nicht leer)
  static bool isValidMitarbeiterId(String id) {
    return id.trim().isNotEmpty;
  }
}
