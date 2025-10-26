import '../models/user_profile.dart';

/// Service für Rollen-Management und Berechtigungsprüfung
/// 
/// Verwaltet Benutzerrollen und prüft Berechtigungen für verschiedene Features
class RoleService {
  /// Verfügbare Rollen im System
  static const String adminRole = 'admin';
  static const String userRole = 'user';

  /// Prüft ob der Benutzer Admin-Rechte hat
  /// 
  /// [profile] Das Benutzerprofil zur Prüfung
  /// Gibt true zurück wenn der Benutzer die Admin-Rolle hat
  bool isAdmin(UserProfile? profile) {
    if (profile == null) return false;
    
    // Prüfe sowohl die Rolle als auch das isAdmin Flag aus der Login-Response
    // Die API kann inkonsistente Daten senden (role="user" aber isAdmin=true)
    return profile.role == adminRole || profile.isAdmin == true;
  }

  /// Prüft ob der Benutzer auf Admin-Features zugreifen kann
  /// 
  /// [profile] Das Benutzerprofil zur Prüfung
  /// Gibt true zurück wenn der Benutzer Admin-Features nutzen darf
  bool canAccessAdminFeatures(UserProfile? profile) {
    return isAdmin(profile);
  }

  /// Gibt alle verfügbaren Rollen zurück
  /// 
  /// Gibt eine Liste aller im System verfügbaren Rollen zurück
  List<String> getAvailableRoles() {
    return [adminRole, userRole];
  }

  /// Validiert ob eine Rolle gültig ist
  /// 
  /// [rolle] Die zu prüfende Rolle
  /// Gibt true zurück wenn die Rolle gültig ist
  bool isValidRole(String rolle) {
    return getAvailableRoles().contains(rolle);
  }

  /// Gibt die Standard-Rolle zurück
  /// 
  /// Gibt die Rolle zurück, die neuen Benutzern standardmäßig zugewiesen wird
  String getDefaultRole() {
    return userRole;
  }
}