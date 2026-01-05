/// Exception für API-Fehler
/// 
/// Strukturierte Exception-Klasse für REST-API-Fehlerbehandlung
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final ApiErrorType errorType;
  final Map<String, List<String>>? validationErrors;
  final dynamic originalError;

  ApiException({
    required this.message,
    this.statusCode,
    required this.errorType,
    this.validationErrors,
    this.originalError,
  });

  /// Prüft ob es sich um einen Authentifizierungsfehler handelt
  bool get isAuthenticationError => errorType == ApiErrorType.authenticationError;

  /// Prüft ob es sich um einen Autorisierungsfehler handelt
  bool get isAuthorizationError => errorType == ApiErrorType.authorizationError;

  /// Prüft ob es sich um einen Validierungsfehler handelt
  bool get isValidationError => errorType == ApiErrorType.validationError;

  /// Prüft ob es sich um einen Netzwerkfehler handelt
  bool get isNetworkError => errorType == ApiErrorType.networkError;

  /// Prüft ob es sich um einen Server-Fehler handelt
  bool get isServerError => errorType == ApiErrorType.serverError;

  /// Prüft ob es sich um einen Authentifizierungsfehler handelt (Alias)
  bool get isAuthError => errorType == ApiErrorType.authenticationError;

  /// Gibt eine benutzerfreundliche Fehlermeldung zurück
  String get userFriendlyMessage {
    switch (errorType) {
      case ApiErrorType.networkError:
        return 'Keine Internetverbindung - bitte Verbindung prüfen';
      case ApiErrorType.serverUnavailable:
        return 'Service temporär nicht verfügbar - bitte später versuchen';
      case ApiErrorType.authenticationError:
        return 'Anmeldung fehlgeschlagen - bitte Zugangsdaten prüfen';
      case ApiErrorType.authorizationError:
        return 'Keine Berechtigung für diese Aktion';
      case ApiErrorType.validationError:
        return validationErrors?.isNotEmpty == true 
            ? 'Eingaben sind ungültig - bitte korrigieren'
            : message;
      case ApiErrorType.notFoundError:
        return message.isNotEmpty ? message : 'Angeforderte Daten nicht gefunden';
      case ApiErrorType.conflictError:
        // Bei Konflikten die Server-Nachricht verwenden (z.B. "Benutzer existiert bereits")
        return message.isNotEmpty ? message : 'Daten bereits vorhanden oder in Verwendung';
      case ApiErrorType.serverError:
        return 'Server-Fehler - bitte später versuchen';
      case ApiErrorType.parseError:
        return 'Daten konnten nicht verarbeitet werden';
      case ApiErrorType.cancelled:
        return 'Vorgang wurde abgebrochen';
      case ApiErrorType.unknown:
        return message;
    }
  }

  /// Gibt alle Validierungsfehler als flache Liste zurück
  List<String> get allValidationErrors {
    if (validationErrors == null) return [];
    
    final errors = <String>[];
    validationErrors!.forEach((field, messages) {
      errors.addAll(messages);
    });
    return errors;
  }

  @override
  String toString() {
    final buffer = StringBuffer('ApiException: $message');
    
    if (statusCode != null) {
      buffer.write(' (HTTP $statusCode)');
    }
    
    if (validationErrors != null && validationErrors!.isNotEmpty) {
      buffer.write(' - Validierungsfehler: ${allValidationErrors.join(', ')}');
    }
    
    return buffer.toString();
  }
}

/// Typen von API-Fehlern
enum ApiErrorType {
  /// Authentifizierungsfehler (401)
  authenticationError,
  
  /// Autorisierungsfehler (403)
  authorizationError,
  
  /// Validierungsfehler (400, 422)
  validationError,
  
  /// Ressource nicht gefunden (404)
  notFoundError,
  
  /// Konflikt (409)
  conflictError,
  
  /// Netzwerkfehler (Verbindungsprobleme)
  networkError,
  
  /// Server-Fehler (5xx)
  serverError,
  
  /// Server nicht verfügbar (502, 503, 504)
  serverUnavailable,
  
  /// Parsing-Fehler (ungültige JSON-Response)
  parseError,
  
  /// Request wurde abgebrochen
  cancelled,
  
  /// Unbekannter Fehler
  unknown,
}