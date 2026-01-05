import '../models/auth_state.dart';
import '../config/service_locator.dart';
import 'auth_service.dart';

/// Service für umfassende Berechtigungsprüfung
/// 
/// Verwendet den AuthService für moderne JWT-basierte Berechtigungsprüfung
/// für verschiedene Admin-Features und UI-Komponenten
class PermissionService {
  AuthService get _authService => ServiceLocator.get<AuthService>();

  /// Admin-Berechtigungen
  
  /// Prüft ob der Benutzer die Benutzerverwaltung aufrufen kann
  Future<bool> canAccessUserManagement() async {
    return await _authService.hasPermissionFor('admin_users');
  }

  /// Prüft ob der Benutzer neue Benutzer erstellen kann
  Future<bool> canCreateUsers() async {
    return await _authService.hasPermissionFor('create_user');
  }

  /// Prüft ob der Benutzer Passwörter zurücksetzen kann
  Future<bool> canResetPasswords() async {
    return await _authService.hasPermissionFor('reset_password');
  }

  /// Prüft ob der Benutzer alle Benutzer anzeigen kann
  Future<bool> canViewAllUsers() async {
    return await _authService.hasPermissionFor('admin_users');
  }

  /// Prüft ob der Benutzer Admin-APIs aufrufen kann
  Future<bool> canCallAdminAPIs() async {
    return await _authService.hasPermissionFor('admin');
  }

  /// UI-Berechtigungen

  /// Prüft ob der Admin-Tab angezeigt werden soll
  Future<bool> shouldShowAdminTab() async {
    return await _authService.isCurrentUserAdmin();
  }

  /// Prüft ob Admin-Menüpunkte angezeigt werden sollen
  Future<bool> shouldShowAdminMenuItems() async {
    return await _authService.isCurrentUserAdmin();
  }

  /// Prüft ob der Benutzer Admin-Dialoge öffnen kann
  Future<bool> canOpenAdminDialogs() async {
    return await _authService.isCurrentUserAdmin();
  }

  /// Sicherheitsprüfungen

  /// Validiert eine Admin-Aktion vor der Ausführung
  /// 
  /// [action] Die auszuführende Aktion
  /// Gibt einen PermissionResult zurück
  Future<PermissionResult> validateAdminAction(AdminAction action) async {
    final isAuthenticated = await _authService.isAuthenticated();
    if (!isAuthenticated) {
      return PermissionResult.denied('Benutzer nicht angemeldet');
    }

    final isAdmin = await _authService.isCurrentUserAdmin();
    if (!isAdmin) {
      return PermissionResult.denied('Admin-Berechtigung erforderlich');
    }

    switch (action) {
      case AdminAction.createUser:
        final canCreate = await canCreateUsers();
        return canCreate 
          ? PermissionResult.allowed()
          : PermissionResult.denied('Keine Berechtigung zum Erstellen von Benutzern');
      
      case AdminAction.resetPassword:
        final canReset = await canResetPasswords();
        return canReset
          ? PermissionResult.allowed()
          : PermissionResult.denied('Keine Berechtigung zum Zurücksetzen von Passwörtern');
      
      case AdminAction.viewUsers:
        final canView = await canViewAllUsers();
        return canView
          ? PermissionResult.allowed()
          : PermissionResult.denied('Keine Berechtigung zum Anzeigen aller Benutzer');
      
      case AdminAction.accessUserManagement:
        final canAccess = await canAccessUserManagement();
        return canAccess
          ? PermissionResult.allowed()
          : PermissionResult.denied('Keine Berechtigung für Benutzerverwaltung');
    }
  }

  /// Prüft Berechtigungen basierend auf AuthState
  /// 
  /// [authState] Der aktuelle Authentifizierungsstatus
  /// [action] Die zu prüfende Aktion
  Future<PermissionResult> checkPermission(AuthState authState, AdminAction action) async {
    if (!authState.isAuthenticated) {
      return PermissionResult.denied('Benutzer nicht angemeldet');
    }

    return await validateAdminAction(action);
  }

  /// Hilfsmethoden für schnelle Checks

  /// Schnelle Prüfung ob der Benutzer Admin ist
  Future<bool> isUserAdmin() async {
    return await _authService.isCurrentUserAdmin();
  }

  /// Schnelle Prüfung ob der Benutzer Admin-Features nutzen kann
  Future<bool> canUserAccessAdminFeatures() async {
    return await _authService.isCurrentUserAdmin();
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