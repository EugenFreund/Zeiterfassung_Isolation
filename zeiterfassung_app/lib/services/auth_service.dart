import 'package:logger/logger.dart';
import 'api_client.dart';
import 'token_manager.dart';
import '../models/login_request.dart';
import '../models/login_response.dart';
import '../models/verify_user_request.dart';
import '../models/verify_user_response.dart';
import '../models/set_password_request.dart';
import '../models/set_password_response.dart';
import '../models/api_exception.dart';
import '../config/api_config.dart';

/// Authentifizierungsstatus für App-Start-Validierung
class AuthenticationState {
  final AuthStatus status;
  final String message;
  final UserClaims? userClaims;

  const AuthenticationState._({
    required this.status,
    required this.message,
    this.userClaims,
  });

  factory AuthenticationState.authenticated(
    String message,
    UserClaims userClaims,
  ) {
    return AuthenticationState._(
      status: AuthStatus.authenticated,
      message: message,
      userClaims: userClaims,
    );
  }

  factory AuthenticationState.notAuthenticated(String message) {
    return AuthenticationState._(
      status: AuthStatus.notAuthenticated,
      message: message,
    );
  }

  factory AuthenticationState.expired(String message) {
    return AuthenticationState._(status: AuthStatus.expired, message: message);
  }

  factory AuthenticationState.invalid(String message) {
    return AuthenticationState._(status: AuthStatus.invalid, message: message);
  }

  factory AuthenticationState.error(String message) {
    return AuthenticationState._(status: AuthStatus.error, message: message);
  }

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get requiresLogin => status != AuthStatus.authenticated;

  @override
  String toString() {
    return 'AuthenticationState(status: $status, message: $message, userClaims: $userClaims)';
  }
}

/// Status der Authentifizierung
enum AuthStatus {
  authenticated, // Erfolgreich authentifiziert
  notAuthenticated, // Nicht authentifiziert
  expired, // Token abgelaufen
  invalid, // Token ungültig
  error, // Fehler bei Validierung
}

/// Navigation-Aktion basierend auf Authentifizierungsstatus
class NavigationAction {
  final NavigationType type;
  final String message;
  final bool isAdmin;

  const NavigationAction._({
    required this.type,
    required this.message,
    this.isAdmin = false,
  });

  factory NavigationAction.navigateToLogin(String message) {
    return NavigationAction._(type: NavigationType.login, message: message);
  }

  factory NavigationAction.navigateToMain(bool isAdmin) {
    return NavigationAction._(
      type: NavigationType.main,
      message: isAdmin ? 'Willkommen im Admin-Bereich' : 'Willkommen',
      isAdmin: isAdmin,
    );
  }

  @override
  String toString() {
    return 'NavigationAction(type: $type, message: $message, isAdmin: $isAdmin)';
  }
}

/// Typ der Navigation
enum NavigationType {
  login, // Zur Login-Seite navigieren
  main, // Zur Hauptseite navigieren
}

/// Authentication Service für JWT-basierte Authentifizierung
/// Vollständig implementiert für REST-API-Integration
class AuthService {
  final ApiClient _apiClient;
  final TokenManager _tokenManager;
  final Logger _logger;

  // Tracker for concurrent requests to avoid duplicate work and logs
  final Map<String, Future<dynamic>> _inFlightRequests = {};

  AuthService({
    required ApiClient apiClient,
    required TokenManager tokenManager,
    required Logger logger,
  }) : _apiClient = apiClient,
       _tokenManager = tokenManager,
       _logger = logger;

  /// Benutzer-Login mit JWT-Token
  /// Implementiert JWT-basierte Authentifizierung mit der ASP.NET API
  Future<LoginResponse> loginUser(
    String firstName,
    String lastName,
    String password,
  ) async {
    try {
      _logger.d(
        'AuthService.loginUser() - Starte JWT-basierte Anmeldung für: $firstName $lastName',
      );

      // Request-Validierung
      final loginRequest = LoginRequest(
        firstName: firstName,
        lastName: lastName,
        password: password,
      );

      if (!loginRequest.isValid()) {
        final errors = loginRequest.getValidationErrors();
        _logger.w('Login-Validierung fehlgeschlagen: ${errors.join(', ')}');
        throw ArgumentError('Ungültige Login-Daten: ${errors.join(', ')}');
      }

      // API-Call an /api/v1/auth/login

      final loginResponse = await _apiClient.post<LoginResponse>(
        ApiEndpoints.login,
        data: loginRequest.toJson(),
        responseType: LoginResponse.fromJson,
      );

      // JWT-Token speichern nach erfolgreichem Login (nur wenn einer vorhanden ist)
      if (loginResponse.success) {
        if (loginResponse.token.isNotEmpty) {
          await _tokenManager.saveToken(loginResponse.token);
        } else if (loginResponse.needsPasswordReset) {
          _logger.d(
            'AuthService.loginUser - Passwort-Reset erforderlich (kein Token)',
          );
        }
        return loginResponse;
      } else {
        _logger.e(
          'Login-Response ungültig: success=${loginResponse.success}, message=${loginResponse.message}',
        );
        throw Exception(
          'Login-Response ist ungültig: ${loginResponse.message}',
        );
      }
    } catch (e) {
      _logger.e('Fehler bei JWT-basierter Anmeldung: $e');

      // Spezifische Fehlerbehandlung für verschiedene Szenarien
      if (e is ApiException) {
        throw Exception(e.message);
      } else if (e is ArgumentError) {
        rethrow;
      } else if (e.toString().startsWith('Exception:')) {
        rethrow; // Bereits verarbeitete Exception direkt weitergeben
      } else {
        throw Exception('Unerwarteter Fehler bei der Anmeldung: $e');
      }
    }
  }

  /// Benutzer-Verifizierung mit ASP.NET API
  /// Verifiziert Benutzer mit temporärem Passwort über /api/v1/auth/verify
  Future<VerifyUserResponse> verifyUser(
    String firstName,
    String lastName,
    String initialPassword,
  ) async {
    try {
      _logger.d(
        'AuthService.verifyUser() - Starte Benutzer-Verifizierung für: $firstName $lastName',
      );

      // Request-Validierung
      final verifyRequest = VerifyUserRequest(
        firstName: firstName,
        lastName: lastName,
        initialPassword: initialPassword,
      );

      if (!verifyRequest.isValid()) {
        final errors = verifyRequest.getValidationErrors();
        _logger.w(
          'Verifizierungs-Validierung fehlgeschlagen: ${errors.join(', ')}',
        );
        throw ArgumentError(
          'Ungültige Verifizierungsdaten: ${errors.join(', ')}',
        );
      }

      // API-Call an /api/v1/auth/verify

      final verifyResponse = await _apiClient.post<VerifyUserResponse>(
        ApiEndpoints.verify,
        data: verifyRequest.toJson(),
        responseType: VerifyUserResponse.fromJson,
      );

      // Response-Validierung
      if (verifyResponse.isSuccessful) {
        _logger.i(
          'Benutzer-Verifizierung erfolgreich: ${verifyResponse.userId}',
        );
        return verifyResponse;
      } else {
        _logger.w(
          'Benutzer-Verifizierung fehlgeschlagen: ${verifyResponse.displayMessage}',
        );
        throw Exception(
          'Verifizierung fehlgeschlagen: ${verifyResponse.displayMessage}',
        );
      }
    } catch (e) {
      _logger.e('Fehler bei Benutzer-Verifizierung: $e');

      // Spezifische Fehlerbehandlung
      if (e is ApiException) {
        throw Exception(e.message);
      } else if (e is ArgumentError) {
        rethrow;
      } else if (e.toString().startsWith('Exception:')) {
        rethrow; // Bereits verarbeitete Exception direkt weitergeben
      } else {
        throw Exception('Unerwarteter Fehler bei der Verifizierung: $e');
      }
    }
  }

  /// Erneuert das aktuelle JWT-Token silent im Hintergrund
  /// Verwendet den /auth/refresh Endpoint
  Future<bool> refreshToken() async {
    try {
      _logger.d('AuthService.refreshToken() - Starte silent Token-Refresh');

      final currentToken = await _tokenManager.getToken();
      if (currentToken == null) {
        _logger.w('Kein Token für Refresh vorhanden');
        return false;
      }

      // API-Call an /api/v1/auth/refresh
      final response = await _apiClient.post<LoginResponse>(
        ApiEndpoints.refreshToken,
        responseType: LoginResponse.fromJson,
      );

      if (response.success && response.token.isNotEmpty) {
        _logger.i('Token-Refresh erfolgreich - speichere neues JWT-Token');
        await _tokenManager.saveToken(response.token);
        return true;
      } else {
        _logger.e('Token-Refresh-Response ungültig: ${response.message}');
        return false;
      }
    } catch (e) {
      _logger.e('Fehler bei silent Token-Refresh: $e');
      return false;
    }
  }

  /// Passwort setzen mit ASP.NET API
  /// Setzt neues Passwort nach erfolgreicher Verifizierung über /api/v1/auth/set-password
  Future<SetPasswordResponse> setPassword(
    String userId,
    String newPassword,
    String confirmPassword,
  ) async {
    try {
      _logger.d(
        'AuthService.setPassword() - Setze neues Passwort für Benutzer: $userId',
      );

      // Request-Validierung
      final setPasswordRequest = SetPasswordRequest(
        userId: userId,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );

      if (!setPasswordRequest.isValid()) {
        final errors = setPasswordRequest.getValidationErrors();
        _logger.w(
          'Passwort-Setup-Validierung fehlgeschlagen: ${errors.join(', ')}',
        );
        throw ArgumentError('Ungültige Passwort-Daten: ${errors.join(', ')}');
      }

      // API-Call an /api/v1/auth/set-password

      final setPasswordResponse = await _apiClient.post<SetPasswordResponse>(
        ApiEndpoints.setPassword,
        data: setPasswordRequest.toJson(),
        responseType: SetPasswordResponse.fromJson,
      );

      // Response-Validierung
      if (setPasswordResponse.isSuccessful) {
        _logger.i('Passwort erfolgreich gesetzt für Benutzer: $userId');
        return setPasswordResponse;
      } else {
        _logger.w(
          'Passwort-Setup fehlgeschlagen: ${setPasswordResponse.displayMessage}',
        );
        throw Exception(
          'Passwort-Setup fehlgeschlagen: ${setPasswordResponse.displayMessage}',
        );
      }
    } catch (e) {
      _logger.e('Fehler beim Passwort-Setup: $e');

      // Spezifische Fehlerbehandlung
      if (e.toString().contains('ApiException')) {
        if (e.toString().contains('400') ||
            e.toString().contains('validationError')) {
          throw Exception(
            'Ungültige Passwort-Daten: Bitte Passwort-Anforderungen beachten',
          );
        } else if (e.toString().contains('404') ||
            e.toString().contains('notFound')) {
          throw Exception('Benutzer nicht gefunden: Bitte erneut verifizieren');
        } else if (e.toString().contains('401') ||
            e.toString().contains('authenticationError')) {
          throw Exception('Berechtigung fehlt: Bitte erneut verifizieren');
        } else if (e.toString().contains('networkError')) {
          throw Exception('Netzwerkfehler: Bitte Internetverbindung prüfen');
        } else if (e.toString().contains('serverError')) {
          throw Exception('Server-Fehler: Bitte später versuchen');
        } else {
          throw Exception('Passwort-Setup-Fehler: ${e.toString()}');
        }
      } else if (e is ArgumentError) {
        rethrow; // Validierungsfehler direkt weiterleiten
      } else {
        throw Exception('Unerwarteter Fehler beim Passwort-Setup: $e');
      }
    }
  }

  /// Umfassendes Benutzer-Logout mit Token-Bereinigung
  /// Führt vollständiges Logout durch und bereinigt alle Sitzungsdaten
  Future<void> logout({String? reason}) async {
    try {
      _logger.d(
        'AuthService.logout() - Starte umfassendes Logout${reason != null ? ' (Grund: $reason)' : ''}',
      );

      // Benutzer-Informationen vor Logout loggen
      final userClaims = await _tokenManager.getUserClaims();
      if (userClaims != null) {
        _logger.i(
          'Logout für Benutzer: ${userClaims.fullName} (${userClaims.userId})',
        );
      }

      // Token und alle Sitzungsdaten löschen
      await _tokenManager.clearToken();

      _logger.i(
        'Logout erfolgreich abgeschlossen - alle Sitzungsdaten gelöscht',
      );
    } catch (e) {
      _logger.e('Fehler beim Logout: $e');
      // Auch bei Fehlern Token löschen um sicherzustellen dass Logout durchgeführt wird
      try {
        await _tokenManager.clearToken();
        _logger.w('Token nach Logout-Fehler trotzdem gelöscht');
      } catch (clearError) {
        _logger.e(
          'Kritischer Fehler: Token konnte nicht gelöscht werden: $clearError',
        );
      }
      rethrow;
    }
  }

  /// Validiert aktuelle Sitzung und führt automatisches Logout bei Problemen durch
  /// Prüft Token-Gültigkeit und führt bei Bedarf automatisches Logout durch
  Future<bool> validateSession() async {
    const key = 'validateSession';
    if (_inFlightRequests.containsKey(key)) {
      return _inFlightRequests[key] as Future<bool>;
    }

    final future = _validateSessionInternal();
    _inFlightRequests[key] = future;

    try {
      return await future;
    } finally {
      _inFlightRequests.remove(key);
    }
  }

  Future<bool> _validateSessionInternal() async {
    try {
      _logger.d('AuthService.validateSession() - Validiere aktuelle Sitzung');

      // Token-Validierung durchführen
      final validationResult = await _tokenManager.validateToken();

      if (validationResult.isValid) {
        _logger.d('Sitzung ist gültig');
        return true;
      } else if (validationResult.isExpired) {
        _logger.w('Sitzung ist abgelaufen - führe automatisches Logout durch');
        await logout(reason: 'Token abgelaufen');
        return false;
      } else {
        _logger.w('Sitzung ist ungültig - führe automatisches Logout durch');
        await logout(reason: 'Ungültiges Token');
        return false;
      }
    } catch (e) {
      _logger.e('Fehler bei Sitzungsvalidierung: $e');
      // Bei Validierungsfehlern sicherheitshalber Logout durchführen
      await logout(reason: 'Validierungsfehler');
      return false;
    }
  }

  /// Gibt aktuelles Benutzer-Profil aus JWT-Token zurück
  /// Extrahiert Benutzer-Profil aus gespeichertem JWT-Token
  Future<UserClaims?> getCurrentUserProfile() async {
    const key = 'getCurrentUserProfile';
    if (_inFlightRequests.containsKey(key)) {
      return _inFlightRequests[key] as Future<UserClaims?>;
    }

    final future = _getCurrentUserProfileInternal();
    _inFlightRequests[key] = future;

    try {
      return await future;
    } finally {
      _inFlightRequests.remove(key);
    }
  }

  Future<UserClaims?> _getCurrentUserProfileInternal() async {
    try {
      _logger.d('AuthService.getCurrentUserProfile() - Lade Benutzer-Profil');

      // Sitzung validieren bevor Profil geladen wird
      final isSessionValid = await validateSession();
      if (!isSessionValid) {
        _logger.w('Sitzung ungültig - kein Benutzer-Profil verfügbar');
        return null;
      }

      // Benutzer-Claims aus Token extrahieren
      final userClaims = await _tokenManager.getUserClaims();
      if (userClaims != null) {
        _logger.d(
          'Benutzer-Profil geladen: ${userClaims.fullName} (${userClaims.role})',
        );
      } else {
        _logger.w('Kein Benutzer-Profil im Token gefunden');
      }

      return userClaims;
    } catch (e) {
      _logger.e('Fehler beim Laden des Benutzer-Profils: $e');
      return null;
    }
  }

  /// Prüft ob der aktuelle Benutzer Admin-Rechte hat
  /// Validiert Admin-Status aus JWT-Token-Claims
  Future<bool> isCurrentUserAdmin() async {
    try {
      final userClaims = await getCurrentUserProfile();
      final isAdmin = userClaims?.isAdmin ?? false;

      _logger.d('Admin-Status für aktuellen Benutzer: $isAdmin');
      return isAdmin;
    } catch (e) {
      _logger.e('Fehler bei Admin-Status-Prüfung: $e');
      return false;
    }
  }

  /// Prüft ob der aktuelle Benutzer eine bestimmte Rolle hat
  /// Validiert Benutzer-Rolle aus JWT-Token-Claims
  Future<bool> hasRole(String role) async {
    try {
      final userClaims = await getCurrentUserProfile();
      final hasRequiredRole = userClaims?.hasRole(role) ?? false;

      _logger.d(
        'Rollen-Prüfung für "$role": $hasRequiredRole (aktuelle Rolle: ${userClaims?.role})',
      );
      return hasRequiredRole;
    } catch (e) {
      _logger.e('Fehler bei Rollen-Prüfung: $e');
      return false;
    }
  }

  /// Prüft umfassenden Authentifizierungsstatus
  /// Validiert Token-Gültigkeit und Sitzungsstatus
  Future<bool> isAuthenticated() async {
    const key = 'isAuthenticated';
    if (_inFlightRequests.containsKey(key)) {
      return _inFlightRequests[key] as Future<bool>;
    }

    final future = _isAuthenticatedInternal();
    _inFlightRequests[key] = future;

    try {
      return await future;
    } finally {
      _inFlightRequests.remove(key);
    }
  }

  Future<bool> _isAuthenticatedInternal() async {
    try {
      _logger.d(
        'AuthService.isAuthenticated() - Prüfe Authentifizierungsstatus',
      );

      // Token-Existenz und Gültigkeit prüfen
      final hasValidToken = await _tokenManager.hasValidToken();
      if (!hasValidToken) {
        _logger.d('Kein gültiges Token gefunden - nicht authentifiziert');
        return false;
      }

      // Erweiterte Token-Validierung
      final validationResult = await _tokenManager.validateToken();
      if (!validationResult.isValid) {
        _logger.w('Token-Validierung fehlgeschlagen - automatisches Logout');
        await logout(reason: 'Token-Validierung fehlgeschlagen');
        return false;
      }

      _logger.d('Authentifizierung erfolgreich validiert');
      return true;
    } catch (e) {
      _logger.e('Fehler bei Authentifizierungsprüfung: $e');
      // Bei Fehlern sicherheitshalber als nicht authentifiziert betrachten
      return false;
    }
  }

  /// Automatische Login-Validierung beim App-Start
  /// Prüft gespeicherte Sitzung und führt bei Bedarf automatisches Logout durch
  Future<AuthenticationState> validateLoginOnAppStart() async {
    try {
      _logger.d(
        'AuthService.validateLoginOnAppStart() - Validiere gespeicherte Sitzung',
      );

      // Prüfe ob Token vorhanden ist
      final token = await _tokenManager.getToken();
      if (token == null) {
        _logger.d(
          'Kein gespeichertes Token gefunden - Benutzer muss sich anmelden',
        );
        return AuthenticationState.notAuthenticated(
          'Keine gespeicherte Sitzung',
        );
      }

      // Token-Validierung durchführen
      final validationResult = await _tokenManager.validateToken();

      if (validationResult.isValid) {
        // Benutzer-Profil laden
        final userClaims = await _tokenManager.getUserClaims();
        if (userClaims != null) {
          _logger.i(
            'Automatische Anmeldung erfolgreich: ${userClaims.fullName}',
          );
          return AuthenticationState.authenticated(
            'Automatische Anmeldung erfolgreich',
            userClaims,
          );
        } else {
          _logger.w('Token gültig aber Benutzer-Profil nicht verfügbar');
          await logout(reason: 'Benutzer-Profil nicht verfügbar');
          return AuthenticationState.notAuthenticated(
            'Benutzer-Profil nicht verfügbar',
          );
        }
      } else if (validationResult.isExpired) {
        _logger.w('Gespeichertes Token ist abgelaufen');
        await logout(reason: 'Token bei App-Start abgelaufen');
        return AuthenticationState.expired(
          'Sitzung ist abgelaufen - bitte erneut anmelden',
        );
      } else {
        _logger.w('Gespeichertes Token ist ungültig');
        await logout(reason: 'Ungültiges Token bei App-Start');
        return AuthenticationState.invalid(
          'Ungültige Sitzung - bitte erneut anmelden',
        );
      }
    } catch (e) {
      _logger.e('Fehler bei automatischer Login-Validierung: $e');
      // Bei Fehlern sicherheitshalber Logout durchführen
      await logout(reason: 'Fehler bei App-Start-Validierung');
      return AuthenticationState.error('Fehler bei Sitzungsvalidierung: $e');
    }
  }

  /// Behandelt Navigation basierend auf Authentifizierungsstatus
  /// Bestimmt die korrekte Navigation basierend auf Authentifizierung und Benutzer-Status
  Future<NavigationAction> determineNavigationAction() async {
    try {
      _logger.d(
        'AuthService.determineNavigationAction() - Bestimme Navigation',
      );

      final authState = await validateLoginOnAppStart();

      switch (authState.status) {
        case AuthStatus.authenticated:
          // Prüfe ob Benutzer Admin ist für entsprechende Navigation
          final isAdmin = await isCurrentUserAdmin();
          _logger.d('Navigiere zu Hauptbereich (Admin: $isAdmin)');
          return NavigationAction.navigateToMain(isAdmin);

        case AuthStatus.expired:
          _logger.d('Navigiere zu Login (Token abgelaufen)');
          return NavigationAction.navigateToLogin(
            'Sitzung abgelaufen - bitte erneut anmelden',
          );

        case AuthStatus.invalid:
          _logger.d('Navigiere zu Login (Token ungültig)');
          return NavigationAction.navigateToLogin('Bitte anmelden');

        case AuthStatus.notAuthenticated:
          _logger.d('Navigiere zu Login (nicht angemeldet)');
          return NavigationAction.navigateToLogin('Bitte anmelden');

        case AuthStatus.error:
          _logger.d('Navigiere zu Login (Fehler)');
          return NavigationAction.navigateToLogin(
            'Fehler bei Anmeldung - bitte erneut versuchen',
          );
      }
    } catch (e) {
      _logger.e('Fehler bei Navigation-Bestimmung: $e');
      return NavigationAction.navigateToLogin(
        'Fehler bei Navigation - bitte erneut anmelden',
      );
    }
  }

  /// Prüft Berechtigung für bestimmte Aktionen
  /// Validiert ob der aktuelle Benutzer eine bestimmte Aktion ausführen darf
  Future<bool> hasPermissionFor(String action) async {
    try {
      _logger.d(
        'AuthService.hasPermissionFor() - Prüfe Berechtigung für: $action',
      );

      // Erst Authentifizierung prüfen
      final isAuth = await isAuthenticated();
      if (!isAuth) {
        _logger.w('Berechtigung verweigert - nicht authentifiziert');
        return false;
      }

      // Benutzer-Profil laden
      final userClaims = await getCurrentUserProfile();
      if (userClaims == null) {
        _logger.w('Berechtigung verweigert - kein Benutzer-Profil');
        return false;
      }

      // Aktions-spezifische Berechtigungsprüfung
      switch (action.toLowerCase()) {
        case 'admin':
        case 'admin_users':
        case 'admin_dashboard':
        case 'reset_password':
        case 'create_user':
          final hasAdminPermission = userClaims.isAdmin;
          _logger.d('Admin-Berechtigung für "$action": $hasAdminPermission');
          return hasAdminPermission;

        case 'time_entry':
        case 'view_profile':
        case 'change_password':
          // Alle authentifizierten Benutzer dürfen diese Aktionen ausführen
          _logger.d('Standard-Berechtigung für "$action": true');
          return true;

        default:
          _logger.w('Unbekannte Aktion "$action" - Berechtigung verweigert');
          return false;
      }
    } catch (e) {
      _logger.e('Fehler bei Berechtigungsprüfung: $e');
      return false;
    }
  }
}
