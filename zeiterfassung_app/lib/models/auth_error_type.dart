/// Enum für verschiedene Authentifizierungs-Fehlertypen
enum AuthErrorType {
  /// Keine Internetverbindung
  networkError,
  
  /// Backend-Fehler (5xx)
  serverError,
  
  /// Falsche Credentials
  invalidCredentials,
  
  /// Benutzer existiert nicht
  userNotFound,
  
  /// Benutzer existiert bereits
  userAlreadyExists,
  
  /// Passwort zu schwach
  weakPassword,
  
  /// Passwörter stimmen nicht überein
  passwordMismatch,
  
  /// Unzureichende Berechtigungen
  insufficientPermissions,
  
  /// Validierungsfehler
  validationError,
  
  /// Zeitüberschreitung
  timeoutError,
  
  /// Unbekannter Fehler
  unknown,
  
  /// Alias für unknown (für Kompatibilität)
  unknownError,
}
