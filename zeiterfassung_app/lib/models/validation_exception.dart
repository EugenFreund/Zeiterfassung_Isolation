/// Exception für Validierungsfehler
/// 
/// Wird geworfen wenn Model-Validierung fehlschlägt
class ValidationException implements Exception {
  final String message;
  final List<String> errors;
  final String? field;

  ValidationException(
    this.message, {
    this.errors = const [],
    this.field,
  });

  /// Erstellt ValidationException für ein einzelnes Feld
  factory ValidationException.field(String field, String error) {
    return ValidationException(
      'Validierungsfehler in Feld "$field"',
      errors: [error],
      field: field,
    );
  }

  /// Erstellt ValidationException für mehrere Fehler
  factory ValidationException.multiple(List<String> errors) {
    return ValidationException(
      'Mehrere Validierungsfehler aufgetreten',
      errors: errors,
    );
  }

  /// Gibt alle Fehlermeldungen als String zurück
  String get allErrors => errors.join(', ');

  /// Prüft ob es sich um einen Feld-spezifischen Fehler handelt
  bool get isFieldError => field != null;

  /// Prüft ob mehrere Fehler vorhanden sind
  bool get hasMultipleErrors => errors.length > 1;

  @override
  String toString() {
    if (errors.isEmpty) return message;
    return '$message: ${errors.join(', ')}';
  }
}