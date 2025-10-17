import '../models/user_profile.dart';
import '../models/auth_state.dart';
import 'role_service.dart';

/// Service für umfassende Berechtigungsprüfung
/// 
/// Erweitert den RoleService um spezifische Permission-Checks
/// für verschiedene Admin-Features und UI-Komponenten
class PermissionService {
  final RoleService _roleService = RoleService();

  /// Admin-Berechtigungen
  
  /// Prüft ob der Benutzer die Benutzerverwaltung aufrufen kann
  bool canAccessUserManagement(UserProfile? profile) {
    return _roleService.isAdmin(profile);
  }

  /// Prüft ob der Benutzer neue Benutzer erstellen kann
  bool canCreateUsers(UserProfile? profile) {
    return _roleService.isAdmin(profile);
  }

  /// Prüft ob der Benutzer Passwörter zurücksetzen kann
  bool canResetPasswords(UserProfile? profile) {
    return _roleService.isAdmin(profile);
  }

  /// Prüft ob der Benutzer alle Benutzer anzeigen kann
  bool canViewAllUsers(UserProfile? profile) {
    return _roleService.isAdmin(profile);
  }

  /// Prüft ob der Benutzer Admin-APIs aufrufen kann
  bool canCallAdminAPIs(UserProfile? profile) {
    return _roleService.isAdmin(profile);
  }

  /// UI-Berechtigungen

  /// Prüft ob der Admin-Tab angezeigt werden soll
  bool shouldShowAdminTab(UserProfile? profile) {
    return _roleService.canAccessAdminFeatures(profile);
  }

  /// Prüft ob Admin-Menüpunkte angezeigt werden sollen
  bool shouldShowAdminMenuItems(UserProfile? profile) {
    return _roleService.canAccessAdminFeatures(profile);
  }

  /// Prüft ob der Benutzer Admin-Dialoge öffnen kann
  bool canOpenAdminDialogs(UserProfile? profile) {
    return _roleService.isAdmin(profile);
  }

  /// Sicherheitsprüfungen

  /// Validiert eine Admin-Aktion vor der Ausführung
  /// 
  /// [profile] Das Benutzerprofil
  /// [action] Die auszuführende Aktion
  /// Gibt einen PermissionResult zurück
  PermissionResult validateAdminAction(UserProfile? profile, AdminAction action) {
    if (profile == null) {
      return PermissionResult.denied('Benutzer nicht angemeldet');
    }

    if (!_roleService.isAdmin(profile)) {
      return PermissionResult.denied('Admin-Berechtigung erforderlich');
    }

    switch (action) {
      case AdminAction.createUser:
        return canCreateUsers(profile) 
          ? PermissionResult.allowed()
          : PermissionResult.denied('Keine Berechtigung zum Erstellen von Benutzern');
      
      case AdminAction.resetPassword:
        return canResetPasswords(profile)
          ? PermissionResult.allowed()
          : PermissionResult.denied('Keine Berechtigung zum Zurücksetzen von Passwörtern');
      
      case AdminAction.viewUsers:
        return canViewAllUsers(profile)
          ? PermissionResult.allowed()
          : PermissionResult.denied('Keine Berechtigung zum Anzeigen aller Benutzer');
      
      case AdminAction.accessUserManagement:
        return canAccessUserManagement(profile)
          ? PermissionResult.allowed()
          : PermissionResult.denied('Keine Berechtigung für Benutzerverwaltung');
    }
  }

  /// Prüft Berechtigungen basierend auf AuthState
  /// 
  /// [authState] Der aktuelle Authentifizierungsstatus
  /// [action] Die zu prüfende Aktion
  PermissionResult checkPermission(AuthState authState, AdminAction action) {
    if (!authState.isAuthenticated) {
      return PermissionResult.denied('Benutzer nicht angemeldet');
    }

    return validateAdminAction(authState.profile, action);
  }

  /// Hilfsmethoden für schnelle Checks

  /// Schnelle Prüfung ob der Benutzer Admin ist
  bool isUserAdmin(UserProfile? profile) {
    return _roleService.isAdmin(profile);
  }

  /// Schnelle Prüfung ob der Benutzer Admin-Features nutzen kann
  bool canUserAccessAdminFeatures(UserProfile? profile) {
    return _roleService.canAccessAdminFeatures(profile);
  }

  /// Gibt eine benutzerfreundliche Fehlermeldung für fehlende Berechtigungen zurück
  String getPermissionDeniedMessage(AdminAction action) {
    switch (action) {
      case AdminAction.createUser:
        return 'Sie haben keine Berechtigung, neue Benutzer zu erstellen. Wenden Sie sich an Ihren Administrator.';
      case AdminAction.resetPassword:
        return 'Sie haben keine Berechtigung, Passwörter zurückzusetzen. Wenden Sie sich an Ihren Administrator.';
      case AdminAction.viewUsers:
        return 'Sie haben keine Berechtigung, alle Benutzer anzuzeigen. Wenden Sie sich an Ihren Administrator.';
      case AdminAction.accessUserManagement:
        return 'Sie haben keine Berechtigung für die Benutzerverwaltung. Wenden Sie sich an Ihren Administrator.';
    }
  }
}

/// Enum für verschiedene Admin-Aktionen
enum AdminAction {
  createUser,
  resetPassword,
  viewUsers,
  accessUserManagement,
}

/// Ergebnis einer Berechtigungsprüfung
class PermissionResult {
  final bool isAllowed;
  final String? message;

  const PermissionResult._(this.isAllowed, this.message);

  /// Berechtigung gewährt
  factory PermissionResult.allowed() {
    return const PermissionResult._(true, null);
  }

  /// Berechtigung verweigert
  factory PermissionResult.denied(String message) {
    return PermissionResult._(false, message);
  }

  /// Gibt true zurück wenn die Berechtigung verweigert wurde
  bool get isDenied => !isAllowed;

  /// Gibt die Fehlermeldung zurück oder einen Standardtext
  String get errorMessage => message ?? 'Zugriff verweigert';
}