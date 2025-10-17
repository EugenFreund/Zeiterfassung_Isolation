import '../models/admin_user.dart';
import '../models/create_user_request.dart';
import '../models/create_user_response.dart';
import 'network_service.dart';

/// Service für administrative Funktionen
/// 
/// Stellt Methoden für Benutzerverwaltung, Passwort-Reset und
/// andere administrative Aufgaben zur Verfügung
class AdminService {
  final NetworkService _networkService;

  AdminService({
    required NetworkService networkService,
  }) : _networkService = networkService;

  /// Lädt alle Benutzer vom Backend
  /// 
  /// Gibt eine Liste aller Benutzer mit Rollen und Status zurück
  /// Wirft AuthException bei Fehlern
  Future<List<AdminUser>> getAllUsers(String adminId) async {
    return await _networkService.getAllUsers(adminId);
  }

  /// Setzt das Passwort eines Benutzers zurück
  /// 
  /// Generiert ein neues temporäres Passwort für den angegebenen Benutzer
  /// Gibt das temporäre Passwort bei Erfolg zurück
  /// Wirft AuthException bei Fehlern
  Future<String> resetUserPassword(String userId, String adminId) async {
    return await _networkService.resetUserPassword(userId, adminId);
  }

  /// Erstellt einen neuen Benutzer
  /// 
  /// Sendet eine Anfrage zur Benutzer-Erstellung an das Backend
  /// Gibt CreateUserResponse mit Benutzer-ID und temporärem Passwort zurück
  /// Wirft AuthException bei Fehlern
  Future<CreateUserResponse> createUser(CreateUserRequest request) async {
    return await _networkService.createUser(request);
  }

  /// Prüft ob eine Internetverbindung verfügbar ist
  Future<bool> isConnected() async {
    return await _networkService.isConnected();
  }
}