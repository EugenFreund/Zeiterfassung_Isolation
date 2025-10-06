class AppConfig {
  // Webhook URL für Backend
  static const String webhookUrl = String.fromEnvironment(
    'WEBHOOK_URL',
    defaultValue: 'https://dynun8n.kozow.com/webhook-test/zeiterfassung',
  );

  // API Key für Webhook-Authentifizierung
  // WICHTIG: Niemals den echten Key hier eintragen!
  // Verwende stattdessen: flutter run --dart-define=API_KEY=dein-key
  static const String apiKey = String.fromEnvironment(
    'API_KEY',
    defaultValue: 'PLACEHOLDER_KEY_NOT_FOR_PRODUCTION',
  );

  // Mitarbeiter ID
  static const String mitarbeiterId = String.fromEnvironment(
    'MITARBEITER_ID',
    defaultValue: 'DEMO_USER',
  );

  // Debug Mode
  static const bool isDebugMode = bool.fromEnvironment(
    'DEBUG_MODE',
    defaultValue: true,
  );
}
