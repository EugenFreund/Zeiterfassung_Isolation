import 'environment_config.dart';

/// API-Konfiguration für verschiedene Umgebungen
/// Verwendet die neue EnvironmentConfig für erweiterte Umgebungsunterstützung
class ApiConfig {
  // API Version
  static const String apiVersion = 'v1';
  
  /// Gibt die Base-URL basierend auf der aktuellen Umgebung zurück
  static String get baseUrl => EnvironmentConfig.apiConfig.baseUrl;
  
  /// Timeout und Retry-Konfiguration basierend auf der Umgebung
  static Duration get connectTimeout => EnvironmentConfig.apiConfig.connectTimeout;
  static Duration get receiveTimeout => EnvironmentConfig.apiConfig.receiveTimeout;
  static Duration get sendTimeout => EnvironmentConfig.apiConfig.sendTimeout;
  static int get maxRetries => EnvironmentConfig.apiConfig.maxRetries;
  static Duration get retryDelay => EnvironmentConfig.apiConfig.retryDelay;
  
  /// Gibt die vollständige URL für einen Endpoint zurück
  static String getEndpointUrl(String endpoint) {
    // Stelle sicher, dass der Endpoint mit einem Slash beginnt
    if (!endpoint.startsWith('/')) {
      endpoint = '/$endpoint';
    }
    return '$baseUrl$endpoint';
  }
  
  /// Prüft ob die aktuelle Umgebung Development ist
  static bool get isDevelopment => EnvironmentConfig.isDevelopment;
  
  /// Prüft ob die aktuelle Umgebung Staging ist
  static bool get isStaging => EnvironmentConfig.isStaging;
  
  /// Prüft ob die aktuelle Umgebung Production ist
  static bool get isProduction => EnvironmentConfig.isProduction;
}

/// API-Endpoints für verschiedene Services
class ApiEndpoints {
  // Authentication Endpoints
  static const String login = '/auth/login';
  static const String verify = '/auth/verify';
  static const String setPassword = '/auth/set-password';
  static const String refreshToken = '/auth/refresh';
  
  // Time Entry Endpoints
  static const String timeEntries = '/timeentries';
  static const String lastTimeEntry = '/timeentries/last';
  static const String timeEntryStatistics = '/timeentries/statistics';
  
  // Admin Endpoints
  static const String adminUsers = '/admin/users';
  static const String adminDashboard = '/admin/dashboard';
  
  /// Gibt die vollständige URL für einen Admin-User-Endpoint zurück
  static String adminUserById(String userId) => '/admin/users/$userId';
  
  /// Gibt die vollständige URL für Password-Reset zurück
  static String adminResetPassword(String userId) => '/admin/users/$userId/reset-password';
  
  /// Gibt die vollständige URL für User-Delete (Soft-Delete) zurück
  static String adminDeleteUser(String userId) => '/admin/users/$userId';
  
  /// Gibt die vollständige URL für einen spezifischen TimeEntry zurück
  static String timeEntryById(String entryId) => '/timeentries/$entryId';
}

/// HTTP-Header-Konfiguration
class ApiHeaders {
  static const String contentType = 'Content-Type';
  static const String accept = 'Accept';
  static const String authorization = 'Authorization';
  static const String userAgent = 'User-Agent';
  
  static const String applicationJson = 'application/json';
  static const String bearerPrefix = 'Bearer ';
  
  /// Standard-Headers für alle API-Requests
  static Map<String, String> get defaultHeaders => {
    contentType: applicationJson,
    accept: applicationJson,
    userAgent: 'ZeiterfassungApp/1.0.0',
  };
  
  /// Erstellt Authorization-Header mit Bearer-Token
  static Map<String, String> authorizationHeader(String token) => {
    authorization: '$bearerPrefix$token',
  };
}

/// HTTP-Status-Codes für API-Responses
class ApiStatusCodes {
  static const int ok = 200;
  static const int created = 201;
  static const int noContent = 204;
  static const int badRequest = 400;
  static const int unauthorized = 401;
  static const int forbidden = 403;
  static const int notFound = 404;
  static const int conflict = 409;
  static const int unprocessableEntity = 422;
  static const int internalServerError = 500;
  static const int badGateway = 502;
  static const int serviceUnavailable = 503;
  static const int gatewayTimeout = 504;
}

/// Legacy-Kompatibilität für bestehende EnvironmentConfig-Verwendung
/// DEPRECATED: Verwende stattdessen die neue EnvironmentConfig aus environment_config.dart
@Deprecated('Verwende EnvironmentConfig aus environment_config.dart')
class LegacyEnvironmentConfig {
  /// Lädt die Konfiguration basierend auf der aktuellen Umgebung
  static Map<String, dynamic> get currentConfig {
    final envConfig = EnvironmentConfig.apiConfig;
    return {
      'apiBaseUrl': envConfig.baseUrl,
      'enableLogging': envConfig.enableLogging,
      'logLevel': envConfig.logLevel,
      'enableNetworkLogging': envConfig.enableNetworkLogging,
      'enableErrorReporting': envConfig.enableErrorReporting,
      'apiTimeout': envConfig.connectTimeoutSeconds * 1000,
    };
  }
  
  /// Hilfsmethoden für Konfigurationswerte (Legacy-Kompatibilität)
  static bool get enableLogging => EnvironmentConfig.apiConfig.enableLogging;
  static String get logLevel => EnvironmentConfig.apiConfig.logLevel;
  static bool get enableNetworkLogging => EnvironmentConfig.apiConfig.enableNetworkLogging;
  static bool get enableErrorReporting => EnvironmentConfig.apiConfig.enableErrorReporting;
  static int get apiTimeout => EnvironmentConfig.apiConfig.connectTimeoutSeconds * 1000;
}