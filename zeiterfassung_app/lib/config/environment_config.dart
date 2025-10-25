/// Environment-spezifische Konfiguration für verschiedene Deployment-Umgebungen
/// 
/// Ermöglicht einfaches Wechseln zwischen lokaler Entwicklung, Staging und Production
class EnvironmentConfig {
  static const String _currentEnvironment = String.fromEnvironment(
    'ENVIRONMENT',
    defaultValue: 'development',
  );

  /// Aktuelle Umgebung
  static Environment get current {
    switch (_currentEnvironment.toLowerCase()) {
      case 'production':
        return Environment.production;
      case 'staging':
        return Environment.staging;
      case 'development':
      default:
        return Environment.development;
    }
  }

  /// API-Basis-URL für die aktuelle Umgebung
  static String get apiBaseUrl {
    switch (current) {
      case Environment.development:
        return 'http://localhost:5000'; // Lokale ASP.NET API
      case Environment.staging:
        return 'https://staging-api.zeiterfassung.com';
      case Environment.production:
        return 'https://api.zeiterfassung.com';
    }
  }

  /// WebSocket-URL für Real-time Features (falls benötigt)
  static String get websocketUrl {
    switch (current) {
      case Environment.development:
        return 'ws://localhost:5000/hub';
      case Environment.staging:
        return 'wss://staging-api.zeiterfassung.com/hub';
      case Environment.production:
        return 'wss://api.zeiterfassung.com/hub';
    }
  }

  /// Timeout-Konfiguration je nach Umgebung
  static Duration get requestTimeout {
    switch (current) {
      case Environment.development:
        return const Duration(seconds: 30); // Längere Timeouts für Debugging
      case Environment.staging:
        return const Duration(seconds: 15);
      case Environment.production:
        return const Duration(seconds: 10);
    }
  }

  /// Debug-Modus aktiviert?
  static bool get isDebugMode {
    return current == Environment.development;
  }

  /// Logging-Level
  static LogLevel get logLevel {
    switch (current) {
      case Environment.development:
        return LogLevel.debug;
      case Environment.staging:
        return LogLevel.info;
      case Environment.production:
        return LogLevel.warning;
    }
  }

  /// SSL-Zertifikat-Validierung (für lokale Tests deaktivieren)
  static bool get validateSslCertificates {
    return current != Environment.development;
  }

  /// API-Versionierung
  static String get apiVersion => 'v1';

  /// Vollständige API-URL mit Version
  static String get fullApiUrl => '$apiBaseUrl/api/$apiVersion';

  /// Konfiguration für HTTP-Client
  static Map<String, dynamic> get httpClientConfig {
    return {
      'baseUrl': fullApiUrl,
      'timeout': requestTimeout.inMilliseconds,
      'validateSsl': validateSslCertificates,
      'enableLogging': isDebugMode,
      'logLevel': logLevel.name,
    };
  }

  /// Development-spezifische Features
  static bool get enableMockData => current == Environment.development;
  static bool get enableApiLogging => current == Environment.development;
  static bool get enablePerformanceMonitoring => current != Environment.production;
}

/// Verfügbare Umgebungen
enum Environment {
  development,
  staging,
  production,
}

/// Logging-Level
enum LogLevel {
  debug,
  info,
  warning,
  error,
}

/// Extension für Environment-Enum
extension EnvironmentExtension on Environment {
  String get name {
    switch (this) {
      case Environment.development:
        return 'Development';
      case Environment.staging:
        return 'Staging';
      case Environment.production:
        return 'Production';
    }
  }

  bool get isDevelopment => this == Environment.development;
  bool get isStaging => this == Environment.staging;
  bool get isProduction => this == Environment.production;
}