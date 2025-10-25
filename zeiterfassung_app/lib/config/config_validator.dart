import 'dart:io';
import 'package:logger/logger.dart';
import 'api_config.dart';
import 'environment_config.dart';

/// Validator für API-Konfiguration
class ConfigValidator {
  static final Logger _logger = Logger();
  
  /// Validiert die gesamte API-Konfiguration
  static Future<bool> validateConfiguration() async {
    try {
      _logger.i('Validiere API-Konfiguration...');
      
      // Base URL validieren
      if (!_validateBaseUrl()) {
        _logger.e('Base URL Validierung fehlgeschlagen');
        return false;
      }
      
      // Timeout-Werte validieren
      if (!_validateTimeouts()) {
        _logger.e('Timeout-Validierung fehlgeschlagen');
        return false;
      }
      
      // Umgebungs-Konfiguration validieren
      if (!_validateEnvironmentConfig()) {
        _logger.e('Umgebungs-Konfiguration Validierung fehlgeschlagen');
        return false;
      }
      
      // Netzwerk-Konnektivität testen (optional)
      if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
        await _testNetworkConnectivity();
      }
      
      _logger.i('API-Konfiguration erfolgreich validiert');
      return true;
    } catch (e) {
      _logger.e('Fehler bei der Konfigurationsvalidierung: $e');
      return false;
    }
  }
  
  /// Validiert die Base URL
  static bool _validateBaseUrl() {
    try {
      final baseUrl = ApiConfig.baseUrl;
      
      if (baseUrl.isEmpty) {
        _logger.e('Base URL ist leer');
        return false;
      }
      
      final uri = Uri.parse(baseUrl);
      
      if (!uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
        _logger.e('Base URL hat kein gültiges Schema: $baseUrl');
        return false;
      }
      
      if (!uri.hasAuthority) {
        _logger.e('Base URL hat keine gültige Authority: $baseUrl');
        return false;
      }
      
      // In Production sollte HTTPS verwendet werden
      if (ApiConfig.isProduction && uri.scheme != 'https') {
        _logger.w('Production sollte HTTPS verwenden: $baseUrl');
      }
      
      _logger.d('Base URL ist gültig: $baseUrl');
      return true;
    } catch (e) {
      _logger.e('Fehler bei Base URL Validierung: $e');
      return false;
    }
  }
  
  /// Validiert Timeout-Konfiguration
  static bool _validateTimeouts() {
    try {
      final connectTimeout = ApiConfig.connectTimeout.inMilliseconds;
      final receiveTimeout = ApiConfig.receiveTimeout.inMilliseconds;
      final sendTimeout = ApiConfig.sendTimeout.inMilliseconds;
      
      if (connectTimeout <= 0 || connectTimeout > 120000) { // Max 2 Minuten
        _logger.e('Connect Timeout ungültig: ${connectTimeout}ms');
        return false;
      }
      
      if (receiveTimeout <= 0 || receiveTimeout > 120000) { // Max 2 Minuten
        _logger.e('Receive Timeout ungültig: ${receiveTimeout}ms');
        return false;
      }
      
      if (sendTimeout <= 0 || sendTimeout > 120000) { // Max 2 Minuten
        _logger.e('Send Timeout ungültig: ${sendTimeout}ms');
        return false;
      }
      
      if (ApiConfig.maxRetries < 0 || ApiConfig.maxRetries > 10) {
        _logger.e('Max Retries ungültig: ${ApiConfig.maxRetries}');
        return false;
      }
      
      _logger.d('Timeout-Konfiguration ist gültig');
      return true;
    } catch (e) {
      _logger.e('Fehler bei Timeout-Validierung: $e');
      return false;
    }
  }
  
  /// Validiert Umgebungs-Konfiguration
  static bool _validateEnvironmentConfig() {
    try {
      // Verwende die neue EnvironmentConfig-Validierung
      if (!EnvironmentConfig.validateCurrentConfig()) {
        _logger.e('Neue Umgebungs-Konfiguration ist ungültig');
        return false;
      }
      
      final config = EnvironmentConfig.apiConfig;
      
      // Log Level validieren
      final validLogLevels = ['debug', 'info', 'warning', 'error'];
      if (!validLogLevels.contains(config.logLevel)) {
        _logger.e('Ungültiger Log Level: ${config.logLevel}');
        return false;
      }
      
      // Zusätzliche Validierungen für spezielle Umgebungen
      if (EnvironmentConfig.isProduction) {
        if (config.enableNetworkLogging) {
          _logger.w('Network Logging sollte in Production deaktiviert sein');
        }
        
        if (config.allowSelfSignedCertificates) {
          _logger.e('Self-signed Certificates sind in Production nicht erlaubt');
          return false;
        }
      }
      
      _logger.d('Umgebungs-Konfiguration ist gültig');
      return true;
    } catch (e) {
      _logger.e('Fehler bei Umgebungs-Konfiguration Validierung: $e');
      return false;
    }
  }
  
  /// Testet die Netzwerk-Konnektivität zur API
  static Future<void> _testNetworkConnectivity() async {
    try {
      _logger.d('Teste Netzwerk-Konnektivität...');
      
      final uri = Uri.parse(ApiConfig.baseUrl);
      final socket = await Socket.connect(
        uri.host,
        uri.port,
        timeout: const Duration(seconds: 5),
      );
      
      socket.destroy();
      _logger.d('Netzwerk-Konnektivität erfolgreich getestet');
    } catch (e) {
      _logger.w('Netzwerk-Konnektivitätstest fehlgeschlagen: $e');
      // Nicht als Fehler behandeln, da die App auch offline funktionieren sollte
    }
  }
  
  /// Validiert einen spezifischen Endpoint
  static bool validateEndpoint(String endpoint) {
    try {
      if (endpoint.isEmpty) {
        _logger.e('Endpoint ist leer');
        return false;
      }
      
      final fullUrl = ApiConfig.getEndpointUrl(endpoint);
      final uri = Uri.parse(fullUrl);
      
      if (!uri.hasScheme || !uri.hasAuthority) {
        _logger.e('Ungültiger Endpoint: $fullUrl');
        return false;
      }
      
      return true;
    } catch (e) {
      _logger.e('Fehler bei Endpoint-Validierung: $e');
      return false;
    }
  }
  
  /// Gibt Konfigurationsinformationen für Debugging aus
  static void printConfigurationInfo() {
    // Verwende die neue EnvironmentConfig für detaillierte Ausgabe
    EnvironmentConfig.printConfigurationInfo();
  }
}