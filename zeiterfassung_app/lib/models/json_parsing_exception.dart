/// Exception für JSON-Parsing-Fehler
/// 
/// Wird geworfen wenn JSON-Daten nicht korrekt geparst werden können
class JsonParsingException implements Exception {
  final String message;
  final String? fieldName;
  final String? expectedType;
  final String? jsonData;
  final dynamic originalError;

  JsonParsingException({
    required this.message,
    this.fieldName,
    this.expectedType,
    this.jsonData,
    this.originalError,
  });

  /// Erstellt JsonParsingException für fehlendes Feld
  factory JsonParsingException.missingField(String fieldName, String expectedType) {
    return JsonParsingException(
      message: 'Erforderliches Feld "$fieldName" fehlt oder ist ungültig',
      fieldName: fieldName,
      expectedType: expectedType,
    );
  }

  /// Erstellt JsonParsingException für ungültigen Typ
  factory JsonParsingException.invalidType(
    String fieldName,
    String expectedType,
    String actualType,
  ) {
    return JsonParsingException(
      message: 'Feld "$fieldName" hat ungültigen Typ. Erwartet: $expectedType, Erhalten: $actualType',
      fieldName: fieldName,
      expectedType: expectedType,
    );
  }

  /// Erstellt JsonParsingException für allgemeine Parsing-Fehler
  factory JsonParsingException.general(
    String message, {
    String? jsonData,
    dynamic originalError,
  }) {
    return JsonParsingException(
      message: message,
      jsonData: jsonData,
      originalError: originalError,
    );
  }

  /// Prüft ob es sich um einen Feld-spezifischen Fehler handelt
  bool get isFieldError => fieldName != null;

  /// Gibt eine detaillierte Fehlermeldung zurück
  String get detailedMessage {
    final buffer = StringBuffer(message);
    
    if (fieldName != null) {
      buffer.write(' (Feld: $fieldName)');
    }
    
    if (expectedType != null) {
      buffer.write(' (Erwarteter Typ: $expectedType)');
    }
    
    if (originalError != null) {
      buffer.write(' (Original-Fehler: $originalError)');
    }
    
    return buffer.toString();
  }

  @override
  String toString() {
    return 'JsonParsingException: $detailedMessage';
  }
}