class AppConfig {
  // Legacy-Konfiguration - wird durch neue ServiceLocator-Architektur ersetzt
  
  // Debug Mode
  static const bool isDebugMode = bool.fromEnvironment(
    'DEBUG_MODE',
    defaultValue: true,
  );
  
  // App-Metadaten
  static const String appName = 'Zeiterfassung';
  static const String appVersion = '2.0.0';
  
  // Neue Konfiguration erfolgt über:
  // - EnvironmentConfig für API-URLs
  // - ServiceLocator für Service-Management
  // - TokenManager für Authentifizierung
}
