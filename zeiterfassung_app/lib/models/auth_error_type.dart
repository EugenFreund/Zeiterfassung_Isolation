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
  
  /// Passwort zu schwach
  weakPassword,
  
  /// Passwörter stimmen nicht überein
  passwordMismatch,
  
  /// Unbekannter Fehler
  unknown,
}
