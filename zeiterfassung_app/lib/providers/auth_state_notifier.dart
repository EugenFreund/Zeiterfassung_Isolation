import 'package:flutter/foundation.dart';
import '../models/auth_state.dart';
import '../models/auth_request.dart';
import '../models/login_request.dart';
import '../models/password_setup_request.dart';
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
  })  : _authService = authService,
        _profileService = profileService;

  /// Initialisiert den Auth-State
  /// 
  /// Prüft ob ein lokales Profil existiert und setzt den entsprechenden Step
  Future<void> initialize() async {
    try {
      _state = _state.copyWith(
        isLoading: true,
        currentStep: AuthStep.checkingProfile,
        clearError: true,
      );
      notifyListeners();

      // Prüfe ob Profil existiert
      final hasProfile = await _profileService.isProfileSetup();

      if (hasProfile) {
        // Lade Profil
        final profile = await _profileService.getCurrentProfile();

        if (profile != null) {
          _state = _state.copyWith(
            isAuthenticated: true,
            profile: profile,
            isLoading: false,
            currentStep: AuthStep.authenticated,
          );
        } else {
          // Profil konnte nicht geladen werden
          _state = _state.copyWith(
            isAuthenticated: false,
            isLoading: false,
            currentStep: AuthStep.welcome,
          );
        }
      } else {
        // Kein Profil vorhanden
        _state = _state.copyWith(
          isAuthenticated: false,
          isLoading: false,
          currentStep: AuthStep.welcome,
        );
      }

      notifyListeners();
    } catch (e) {
      _state = _state.copyWith(
        isLoading: false,
        currentStep: AuthStep.welcome,
        error: 'Fehler beim Initialisieren: $e',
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

      // Erstelle Request
      final request = LoginRequest(
        firstName: firstName,
        lastName: lastName,
        password: password,
      );

      // Login über Backend
      final response = await _authService.loginUser(request);

      // Erstelle lokales Profil
      final profile = UserProfile(
        userId: response.userId!,
        firstName: response.firstName!,
        lastName: response.lastName!,
        email: response.email,
        rolle: response.rolle ?? 'user', // Rolle aus Backend-Response
        createdAt: DateTime.now(),
      );

      await _authService.createLocalProfile(profile);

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
        error: ErrorMessageMapper.getUserMessage(e),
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

  /// Verifiziert einen Benutzer über das Backend (Initial-Setup)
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

      // Erstelle Request
      final request = AuthRequest(
        firstName: firstName,
        lastName: lastName,
        initialPassword: initialPassword,
      );

      // Verifiziere über Backend
      final response = await _authService.verifyUser(request);

      // Speichere pending Daten für Passwort-Setup
      _state = _state.copyWith(
        isLoading: false,
        currentStep: AuthStep.passwordSetup,
        pendingUserId: response.userId,
        pendingEmail: response.email,
        pendingFirstName: firstName,
        pendingLastName: lastName,
      );
      notifyListeners();
    } on AuthException catch (e) {
      _state = _state.copyWith(
        isLoading: false,
        currentStep: AuthStep.welcome,
        error: ErrorMessageMapper.getUserMessage(e),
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

      _state = _state.copyWith(
        isLoading: true,
        clearError: true,
      );
      notifyListeners();

      // Erstelle Request
      final request = PasswordSetupRequest(
        userId: _state.pendingUserId!,
        newPassword: password,
      );

      // Setze Passwort im Backend
      await _authService.setPassword(request);

      // Erstelle lokales Profil
      final profile = UserProfile(
        userId: _state.pendingUserId!,
        firstName: _state.pendingFirstName!,
        lastName: _state.pendingLastName!,
        email: _state.pendingEmail,
        rolle: 'user', // Standardrolle für neue Benutzer
        createdAt: DateTime.now(),
      );

      await _authService.createLocalProfile(profile);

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
        error: ErrorMessageMapper.getUserMessage(e),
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
      _state = _state.copyWith(
        isLoading: true,
        clearError: true,
      );
      notifyListeners();

      await _authService.logout();

      _state = AuthState.initial().copyWith(
        isLoading: false,
        currentStep: AuthStep.welcome,
      );
      notifyListeners();
    } catch (e) {
      _state = _state.copyWith(
        isLoading: false,
        error: 'Fehler beim Logout',
      );
      notifyListeners();
    }
  }

  /// Löscht die aktuelle Fehlermeldung
  void clearError() {
    _state = _state.copyWith(clearError: true);
    notifyListeners();
  }
}
