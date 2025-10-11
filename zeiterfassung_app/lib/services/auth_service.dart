import '../models/auth_request.dart';
import '../models/auth_response.dart';
import '../models/password_setup_request.dart';
import '../models/user_check_request.dart';
import '../models/user_check_response.dart';
import '../models/login_request.dart';
import '../models/user_profile.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';
import 'network_service.dart';
import 'secure_storage_service.dart';

/// Service für Authentifizierungs-Logik
/// 
/// Verwaltet die Authentifizierung über das Backend und
/// die lokale Profilverwaltung
class AuthService {
  final NetworkService _networkService;
  final SecureStorageService _secureStorageService;

  AuthService({
    required NetworkService networkService,
    required SecureStorageService secureStorageService,
  })  : _networkService = networkService,
        _secureStorageService = secureStorageService;

  /// Überprüft ob ein Benutzer existiert und ob er bereits aktiviert ist
  /// 
  /// Sendet firstName und lastName zur Überprüfung
  /// Gibt UserCheckResponse zurück oder wirft AuthException bei Fehlern
  Future<UserCheckResponse> checkUser(UserCheckRequest request) async {
    try {
      // Validiere Request
      if (!request.isValid()) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Ungültige Eingabedaten',
        );
      }

      // Prüfe Internetverbindung
      final isConnected = await _networkService.isConnected();
      if (!isConnected) {
        throw AuthException(
          AuthErrorType.networkError,
          'Keine Internetverbindung verfügbar',
        );
      }

      // Überprüfe über Backend
      final response = await _networkService.checkUser(request);

      return response;
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Fehler bei der Benutzer-Überprüfung',
        e,
      );
    }
  }

  /// Login für bereits aktivierte Benutzer
  /// 
  /// Sendet firstName, lastName und password zur Anmeldung
  /// Gibt AuthResponse zurück oder wirft AuthException bei Fehlern
  Future<AuthResponse> loginUser(LoginRequest request) async {
    try {
      // Validiere Request
      if (!request.isValid()) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Ungültige Eingabedaten',
        );
      }

      // Prüfe Internetverbindung
      final isConnected = await _networkService.isConnected();
      if (!isConnected) {
        throw AuthException(
          AuthErrorType.networkError,
          'Keine Internetverbindung verfügbar',
        );
      }

      // Login über Backend
      final response = await _networkService.loginUser(request);

      // Prüfe ob Login erfolgreich war
      if (!response.isValidSuccess()) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          response.errorMessage ?? 'Login fehlgeschlagen',
        );
      }

      return response;
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Fehler beim Login',
        e,
      );
    }
  }

  /// Verifiziert einen Benutzer über das Backend (Initial-Setup)
  /// 
  /// Sendet firstName, lastName und initialPassword zur Verifizierung
  /// Gibt AuthResponse zurück oder wirft AuthException bei Fehlern
  Future<AuthResponse> verifyUser(AuthRequest request) async {
    try {
      // Validiere Request
      if (!request.isValid()) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Ungültige Eingabedaten',
        );
      }

      // Prüfe Internetverbindung
      final isConnected = await _networkService.isConnected();
      if (!isConnected) {
        throw AuthException(
          AuthErrorType.networkError,
          'Keine Internetverbindung verfügbar',
        );
      }

      // Verifiziere über Backend
      final response = await _networkService.verifyUser(request);

      // Prüfe ob Verifizierung erfolgreich war
      if (!response.isValidSuccess()) {
        throw AuthException(
          AuthErrorType.userNotFound,
          response.errorMessage ?? 'Benutzer nicht gefunden',
        );
      }

      return response;
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Fehler bei der Benutzer-Verifizierung',
        e,
      );
    }
  }

  /// Setzt ein neues Passwort für einen Benutzer
  /// 
  /// Sendet userId und newPassword an das Backend
  /// Gibt true zurück bei Erfolg, wirft AuthException bei Fehlern
  Future<bool> setPassword(PasswordSetupRequest request) async {
    try {
      // Validiere Request
      if (!request.isValid()) {
        throw AuthException(
          AuthErrorType.weakPassword,
          'Ungültige Passwort-Daten',
        );
      }

      // Prüfe Internetverbindung
      final isConnected = await _networkService.isConnected();
      if (!isConnected) {
        throw AuthException(
          AuthErrorType.networkError,
          'Keine Internetverbindung verfügbar',
        );
      }

      // Setze Passwort über Backend
      final success = await _networkService.setPassword(request);

      if (!success) {
        throw AuthException(
          AuthErrorType.serverError,
          'Passwort konnte nicht gesetzt werden',
        );
      }

      return true;
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Fehler beim Setzen des Passworts',
        e,
      );
    }
  }

  /// Erstellt ein lokales User-Profil nach erfolgreicher Authentifizierung
  /// 
  /// Speichert das Profil verschlüsselt im lokalen Storage
  Future<void> createLocalProfile(UserProfile profile) async {
    try {
      // Validiere Profil
      if (!profile.isValid()) {
        throw AuthException(
          AuthErrorType.unknown,
          'Ungültige Profildaten',
        );
      }

      // Speichere Profil verschlüsselt
      await _secureStorageService.saveUserProfile(profile);
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Fehler beim Erstellen des lokalen Profils',
        e,
      );
    }
  }

  /// Logout: Löscht das lokale User-Profil
  /// 
  /// Entfernt alle gespeicherten Authentifizierungsdaten
  Future<void> logout() async {
    try {
      await _secureStorageService.deleteUserProfile();
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Fehler beim Logout',
        e,
      );
    }
  }
}
