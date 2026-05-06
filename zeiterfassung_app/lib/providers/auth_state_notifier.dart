import 'package:flutter/foundation.dart';
import '../models/auth_state.dart';
import '../models/user_profile.dart';
import '../models/auth_exception.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../utils/error_message_mapper.dart';
import 'package:logger/logger.dart';
import '../config/app_logger.dart';

/// Provider für Authentifizierungs-Zustand
///
/// Verwaltet den Auth-Flow und benachrichtigt Listener über Änderungen
class AuthStateNotifier extends ChangeNotifier {
  final AuthService _authService;
  final ProfileService _profileService;
  final Logger _logger;

  AuthState _state = AuthState.initial();
  AuthState get state => _state;

  AuthStateNotifier({
    required AuthService authService,
    required ProfileService profileService,
    Logger? logger,
  }) : _authService = authService,
       _profileService = profileService,
       _logger = logger ?? AppLogger.create();

  /// Initialisiert den Auth-State
  ///
  /// Prüft ob eine gültige Session existiert und setzt den entsprechenden Step
  Future<void> initialize() async {
    try {
      _state = _state.copyWith(
        isLoading: true,
        currentStep: AuthStep.checkingProfile,
        clearError: true,
      );
      notifyListeners();

      // Prüfe zuerst ob eine gültige Session existiert
      final isSessionValid = await _authService.isAuthenticated();

      if (isSessionValid) {
        // Session ist gültig - lade Profil
        final profile = await _profileService.getCurrentProfile();

        if (profile != null) {
          _state = _state.copyWith(
            isAuthenticated: true,
            profile: profile,
            isLoading: false,
            currentStep: AuthStep.authenticated,
          );
        } else {
          // Kein lokales Profil - Session abgelaufen
          await _authService.logout();
          _state = _state.copyWith(
            isAuthenticated: false,
            isLoading: false,
            currentStep: AuthStep.welcome,
          );
        }
      } else {
        // Session ungültig - logout und zum Welcome Screen
        await _authService.logout();
        _state = _state.copyWith(
          isAuthenticated: false,
          isLoading: false,
          currentStep: AuthStep.welcome,
        );
      }

      notifyListeners();
    } catch (e) {
      // Bei Fehlern logout und zum Welcome Screen
      await _authService.logout();
      _state = _state.copyWith(
        isLoading: false,
        currentStep: AuthStep.welcome,
        error: 'Session abgelaufen - bitte erneut anmelden',
      );
      notifyListeners();
    }
  }

  /// Login für bereits aktivierte Benutzer
  ///
  /// Bei Erfolg wird zur Hauptansicht navigiert
  Future<void> loginUser(
    String firstName,
    String lastName,
    String password,
  ) async {
    try {
      _state = _state.copyWith(
        isLoading: true,
        currentStep: AuthStep.verifying,
        clearError: true,
      );
      notifyListeners();

      // Login über Web API
      final response = await _authService.loginUser(
        firstName,
        lastName,
        password,
      );

      // Hole Benutzer-Claims aus dem JWT-Token für korrekte Rolle
      final userClaims = await _authService.getCurrentUserProfile();

      // Erstelle lokales Profil mit Daten aus JWT-Token
      final profile = UserProfile(
        userId: response.userId,
        firstName: firstName,
        lastName: lastName,
        email: null, // Email wird nicht von der Login-Response bereitgestellt
        role: userClaims?.role ?? 'user', // Rolle aus JWT-Token
        isAdmin: userClaims?.isAdmin ?? false, // Admin-Flag aus JWT-Token
        createdAt: DateTime.now(),
      );

      await _profileService.updateProfile(profile);

      // Prüfe ob Passwort-Setup erforderlich ist
      if (response.needsPasswordReset) {
        _logger.i(
          'Auth: Passwort-Setup erforderlich. Wechsel zu AuthStep.passwordSetup',
        );
        _state = _state.copyWith(
          isLoading: false,
          currentStep: AuthStep.passwordSetup,
          pendingUserId: response.userId,
          pendingFirstName: firstName,
          pendingLastName: lastName,
        );
        notifyListeners();
        return;
      }

      // Update State für erfolgreichen Login
      _state = _state.copyWith(
        isAuthenticated: true,
        profile: profile,
        isLoading: false,
        currentStep: AuthStep.authenticated,
      );
      notifyListeners();

      _logger.i(
        'Auth: Login erfolgreich für ${profile.fullName}. Wechsel zu AuthStep.authenticated',
      );
    } catch (e) {
      final errorMessage = e.toString().toLowerCase();

      _logger.w(
        'Auth: Login fehlgeschlagen: $errorMessage. Wechsel zu AuthStep.welcome',
      );

      _state = _state.copyWith(
        isLoading: false,
        currentStep: AuthStep.welcome,
        error: e is Exception
            ? e.toString().replaceFirst('Exception: ', '')
            : 'Ein unerwarteter Fehler ist aufgetreten',
      );
      notifyListeners();
    }
  }

  /// [DEPRECATED] Verifiziert einen Benutzer über die Web API
  /// Wird durch konsolidierten Login-Flow ersetzt.
  @Deprecated('Verwenden Sie loginUser')
  Future<void> verifyUser(
    String firstName,
    String lastName,
    String initialPassword,
  ) async {
    return loginUser(firstName, lastName, initialPassword);
  }

  /// Setzt ein neues Passwort und erstellt das lokale Profil
  ///
  /// Bei Erfolg wird zur Hauptansicht navigiert
  Future<void> setupPassword(String password) async {
    try {
      if (_state.pendingUserId == null) {
        throw Exception('Keine User-ID vorhanden');
      }
      if (_state.pendingFirstName == null || _state.pendingLastName == null) {
        throw Exception('Keine Benutzerdaten vorhanden');
      }

      _state = _state.copyWith(isLoading: true, clearError: true);
      notifyListeners();

      // Setze Passwort über Web API
      await _authService.setPassword(_state.pendingUserId!, password, password);

      // Führe automatischen Login durch, um die korrekte Rolle zu erhalten
      final loginResponse = await _authService.loginUser(
        _state.pendingFirstName!,
        _state.pendingLastName!,
        password,
      );

      // Hole Benutzer-Claims aus dem JWT-Token für korrekte Rolle
      final userClaims = await _authService.getCurrentUserProfile();

      // Erstelle lokales Profil mit Daten aus JWT-Token
      final profile = UserProfile(
        userId: loginResponse.userId,
        firstName: _state.pendingFirstName!,
        lastName: _state.pendingLastName!,
        email: _state.pendingEmail,
        role: userClaims?.role ?? 'user', // Rolle aus JWT-Token
        isAdmin: userClaims?.isAdmin ?? false, // Admin-Flag aus JWT-Token
        createdAt: DateTime.now(),
      );

      await _profileService.updateProfile(profile);

      // Update State
      _logger.i(
        'Auth: Passwort-Setup abgeschlossen. Wechsel zu AuthStep.authenticated',
      );
      _state = _state.copyWith(
        isAuthenticated: true,
        profile: profile,
        isLoading: false,
        currentStep: AuthStep.authenticated,
        clearPendingData: true,
      );
      notifyListeners();
    } on AuthException catch (e) {
      _state = _state.copyWith(
        isLoading: false,
        error: ErrorMessageMapper.getGenericErrorMessage(e),
      );
      notifyListeners();
    } catch (e) {
      _state = _state.copyWith(
        isLoading: false,
        error: 'Ein unerwarteter Fehler ist aufgetreten',
      );
      notifyListeners();
    }
  }

  /// Logout: Löscht das lokale Profil und kehrt zum Welcome Screen zurück
  Future<void> logout() async {
    try {
      _state = _state.copyWith(isLoading: true, clearError: true);
      notifyListeners();

      await _authService.logout();

      _state = AuthState.initial().copyWith(
        isLoading: false,
        currentStep: AuthStep.welcome,
      );
      notifyListeners();
    } catch (e) {
      _state = _state.copyWith(isLoading: false, error: 'Fehler beim Logout');
      notifyListeners();
    }
  }

  /// Löscht die aktuelle Fehlermeldung
  void clearError() {
    _state = _state.copyWith(clearError: true);
    notifyListeners();
  }
}
