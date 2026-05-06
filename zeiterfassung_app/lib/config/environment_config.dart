import 'package:flutter/foundation.dart';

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
        return 'http://10.0.2.2:5000'; // Android Emulator -> Host System (use with adb reverse)
      case Environment.staging:
        return 'https://zeiterfassung-api-staging.azurecontainerapps.io';
      case Environment.production:
        return 'https://zeiterfassung-api.azurecontainerapps.io'; // Azure Container Apps URL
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
  static bool get enablePerformanceMonitoring =>
      current != Environment.production;

  /// Environment-Checks
  static bool get isDevelopment => current == Environment.development;
  static bool get isStaging => current == Environment.staging;
  static bool get isProduction => current == Environment.production;

  /// Current Environment String
  static String get currentEnvironment => current.name;

  /// API Configuration Object
  static ApiConfigData get apiConfig => ApiConfigData(
    baseUrl: fullApiUrl,
    connectTimeout: requestTimeout,
    receiveTimeout: requestTimeout,
    sendTimeout: requestTimeout,
    maxRetries: 3,
    retryDelay: const Duration(seconds: 1),
    enableLogging: isDebugMode,
    enableNetworkLogging: isDebugMode,
    enableErrorReporting: !isDebugMode,
    logLevel: logLevel.name,
    connectTimeoutSeconds: requestTimeout.inSeconds,
    receiveTimeoutSeconds: requestTimeout.inSeconds,
    sendTimeoutSeconds: requestTimeout.inSeconds,
    retryDelaySeconds: 1,
    enableSslPinning: isProduction,
    allowSelfSignedCertificates: !validateSslCertificates,
  );

  /// Configuration Validation
  static bool validateCurrentConfig() {
    try {
      final config = apiConfig;
      return config.baseUrl.isNotEmpty &&
          config.connectTimeout.inMilliseconds > 0;
    } catch (e) {
      return false;
    }
  }

  /// Print Configuration Info
  static void printConfigurationInfo() {
    if (!isDebugMode) return;

    debugPrint('=== Environment Configuration ===');
    debugPrint('Environment: ${current.name}');
    debugPrint('API URL: $fullApiUrl');
    debugPrint('Debug Mode: $isDebugMode');
    debugPrint('SSL Validation: $validateSslCertificates');
    debugPrint('Timeout: ${requestTimeout.inSeconds}s');
    debugPrint('================================');
  }
}

/// API Configuration Data Class
class ApiConfigData {
  final String baseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;
  final int maxRetries;
  final Duration retryDelay;
  final bool enableLogging;
  final bool enableNetworkLogging;
  final bool enableErrorReporting;
  final String logLevel;
  final int connectTimeoutSeconds;
  final int receiveTimeoutSeconds;
  final int sendTimeoutSeconds;
  final int retryDelaySeconds;
  final bool enableSslPinning;
  final bool allowSelfSignedCertificates;

  const ApiConfigData({
    required this.baseUrl,
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.sendTimeout,
    required this.maxRetries,
    required this.retryDelay,
    required this.enableLogging,
    required this.enableNetworkLogging,
    required this.enableErrorReporting,
    required this.logLevel,
    required this.connectTimeoutSeconds,
    required this.receiveTimeoutSeconds,
    required this.sendTimeoutSeconds,
    required this.retryDelaySeconds,
    required this.enableSslPinning,
    required this.allowSelfSignedCertificates,
  });
}

/// Verfügbare Umgebungen
enum Environment { development, staging, production }

/// Logging-Level
enum LogLevel { debug, info, warning, error }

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
