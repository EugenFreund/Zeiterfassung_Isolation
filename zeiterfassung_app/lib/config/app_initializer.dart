import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'service_locator.dart';
import 'config_validator.dart';
import '../services/token_manager.dart';
import '../services/api_client.dart';

/// App-Initializer für die neue ServiceLocator-basierte Architektur
/// Wird schrittweise in den kommenden Tasks integriert
class AppInitializer {
  static final Logger _logger = Logger();
  static bool _isInitialized = false;

  /// Initialisiert die neue ServiceLocator-basierte Architektur
  /// Diese Methode wird parallel zur bestehenden Architektur laufen
  static Future<void> initializeNewArchitecture() async {
    if (_isInitialized) {
      _logger.w('Neue Architektur ist bereits initialisiert');
      return;
    }

    try {
      _logger.i('Initialisiere neue ServiceLocator-basierte Architektur...');

      // Flutter Framework initialisieren
      WidgetsFlutterBinding.ensureInitialized();

      // ServiceLocator setup
      await ServiceLocator.setup();

      // Konfiguration validieren
      final isValid = await ConfigValidator.validateConfiguration();
      if (!isValid) {
        _logger.w('Konfigurationsvalidierung fehlgeschlagen - App läuft trotzdem weiter');
      }

      _isInitialized = true;
      _logger.i('Neue Architektur erfolgreich initialisiert');

      // Debug-Informationen ausgeben
      if (ServiceLocator.instance.isRegistered<Logger>()) {
        ServiceLocator.printRegisteredServices();
      }

    } catch (e) {
      _logger.e('Fehler beim Initialisieren der neuen Architektur: $e');
      // Nicht rethrow - die bestehende App soll weiterhin funktionieren
    }
  }

  /// Prüft ob die neue Architektur initialisiert ist
  static bool get isInitialized => _isInitialized;

  /// Cleanup für die neue Architektur
  static Future<void> dispose() async {
    if (!_isInitialized) return;

    try {
      _logger.i('Beende neue Architektur...');
      await ServiceLocator.reset();
      _isInitialized = false;
      _logger.i('Neue Architektur erfolgreich beendet');
    } catch (e) {
      _logger.e('Fehler beim Beenden der neuen Architektur: $e');
    }
  }

  /// Hilfsmethode für Migration - prüft ob neue Services verfügbar sind
  static bool areNewServicesAvailable() {
    if (!_isInitialized) return false;

    try {
      return ServiceLocator.isRegistered<Logger>() &&
             ServiceLocator.isRegistered<TokenManager>() &&
             ServiceLocator.isRegistered<ApiClient>();
    } catch (e) {
      _logger.e('Fehler beim Prüfen der Service-Verfügbarkeit: $e');
      return false;
    }
  }

  /// Gibt Debug-Informationen über die Initialisierung aus
  static void printInitializationStatus() {
    _logger.i('=== App Initialization Status ===');
    _logger.i('Neue Architektur initialisiert: $_isInitialized');
    _logger.i('Services verfügbar: ${areNewServicesAvailable()}');
    _logger.i('================================');
  }
}

/// Extension für einfacheren Zugriff auf neue Services
/// Wird in späteren Tasks verwendet
extension NewArchitectureExtension on BuildContext {
  /// Prüft ob neue Services verfügbar sind
  bool get hasNewServices => AppInitializer.areNewServicesAvailable();
  
  /// Gibt einen Service aus der neuen Architektur zurück (falls verfügbar)
  T? tryGetNewService<T extends Object>() {
    if (!hasNewServices) return null;
    
    try {
      return ServiceLocator.get<T>();
    } catch (e) {
      Logger().w('Service $T nicht verfügbar: $e');
      return null;
    }
  }
}