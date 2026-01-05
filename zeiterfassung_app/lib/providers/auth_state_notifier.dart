import 'package:flutter/foundation.dart';
import '../models/auth_state.dart';
import '../models/user_profile.dart';
import '../models/auth_exception.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../utils/error_message_mapper.dart';

/// Provider für Authentifizierungs-Zustand
///
/// Verwaltet den Auth-Flow und benachrichtigt Listener über Änderungen
class AuthStateNotifier extends ChangeNotifier {
  final AuthService _authService;
  final ProfileService _profileService;

  AuthState _state = AuthState.initial();
  AuthState get state => _state;

  AuthStateNotifier({
    required AuthService authService,
    required ProfileService profileService,
  }) : _authService = authService,
       _profileService = profileService;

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

      // Update State
      _state = _state.copyWith(
        isAuthenticated: true,
        profile: profile,
        isLoading: false,
        currentStep: AuthStep.authenticated,
      );
      notifyListeners();
    } on AuthException catch (e) {
      _state = _state.copyWith(
        isLoading: false,
        currentStep: AuthStep.welcome,
        error: ErrorMessageMapper.getGenericErrorMessage(e),
      );
      notifyListeners();
    } catch (e) {
      _state = _state.copyWith(
        isLoading: false,
        currentStep: AuthStep.welcome,
        error: 'Ein unerwarteter Fehler ist aufgetreten',
      );
      notifyListeners();
    }
  }

  /// Verifiziert einen Benutzer über die Web API (Initial-Setup)
  ///
  /// Bei Erfolg wird zum Passwort-Setup navigiert
  Future<void> verifyUser(
    String firstName,
    String lastName,
    String initialPassword,
  ) async {
    try {
      _state = _state.copyWith(
        isLoading: true,
        currentStep: AuthStep.verifying,
        clearError: true,
      );
      notifyListeners();

      // Verifiziere über Web API
      final response = await _authService.verifyUser(
        firstName,
        lastName,
        initialPassword,
      );

      // Speichere pending Daten für Passwort-Setup
      _state = _state.copyWith(
        isLoading: false,
        currentStep: AuthStep.passwordSetup,
        pendingUserId: response.userId,
        pendingEmail:
            null, // Email wird nicht von der Verify-Response bereitgestellt
        pendingFirstName: firstName,
        pendingLastName: lastName,
      );
      notifyListeners();
    } on AuthException catch (e) {
      _state = _state.copyWith(
        isLoading: false,
        currentStep: AuthStep.welcome,
        error: ErrorMessageMapper.getGenericErrorMessage(e),
      );
      notifyListeners();
    } catch (e) {
      _state = _state.copyWith(
        isLoading: false,
        currentStep: AuthStep.welcome,
        error: 'Ein unerwarteter Fehler ist aufgetreten',
      );
      notifyListeners();
    }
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
