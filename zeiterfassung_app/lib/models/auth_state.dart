import 'user_profile.dart';

/// Enum für die verschiedenen Schritte im Auth-Flow
enum AuthStep {
  /// Prüft ob ein lokales Profil existiert
  checkingProfile,

  /// Begrüßungsbildschirm für neue Benutzer
  welcome,

  /// Backend-Verifizierung läuft
  verifying,

  /// Passwort-Setup nach erfolgreicher Verifizierung
  passwordSetup,

  /// Erfolgreich authentifiziert
  authenticated,
}

/// Zustand der Authentifizierung
class AuthState {
  final bool isAuthenticated;
  final UserProfile? profile;
  final bool isLoading;
  final String? error;
  final AuthStep currentStep;
  final String? pendingUserId;
  final String? pendingEmail;
  final String? pendingFirstName;
  final String? pendingLastName;

  AuthState({
    required this.isAuthenticated,
    this.profile,
    required this.isLoading,
    this.error,
    required this.currentStep,
    this.pendingUserId,
    this.pendingEmail,
    this.pendingFirstName,
    this.pendingLastName,
  });

  /// Erstellt einen initialen AuthState
  factory AuthState.initial() {
    return AuthState(
      isAuthenticated: false,
      profile: null,
      isLoading: true,
      error: null,
      currentStep: AuthStep.checkingProfile,
      pendingUserId: null,
      pendingEmail: null,
      pendingFirstName: null,
      pendingLastName: null,
    );
  }

  /// Erstellt eine Kopie mit geänderten Werten
  AuthState copyWith({
    bool? isAuthenticated,
    UserProfile? profile,
    bool? isLoading,
    String? error,
    AuthStep? currentStep,
    String? pendingUserId,
    String? pendingEmail,
    String? pendingFirstName,
    String? pendingLastName,
    bool clearError = false,
    bool clearPendingData = false,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      profile: profile ?? this.profile,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      currentStep: currentStep ?? this.currentStep,
      pendingUserId: clearPendingData ? null : (pendingUserId ?? this.pendingUserId),
      pendingEmail: clearPendingData ? null : (pendingEmail ?? this.pendingEmail),
      pendingFirstName: clearPendingData ? null : (pendingFirstName ?? this.pendingFirstName),
      pendingLastName: clearPendingData ? null : (pendingLastName ?? this.pendingLastName),
    );
  }
}
