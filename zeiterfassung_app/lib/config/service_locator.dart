import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';
import 'app_logger.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/token_manager.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/time_entry_service.dart';
import '../services/admin_service.dart';
import '../services/profile_service.dart';
import '../services/secure_storage_service.dart';
import 'config_validator.dart';
import 'config_helper.dart';
import 'environment_config.dart';

/// Service Locator für Dependency Injection
/// Verwendet das Singleton-Pattern für geteilte Services
class ServiceLocator {
  static final GetIt _getIt = GetIt.instance;
  static bool _isInitialized = false;
  static final Logger _logger = AppLogger.create();

  /// Gibt die GetIt-Instanz zurück
  static GetIt get instance => _getIt;

  /// Initialisiert alle Services und Dependencies
  static Future<void> setup() async {
    if (_isInitialized) {
      _logger.w('ServiceLocator ist bereits initialisiert');
      return;
    }

    try {
      _logger.i('Initialisiere ServiceLocator...');

      // Konfiguration validieren
      final isConfigValid = await ConfigValidator.validateConfiguration();
      if (!isConfigValid) {
        throw Exception('API-Konfiguration ist ungültig');
      }

      // Zusätzliche Validierung der neuen Konfiguration
      if (!ConfigHelper.validateAllConfigs()) {
        throw Exception('Erweiterte Konfigurationsvalidierung fehlgeschlagen');
      }

      // Core Services registrieren
      await _registerCoreServices();

      // Network Services registrieren
      await _registerNetworkServices();

      // Business Services registrieren
      await _registerBusinessServices();

      _isInitialized = true;
      _logger.i('ServiceLocator erfolgreich initialisiert');

      // Konfigurationsinformationen ausgeben (nur in Development/Staging)
      if (!EnvironmentConfig.isProduction) {
        ConfigHelper.printAllConfigs();
      }
    } catch (e) {
      _logger.e('Fehler beim Initialisieren des ServiceLocators: $e');
      rethrow;
    }
  }

  /// Registriert Core Services (Storage, Logger, etc.)
  static Future<void> _registerCoreServices() async {
    _logger.d('Registriere Core Services...');

    // Logger als Singleton registrieren
    _getIt.registerSingleton<Logger>(AppLogger.create());

    // Secure Storage als Singleton registrieren
    _getIt.registerSingleton<FlutterSecureStorage>(
      const FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
        iOptions: IOSOptions(
          accessibility: KeychainAccessibility.first_unlock_this_device,
        ),
      ),
    );

    _logger.d('Core Services registriert');
  }

  /// Registriert Network Services (TokenManager, ApiClient)
  static Future<void> _registerNetworkServices() async {
    _logger.d('Registriere Network Services...');

    // TokenManager als Singleton registrieren
    _getIt.registerSingleton<TokenManager>(
      TokenManager(
        secureStorage: _getIt<FlutterSecureStorage>(),
        logger: _getIt<Logger>(),
      ),
    );

    // ApiClient als Singleton registrieren mit neuer Konfiguration
    final appConfig = ConfigHelper.createAppConfig();
    _getIt.registerSingleton<ApiClient>(
      ApiClient(
        baseUrl: appConfig.apiBaseUrl,
        tokenManager: _getIt<TokenManager>(),
        logger: _getIt<Logger>(),
      ),
    );

    _logger.d('Network Services registriert');
  }

  /// Registriert Business Services (Auth, TimeEntry, Admin)
  static Future<void> _registerBusinessServices() async {
    _logger.d('Registriere Business Services...');

    // AuthService als Singleton registrieren
    _getIt.registerSingleton<AuthService>(
      AuthService(
        apiClient: _getIt<ApiClient>(),
        tokenManager: _getIt<TokenManager>(),
        logger: _getIt<Logger>(),
      ),
    );

    // TimeEntryService als Singleton registrieren
    _getIt.registerSingleton<TimeEntryService>(
      TimeEntryService(
        apiClient: _getIt<ApiClient>(),
        logger: _getIt<Logger>(),
      ),
    );

    // AdminService als Singleton registrieren
    _getIt.registerSingleton<AdminService>(
      AdminService(apiClient: _getIt<ApiClient>(), logger: _getIt<Logger>()),
    );

    // ProfileService als Singleton registrieren
    _getIt.registerSingleton<ProfileService>(
      ProfileService(
        secureStorageService: SecureStorageService(
          secureStorage: _getIt<FlutterSecureStorage>(),
        ),
      ),
    );

    _logger.d('Business Services registriert');
  }

  /// Gibt einen Service vom angegebenen Typ zurück
  static T get<T extends Object>() {
    if (!_isInitialized) {
      throw Exception(
        'ServiceLocator ist nicht initialisiert. Rufe setup() auf.',
      );
    }
    return _getIt<T>();
  }

  /// Prüft ob ein Service registriert ist
  static bool isRegistered<T extends Object>() {
    return _getIt.isRegistered<T>();
  }

  /// Entfernt alle registrierten Services (für Tests)
  static Future<void> reset() async {
    _logger.i('Setze ServiceLocator zurück...');

    try {
      // Alle Services ordnungsgemäß beenden
      await _disposeServices();

      // GetIt zurücksetzen
      await _getIt.reset();

      _isInitialized = false;
      _logger.i('ServiceLocator erfolgreich zurückgesetzt');
    } catch (e) {
      _logger.e('Fehler beim Zurücksetzen des ServiceLocators: $e');
      rethrow;
    }
  }

  /// Beendet alle Services ordnungsgemäß
  static Future<void> _disposeServices() async {
    try {
      // ApiClient beenden (schließt HTTP-Verbindungen)
      if (_getIt.isRegistered<ApiClient>()) {
        final apiClient = _getIt<ApiClient>();
        await apiClient.dispose();
      }

      // TokenManager beenden (löscht temporäre Daten)
      if (_getIt.isRegistered<TokenManager>()) {
        final tokenManager = _getIt<TokenManager>();
        await tokenManager.dispose();
      }

      _logger.d('Services erfolgreich beendet');
    } catch (e) {
      _logger.e('Fehler beim Beenden der Services: $e');
    }
  }

  /// Registriert einen benutzerdefinierten Service
  static void registerCustomService<T extends Object>(
    T service, {
    String? instanceName,
    bool dispose = true,
  }) {
    if (_getIt.isRegistered<T>(instanceName: instanceName)) {
      _logger.w('Service ${T.toString()} ist bereits registriert');
      return;
    }

    _getIt.registerSingleton<T>(
      service,
      instanceName: instanceName,
      dispose: dispose
          ? (service) async {
              if (service is Disposable) {
                await service.dispose();
              }
            }
          : null,
    );

    _logger.d('Benutzerdefinierter Service ${T.toString()} registriert');
  }

  /// Entfernt einen spezifischen Service
  static Future<void> unregister<T extends Object>({
    String? instanceName,
  }) async {
    if (!_getIt.isRegistered<T>(instanceName: instanceName)) {
      _logger.w('Service ${T.toString()} ist nicht registriert');
      return;
    }

    await _getIt.unregister<T>(instanceName: instanceName);
    _logger.d('Service ${T.toString()} entfernt');
  }

  /// Gibt Debug-Informationen über registrierte Services aus
  static void printRegisteredServices() {
    if (!EnvironmentConfig.apiConfig.enableLogging) return;

    _logger.i('=== Registrierte Services ===');
    _logger.i('Initialisiert: $_isInitialized');
    _logger.i('Logger: ${_getIt.isRegistered<Logger>()}');
    _logger.i(
      'FlutterSecureStorage: ${_getIt.isRegistered<FlutterSecureStorage>()}',
    );
    _logger.i('TokenManager: ${_getIt.isRegistered<TokenManager>()}');
    _logger.i('ApiClient: ${_getIt.isRegistered<ApiClient>()}');
    _logger.i('AuthService: ${_getIt.isRegistered<AuthService>()}');
    _logger.i('TimeEntryService: ${_getIt.isRegistered<TimeEntryService>()}');
    _logger.i('AdminService: ${_getIt.isRegistered<AdminService>()}');
    _logger.i('============================');
  }
}

/// Interface für Services die ordnungsgemäß beendet werden müssen
abstract class Disposable {
  Future<void> dispose();
}

/// Extension für einfacheren Zugriff auf Services
extension ServiceLocatorExtension on Object {
  /// Gibt einen Service vom angegebenen Typ zurück
  T getService<T extends Object>() => ServiceLocator.get<T>();
}
