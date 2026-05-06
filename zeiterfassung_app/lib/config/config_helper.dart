import 'package:logger/logger.dart';
import 'app_logger.dart';
import 'environment_config.dart';

/// Helper-Klasse für Konfigurationsmanagement mit Environment-Variable-Unterstützung
class ConfigHelper {
  static final Logger _logger = AppLogger.create();

  /// Lädt die API-Base-URL mit Environment-Variable-Override
  static String getApiBaseUrl() {
    // Prüfe Environment-Variable zuerst
    const envBaseUrl = String.fromEnvironment('API_BASE_URL');
    if (envBaseUrl.isNotEmpty) {
      _logger.i('Verwende API Base URL aus Environment-Variable: $envBaseUrl');
      return envBaseUrl;
    }

    // Fallback auf Umgebungskonfiguration
    return EnvironmentConfig.apiConfig.baseUrl;
  }

  /// Lädt die JWT-Konfiguration mit Environment-Variable-Override
  static JwtConfig getJwtConfig() {
    const jwtSecret = String.fromEnvironment('JWT_SECRET');
    const jwtIssuer = String.fromEnvironment(
      'JWT_ISSUER',
      defaultValue: 'ZeiterfassungApi',
    );
    const jwtAudience = String.fromEnvironment(
      'JWT_AUDIENCE',
      defaultValue: 'ZeiterfassungApp',
    );

    return JwtConfig(
      secret: jwtSecret,
      issuer: jwtIssuer,
      audience: jwtAudience,
    );
  }

  /// Lädt die Logging-Konfiguration mit Environment-Variable-Override
  static LoggingConfig getLoggingConfig() {
    const enableLogging = bool.fromEnvironment('ENABLE_LOGGING');
    const logLevel = String.fromEnvironment('LOG_LEVEL');
    const enableNetworkLogging = bool.fromEnvironment('ENABLE_NETWORK_LOGGING');

    final envConfig = EnvironmentConfig.apiConfig;

    return LoggingConfig(
      enableLogging: enableLogging || envConfig.enableLogging,
      logLevel: logLevel.isNotEmpty ? logLevel : envConfig.logLevel,
      enableNetworkLogging:
          enableNetworkLogging || envConfig.enableNetworkLogging,
    );
  }

  /// Lädt die Timeout-Konfiguration mit Environment-Variable-Override
  static TimeoutConfig getTimeoutConfig() {
    const connectTimeoutEnv = int.fromEnvironment('CONNECT_TIMEOUT_SECONDS');
    const receiveTimeoutEnv = int.fromEnvironment('RECEIVE_TIMEOUT_SECONDS');
    const sendTimeoutEnv = int.fromEnvironment('SEND_TIMEOUT_SECONDS');
    const maxRetriesEnv = int.fromEnvironment('MAX_RETRIES');

    final envConfig = EnvironmentConfig.apiConfig;

    return TimeoutConfig(
      connectTimeoutSeconds: connectTimeoutEnv > 0
          ? connectTimeoutEnv
          : envConfig.connectTimeoutSeconds,
      receiveTimeoutSeconds: receiveTimeoutEnv > 0
          ? receiveTimeoutEnv
          : envConfig.receiveTimeoutSeconds,
      sendTimeoutSeconds: sendTimeoutEnv > 0
          ? sendTimeoutEnv
          : envConfig.sendTimeoutSeconds,
      maxRetries: maxRetriesEnv > 0 ? maxRetriesEnv : envConfig.maxRetries,
      retryDelaySeconds: envConfig.retryDelaySeconds,
    );
  }

  /// Lädt die SSL-Konfiguration mit Environment-Variable-Override
  static SslConfig getSslConfig() {
    const enableSslPinning = bool.fromEnvironment('ENABLE_SSL_PINNING');
    const allowSelfSigned = bool.fromEnvironment('ALLOW_SELF_SIGNED_CERTS');

    final envConfig = EnvironmentConfig.apiConfig;

    return SslConfig(
      enableSslPinning: enableSslPinning || envConfig.enableSslPinning,
      allowSelfSignedCertificates:
          allowSelfSigned || envConfig.allowSelfSignedCertificates,
    );
  }

  /// Erstellt eine vollständige App-Konfiguration
  static AppConfig createAppConfig() {
    return AppConfig(
      apiBaseUrl: getApiBaseUrl(),
      jwtConfig: getJwtConfig(),
      loggingConfig: getLoggingConfig(),
      timeoutConfig: getTimeoutConfig(),
      sslConfig: getSslConfig(),
      environment: EnvironmentConfig.currentEnvironment,
    );
  }

  /// Validiert alle Konfigurationswerte
  static bool validateAllConfigs() {
    try {
      final appConfig = createAppConfig();

      // API Base URL validieren
      final uri = Uri.tryParse(appConfig.apiBaseUrl);
      if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
        _logger.e('Ungültige API Base URL: ${appConfig.apiBaseUrl}');
        return false;
      }

      // HTTPS in Production erzwingen
      if (EnvironmentConfig.isProduction && uri.scheme != 'https') {
        _logger.e('Production muss HTTPS verwenden: ${appConfig.apiBaseUrl}');
        return false;
      }

      // Timeout-Werte validieren
      final timeoutConfig = appConfig.timeoutConfig;
      if (timeoutConfig.connectTimeoutSeconds <= 0 ||
          timeoutConfig.connectTimeoutSeconds > 120) {
        _logger.e(
          'Ungültiger Connect Timeout: ${timeoutConfig.connectTimeoutSeconds}s',
        );
        return false;
      }

      if (timeoutConfig.maxRetries < 0 || timeoutConfig.maxRetries > 10) {
        _logger.e('Ungültige Max Retries: ${timeoutConfig.maxRetries}');
        return false;
      }

      // SSL-Konfiguration in Production validieren
      if (EnvironmentConfig.isProduction &&
          appConfig.sslConfig.allowSelfSignedCertificates) {
        _logger.e('Self-signed Certificates sind in Production nicht erlaubt');
        return false;
      }

      _logger.d('Alle Konfigurationen sind gültig');
      return true;
    } catch (e) {
      _logger.e('Fehler bei der Konfigurationsvalidierung: $e');
      return false;
    }
  }

  /// Gibt alle Konfigurationswerte für Debugging aus
  static void printAllConfigs() {
    if (EnvironmentConfig.isProduction) return;

    final appConfig = createAppConfig();

    _logger.i('=== Vollständige App-Konfiguration ===');
    _logger.i('Umgebung: ${appConfig.environment}');
    _logger.i('API Base URL: ${appConfig.apiBaseUrl}');
    _logger.i('JWT Issuer: ${appConfig.jwtConfig.issuer}');
    _logger.i('JWT Audience: ${appConfig.jwtConfig.audience}');
    _logger.i('Logging aktiviert: ${appConfig.loggingConfig.enableLogging}');
    _logger.i('Log Level: ${appConfig.loggingConfig.logLevel}');
    _logger.i(
      'Network Logging: ${appConfig.loggingConfig.enableNetworkLogging}',
    );
    _logger.i(
      'Connect Timeout: ${appConfig.timeoutConfig.connectTimeoutSeconds}s',
    );
    _logger.i('Max Retries: ${appConfig.timeoutConfig.maxRetries}');
    _logger.i('SSL Pinning: ${appConfig.sslConfig.enableSslPinning}');
    _logger.i(
      'Self-signed Certs: ${appConfig.sslConfig.allowSelfSignedCertificates}',
    );
    _logger.i('=====================================');
  }

  /// Erstellt Environment-Variable-Dokumentation
  static String getEnvironmentVariableDocumentation() {
    return '''
# Environment Variables für Zeiterfassung Flutter App

## API-Konfiguration
- `API_BASE_URL`: Base URL für die ASP.NET API (z.B. https://api.zeiterfassung.com/api/v1)
- `FLUTTER_ENV`: Umgebung (development, staging, production)

## JWT-Konfiguration
- `JWT_SECRET`: JWT Secret Key (nur für Validierung, nicht für Signierung)
- `JWT_ISSUER`: JWT Issuer (Standard: ZeiterfassungApi)
- `JWT_AUDIENCE`: JWT Audience (Standard: ZeiterfassungApp)

## Logging-Konfiguration
- `ENABLE_LOGGING`: Aktiviert/deaktiviert Logging (true/false)
- `LOG_LEVEL`: Log Level (debug, info, warning, error)
- `ENABLE_NETWORK_LOGGING`: Aktiviert/deaktiviert Network Logging (true/false)

## Timeout-Konfiguration
- `CONNECT_TIMEOUT_SECONDS`: Connect Timeout in Sekunden (Standard: 30)
- `RECEIVE_TIMEOUT_SECONDS`: Receive Timeout in Sekunden (Standard: 30)
- `SEND_TIMEOUT_SECONDS`: Send Timeout in Sekunden (Standard: 30)
- `MAX_RETRIES`: Maximale Anzahl Wiederholungen (Standard: 3)

## SSL-Konfiguration
- `ENABLE_SSL_PINNING`: Aktiviert SSL Certificate Pinning (true/false)
- `ALLOW_SELF_SIGNED_CERTS`: Erlaubt selbstsignierte Zertifikate (true/false)

## Beispiel für Development:
```bash
flutter run --dart-define=API_BASE_URL=https://localhost:7001/api/v1 \\
           --dart-define=FLUTTER_ENV=development \\
           --dart-define=ENABLE_LOGGING=true \\
           --dart-define=LOG_LEVEL=debug
```

## Beispiel für Production:
```bash
flutter build apk --dart-define=API_BASE_URL=https://api.zeiterfassung.com/api/v1 \\
                  --dart-define=FLUTTER_ENV=production \\
                  --dart-define=ENABLE_LOGGING=false \\
                  --dart-define=LOG_LEVEL=error
```
''';
  }
}

/// Konfigurationsklasse für JWT-Einstellungen
class JwtConfig {
  final String secret;
  final String issuer;
  final String audience;

  const JwtConfig({
    required this.secret,
    required this.issuer,
    required this.audience,
  });
}

/// Konfigurationsklasse für Logging-Einstellungen
class LoggingConfig {
  final bool enableLogging;
  final String logLevel;
  final bool enableNetworkLogging;

  const LoggingConfig({
    required this.enableLogging,
    required this.logLevel,
    required this.enableNetworkLogging,
  });
}

/// Konfigurationsklasse für Timeout-Einstellungen
class TimeoutConfig {
  final int connectTimeoutSeconds;
  final int receiveTimeoutSeconds;
  final int sendTimeoutSeconds;
  final int maxRetries;
  final int retryDelaySeconds;

  const TimeoutConfig({
    required this.connectTimeoutSeconds,
    required this.receiveTimeoutSeconds,
    required this.sendTimeoutSeconds,
    required this.maxRetries,
    required this.retryDelaySeconds,
  });

  Duration get connectTimeout => Duration(seconds: connectTimeoutSeconds);
  Duration get receiveTimeout => Duration(seconds: receiveTimeoutSeconds);
  Duration get sendTimeout => Duration(seconds: sendTimeoutSeconds);
  Duration get retryDelay => Duration(seconds: retryDelaySeconds);
}

/// Konfigurationsklasse für SSL-Einstellungen
class SslConfig {
  final bool enableSslPinning;
  final bool allowSelfSignedCertificates;

  const SslConfig({
    required this.enableSslPinning,
    required this.allowSelfSignedCertificates,
  });
}

/// Hauptkonfigurationsklasse für die gesamte App
class AppConfig {
  final String apiBaseUrl;
  final JwtConfig jwtConfig;
  final LoggingConfig loggingConfig;
  final TimeoutConfig timeoutConfig;
  final SslConfig sslConfig;
  final String environment;

  const AppConfig({
    required this.apiBaseUrl,
    required this.jwtConfig,
    required this.loggingConfig,
    required this.timeoutConfig,
    required this.sslConfig,
    required this.environment,
  });
}
