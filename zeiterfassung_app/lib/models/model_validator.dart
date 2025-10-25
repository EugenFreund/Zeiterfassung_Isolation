import 'validation_exception.dart';

/// Utility-Klasse für Model-Validierung
/// 
/// Bietet statische Methoden für häufige Validierungsaufgaben
class ModelValidator {
  
  /// Validiert dass ein String nicht leer ist
  static void validateNotEmpty(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      throw ValidationException.field(fieldName, '$fieldName darf nicht leer sein');
    }
  }

  /// Validiert eine E-Mail-Adresse
  static void validateEmail(String? email, String fieldName) {
    validateNotEmpty(email, fieldName);
    
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(email!.trim())) {
      throw ValidationException.field(fieldName, 'Ungültige E-Mail-Adresse');
    }
  }

  /// Validiert ein Passwort
  static void validatePassword(String? password, String fieldName) {
    validateNotEmpty(password, fieldName);
    
    final errors = <String>[];
    
    if (password!.length < 8) {
      errors.add('Passwort muss mindestens 8 Zeichen lang sein');
    }
    
    if (!password.contains(RegExp(r'[A-Z]'))) {
      errors.add('Passwort muss mindestens einen Großbuchstaben enthalten');
    }
    
    if (!password.contains(RegExp(r'[a-z]'))) {
      errors.add('Passwort muss mindestens einen Kleinbuchstaben enthalten');
    }
    
    if (!password.contains(RegExp(r'[0-9]'))) {
      errors.add('Passwort muss mindestens eine Zahl enthalten');
    }
    
    if (!password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      errors.add('Passwort muss mindestens ein Sonderzeichen enthalten');
    }
    
    if (errors.isNotEmpty) {
      throw ValidationException.multiple(errors);
    }
  }

  /// Validiert GPS-Koordinaten
  static void validateCoordinates(double? latitude, double? longitude, String fieldName) {
    if (latitude == null || longitude == null) {
      throw ValidationException.field(fieldName, 'GPS-Koordinaten sind erforderlich');
    }
    
    if (latitude < -90 || latitude > 90) {
      throw ValidationException.field(fieldName, 'Breitengrad muss zwischen -90 und 90 liegen');
    }
    
    if (longitude < -180 || longitude > 180) {
      throw ValidationException.field(fieldName, 'Längengrad muss zwischen -180 und 180 liegen');
    }
    
    if (latitude == 0.0 && longitude == 0.0) {
      throw ValidationException.field(fieldName, 'Ungültige GPS-Koordinaten (0,0)');
    }
  }

  /// Validiert einen Zeitstempel
  static void validateTimestamp(DateTime? timestamp, String fieldName) {
    if (timestamp == null) {
      throw ValidationException.field(fieldName, '$fieldName ist erforderlich');
    }
    
    final now = DateTime.now();
    final maxFuture = now.add(const Duration(minutes: 5));
    final maxPast = now.subtract(const Duration(days: 365));
    
    if (timestamp.isAfter(maxFuture)) {
      throw ValidationException.field(fieldName, '$fieldName darf nicht mehr als 5 Minuten in der Zukunft liegen');
    }
    
    if (timestamp.isBefore(maxPast)) {
      throw ValidationException.field(fieldName, '$fieldName darf nicht mehr als 1 Jahr in der Vergangenheit liegen');
    }
  }

  /// Validiert eine Benutzerrolle
  static void validateRole(String? role, String fieldName) {
    validateNotEmpty(role, fieldName);
    
    const validRoles = ['user', 'admin'];
    if (!validRoles.contains(role!.toLowerCase())) {
      throw ValidationException.field(fieldName, 'Ungültige Rolle. Erlaubt: ${validRoles.join(', ')}');
    }
  }

  /// Validiert einen Entry-Type für Zeiterfassung
  static void validateEntryType(String? entryType, String fieldName) {
    validateNotEmpty(entryType, fieldName);
    
    const validTypes = ['start', 'end', 'pause_start', 'pause_end'];
    if (!validTypes.contains(entryType!.toLowerCase())) {
      throw ValidationException.field(fieldName, 'Ungültiger Entry-Type. Erlaubt: ${validTypes.join(', ')}');
    }
  }

  /// Validiert eine UUID
  static void validateUuid(String? uuid, String fieldName) {
    validateNotEmpty(uuid, fieldName);
    
    final uuidRegex = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
    if (!uuidRegex.hasMatch(uuid!)) {
      throw ValidationException.field(fieldName, 'Ungültige UUID-Format');
    }
  }

  /// Validiert einen positiven Integer
  static void validatePositiveInt(int? value, String fieldName) {
    if (value == null) {
      throw ValidationException.field(fieldName, '$fieldName ist erforderlich');
    }
    
    if (value < 0) {
      throw ValidationException.field(fieldName, '$fieldName muss positiv sein');
    }
  }

  /// Validiert einen String mit maximaler Länge
  static void validateMaxLength(String? value, int maxLength, String fieldName) {
    if (value != null && value.length > maxLength) {
      throw ValidationException.field(fieldName, '$fieldName darf maximal $maxLength Zeichen lang sein');
    }
  }

  /// Validiert einen String mit minimaler Länge
  static void validateMinLength(String? value, int minLength, String fieldName) {
    validateNotEmpty(value, fieldName);
    
    if (value!.trim().length < minLength) {
      throw ValidationException.field(fieldName, '$fieldName muss mindestens $minLength Zeichen lang sein');
    }
  }

  /// Validiert dass zwei Passwörter übereinstimmen
  static void validatePasswordMatch(String? password, String? confirmPassword) {
    validateNotEmpty(password, 'Passwort');
    validateNotEmpty(confirmPassword, 'Passwort-Bestätigung');
    
    if (password != confirmPassword) {
      throw ValidationException('Passwörter stimmen nicht überein', errors: ['Die eingegebenen Passwörter sind nicht identisch']);
    }
  }

  /// Validiert eine Liste von Werten
  static void validateList<T>(List<T>? list, String fieldName, {int? minLength, int? maxLength}) {
    if (list == null) {
      throw ValidationException.field(fieldName, '$fieldName ist erforderlich');
    }
    
    if (minLength != null && list.length < minLength) {
      throw ValidationException.field(fieldName, '$fieldName muss mindestens $minLength Elemente enthalten');
    }
    
    if (maxLength != null && list.length > maxLength) {
      throw ValidationException.field(fieldName, '$fieldName darf maximal $maxLength Elemente enthalten');
    }
  }

  /// Validiert einen Enum-Wert
  static void validateEnum<T>(T? value, List<T> validValues, String fieldName) {
    if (value == null) {
      throw ValidationException.field(fieldName, '$fieldName ist erforderlich');
    }
    
    if (!validValues.contains(value)) {
      throw ValidationException.field(fieldName, 'Ungültiger Wert für $fieldName. Erlaubt: ${validValues.join(', ')}');
    }
  }

  /// Sammelt alle Validierungsfehler und wirft eine Exception wenn welche vorhanden sind
  static void validateAll(List<void Function()> validations) {
    final errors = <String>[];
    
    for (final validation in validations) {
      try {
        validation();
      } on ValidationException catch (e) {
        errors.addAll(e.errors);
      }
    }
    
    if (errors.isNotEmpty) {
      throw ValidationException.multiple(errors);
    }
  }
}