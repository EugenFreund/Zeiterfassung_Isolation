class TimeUtils {
  /// Formatiert den aktuellen Zeitstempel im ISO-8601 Format
  static String getCurrentTimestamp() {
    return DateTime.now().toUtc().toIso8601String();
  }

  /// Formatiert einen DateTime im ISO-8601 Format
  static String formatTimestamp(DateTime dateTime) {
    return dateTime.toUtc().toIso8601String();
  }

  /// Parst einen ISO-8601 Zeitstempel
  static DateTime? parseTimestamp(String timestamp) {
    try {
      return DateTime.parse(timestamp);
    } catch (e) {
      return null;
    }
  }

  /// Validiert ob ein Zeitstempel im korrekten Format ist
  static bool isValidTimestamp(String timestamp) {
    return parseTimestamp(timestamp) != null;
  }
}
