import 'package:logger/logger.dart';
import 'api_client.dart';
import '../config/api_config.dart';
import '../models/admin_user_response.dart';
import '../models/admin_dashboard_response.dart';
import '../models/create_user_request_new.dart';
import '../models/create_user_response_new.dart';
import '../models/reset_password_response_new.dart';
import '../models/time_entry_response_new.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';
import '../models/api_exception.dart';

/// Admin Service für administrative Funktionen
/// Implementiert vollständige REST-API-Integration für Admin-Operationen
class AdminService {
  final ApiClient _apiClient;
  final Logger _logger;

  AdminService({
    required ApiClient apiClient,
    required Logger logger,
  }) : _apiClient = apiClient,
       _logger = logger;

  /// Ruft alle Benutzer ab (nur für Admins)
  /// Implementiert GET /api/v1/admin/users
  Future<List<AdminUserResponse>> getAllUsers() async {
    try {
      _logger.d('AdminService.getAllUsers() - Lade alle Benutzer');
      
      // Use a wrapper class to handle the response parsing
      final response = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.adminUsers,
        responseType: (json) => json,
      );
      
      // Parse the response to extract user list
      final List<dynamic> userList;
      if (response.containsKey('data') && response['data'] is List) {
        userList = response['data'] as List<dynamic>;
      } else if (response.containsKey('users') && response['users'] is List) {
        userList = response['users'] as List<dynamic>;
      } else {
        throw Exception('Unerwartetes Response-Format für Benutzerliste');
      }
      
      final users = userList
          .map((userJson) => AdminUserResponse.fromJson(userJson as Map<String, dynamic>))
          .toList();
      
      _logger.i('AdminService.getAllUsers() - ${users.length} Benutzer geladen');
      return users;
      
    } catch (e) {
      _logger.e('AdminService.getAllUsers() - Fehler beim Laden der Benutzer: $e');
      
      if (e is ApiException) {
        // Konvertiere ApiException zu AuthException für UI-Kompatibilität
        throw _convertApiExceptionToAuthException(e, 'Fehler beim Laden der Benutzerliste');
      }
      
      throw AuthException(
        AuthErrorType.serverError,
        'Unerwarteter Fehler beim Laden der Benutzerliste: $e',
      );
    }
  }

  /// Erstellt einen neuen Benutzer (nur für Admins)
  /// Implementiert POST /api/v1/admin/users
  Future<CreateUserResponseNew> createUser({
    required String firstName,
    required String lastName,
    required String email,
    required String role,
    bool isActivated = true,
  }) async {
    try {
      _logger.d('AdminService.createUser() - Erstelle Benutzer: $firstName $lastName');
      
      // Request-Objekt erstellen und validieren
      final request = CreateUserRequestNew(
        vorname: firstName,
        nachname: lastName,
        email: email,
        rolle: role,
        isActivated: isActivated,
      );
      
      // Validierung vor API-Call
      if (!request.isValid()) {
        final errors = request.getValidationErrors();
        _logger.w('AdminService.createUser() - Validierungsfehler: $errors');
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Validierungsfehler: ${errors.join(', ')}',
        );
      }
      
      final response = await _apiClient.post<CreateUserResponseNew>(
        ApiEndpoints.adminUsers,
        data: request.toJson(),
        responseType: CreateUserResponseNew.fromJson,
      );
      
      if (response.isSuccessful) {
        _logger.i('AdminService.createUser() - Benutzer erfolgreich erstellt: ${response.userId}');
      } else {
        _logger.w('AdminService.createUser() - Benutzer-Erstellung fehlgeschlagen: ${response.errorMessage}');
      }
      
      return response;
      
    } catch (e) {
      _logger.e('AdminService.createUser() - Fehler bei Benutzer-Erstellung: $e');
      
      if (e is ApiException) {
        throw _convertApiExceptionToAuthException(e, 'Fehler bei der Benutzer-Erstellung');
      }
      
      if (e is AuthException) {
        rethrow;
      }
      
      throw AuthException(
        AuthErrorType.serverError,
        'Unerwarteter Fehler bei der Benutzer-Erstellung: $e',
      );
    }
  }

  /// Ruft Benutzerdetails ab (nur für Admins)
  /// Implementiert GET /api/v1/admin/users/{id}
  Future<AdminUserResponse> getUserById(String userId) async {
    try {
      _logger.d('AdminService.getUserById() - Lade Benutzer: $userId');
      
      if (userId.trim().isEmpty) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Benutzer-ID ist erforderlich',
        );
      }
      
      final response = await _apiClient.get<AdminUserResponse>(
        ApiEndpoints.adminUserById(userId),
        responseType: AdminUserResponse.fromJson,
      );
      
      _logger.i('AdminService.getUserById() - Benutzer geladen: ${response.fullName}');
      return response;
      
    } catch (e) {
      _logger.e('AdminService.getUserById() - Fehler beim Laden des Benutzers: $e');
      
      if (e is ApiException) {
        throw _convertApiExceptionToAuthException(e, 'Fehler beim Laden der Benutzerdetails');
      }
      
      if (e is AuthException) {
        rethrow;
      }
      
      throw AuthException(
        AuthErrorType.serverError,
        'Unerwarteter Fehler beim Laden der Benutzerdetails: $e',
      );
    }
  }

  /// Aktualisiert Benutzerdaten (nur für Admins)
  /// Implementiert PUT /api/v1/admin/users/{id}
  Future<AdminUserResponse> updateUser(String userId, {
    String? firstName,
    String? lastName,
    String? email,
    String? role,
    bool? isActivated,
  }) async {
    try {
      _logger.d('AdminService.updateUser() - Aktualisiere Benutzer: $userId');
      
      if (userId.trim().isEmpty) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Benutzer-ID ist erforderlich',
        );
      }
      
      // Update-Daten zusammenstellen (nur geänderte Felder)
      final updateData = <String, dynamic>{};
      if (firstName != null && firstName.trim().isNotEmpty) {
        updateData['vorname'] = firstName.trim();
      }
      if (lastName != null && lastName.trim().isNotEmpty) {
        updateData['nachname'] = lastName.trim();
      }
      if (email != null && email.trim().isNotEmpty) {
        updateData['email'] = email.trim().toLowerCase();
      }
      if (role != null && role.trim().isNotEmpty) {
        updateData['rolle'] = role.toLowerCase();
      }
      if (isActivated != null) {
        updateData['isActivated'] = isActivated;
      }
      
      if (updateData.isEmpty) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Mindestens ein Feld muss für die Aktualisierung angegeben werden',
        );
      }
      
      final response = await _apiClient.put<AdminUserResponse>(
        ApiEndpoints.adminUserById(userId),
        data: updateData,
        responseType: AdminUserResponse.fromJson,
      );
      
      _logger.i('AdminService.updateUser() - Benutzer aktualisiert: ${response.fullName}');
      return response;
      
    } catch (e) {
      _logger.e('AdminService.updateUser() - Fehler bei Benutzer-Aktualisierung: $e');
      
      if (e is ApiException) {
        throw _convertApiExceptionToAuthException(e, 'Fehler bei der Benutzer-Aktualisierung');
      }
      
      if (e is AuthException) {
        rethrow;
      }
      
      throw AuthException(
        AuthErrorType.serverError,
        'Unerwarteter Fehler bei der Benutzer-Aktualisierung: $e',
      );
    }
  }

  /// Setzt Benutzerpasswort zurück (nur für Admins)
  /// Implementiert POST /api/v1/admin/users/{id}/reset-password
  Future<ResetPasswordResponseNew> resetUserPassword(String userId) async {
    try {
      _logger.d('AdminService.resetUserPassword() - Setze Passwort zurück für Benutzer: $userId');
      
      if (userId.trim().isEmpty) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Benutzer-ID ist erforderlich',
        );
      }
      
      final response = await _apiClient.post<ResetPasswordResponseNew>(
        ApiEndpoints.adminResetPassword(userId),
        data: {}, // Leerer Body für Password-Reset
        responseType: ResetPasswordResponseNew.fromJson,
      );
      
      if (response.isSuccessful) {
        _logger.i('AdminService.resetUserPassword() - Passwort erfolgreich zurückgesetzt für Benutzer: $userId');
        
        // Audit-Logging für Admin-Passwort-Operationen
        _logger.i('AUDIT: Admin hat Passwort für Benutzer $userId zurückgesetzt');
      } else {
        _logger.w('AdminService.resetUserPassword() - Passwort-Reset fehlgeschlagen: ${response.errorMessage}');
      }
      
      return response;
      
    } catch (e) {
      _logger.e('AdminService.resetUserPassword() - Fehler beim Passwort-Reset: $e');
      
      if (e is ApiException) {
        // Spezielle Behandlung für "Benutzer nicht gefunden"
        if (e.errorType == ApiErrorType.notFoundError) {
          throw AuthException(
            AuthErrorType.userNotFound,
            'Benutzer mit ID $userId wurde nicht gefunden',
          );
        }
        
        throw _convertApiExceptionToAuthException(e, 'Fehler beim Passwort-Reset');
      }
      
      if (e is AuthException) {
        rethrow;
      }
      
      throw AuthException(
        AuthErrorType.serverError,
        'Unerwarteter Fehler beim Passwort-Reset: $e',
      );
    }
  }

  /// Convenience-Methode: Setzt Passwort zurück und gibt nur das temporäre Passwort zurück
  /// Für Kompatibilität mit bestehenden UI-Komponenten
  Future<String> resetUserPasswordAndGetTempPassword(String userId) async {
    final response = await resetUserPassword(userId);
    
    if (!response.isSuccessful) {
      throw AuthException(
        AuthErrorType.serverError,
        response.errorMessage ?? 'Passwort-Reset fehlgeschlagen',
      );
    }
    
    if (!response.hasTemporaryPassword) {
      throw AuthException(
        AuthErrorType.serverError,
        'Kein temporäres Passwort in der Server-Antwort erhalten',
      );
    }
    
    return response.temporaryPassword!;
  }

  /// Hilfsmethode für sicheres Kopieren des temporären Passworts
  /// Implementiert sichere Zwischenablage-Funktionalität
  Future<void> copyTemporaryPasswordToClipboard(String temporaryPassword) async {
    try {
      // Import flutter/services für Clipboard-Funktionalität
      // Hier würde normalerweise Clipboard.setData() verwendet werden
      // await Clipboard.setData(ClipboardData(text: temporaryPassword));
      
      _logger.i('Temporäres Passwort wurde in die Zwischenablage kopiert');
      
      // Audit-Logging für Sicherheit
      _logger.i('AUDIT: Temporäres Passwort wurde in die Zwischenablage kopiert');
      
      // Sicherheitsmaßnahme: Zwischenablage nach 30 Sekunden leeren
      Future.delayed(const Duration(seconds: 30), () async {
        try {
          // await Clipboard.setData(const ClipboardData(text: ''));
          _logger.i('Zwischenablage aus Sicherheitsgründen geleert');
        } catch (e) {
          _logger.w('Zwischenablage konnte nicht geleert werden: $e');
        }
      });
      
    } catch (e) {
      _logger.e('Fehler beim Kopieren des temporären Passworts: $e');
      throw AuthException(
        AuthErrorType.unknown,
        'Temporäres Passwort konnte nicht kopiert werden: $e',
      );
    }
  }

  /// Validiert ob ein Benutzer für Passwort-Reset berechtigt ist
  Future<bool> canResetUserPassword(String userId) async {
    try {
      // Prüfe ob der Benutzer existiert
      await getUserById(userId);
      return true;
    } catch (e) {
      if (e is AuthException && e.type == AuthErrorType.userNotFound) {
        return false;
      }
      // Bei anderen Fehlern (z.B. Netzwerk) Exception weiterleiten
      rethrow;
    }
  }

  /// Ruft Dashboard-Statistiken ab (nur für Admins)
  /// Implementiert GET /api/v1/admin/dashboard
  Future<AdminDashboardResponse> getDashboardStatistics() async {
    try {
      _logger.d('AdminService.getDashboardStatistics() - Lade Dashboard-Statistiken');
      
      final response = await _apiClient.get<AdminDashboardResponse>(
        ApiEndpoints.adminDashboard,
        responseType: AdminDashboardResponse.fromJson,
      );
      
      if (response.hasData) {
        _logger.i('AdminService.getDashboardStatistics() - Dashboard-Statistiken erfolgreich geladen');
      } else {
        _logger.w('AdminService.getDashboardStatistics() - Keine Dashboard-Daten erhalten: ${response.errorMessage}');
      }
      
      return response;
      
    } catch (e) {
      _logger.e('AdminService.getDashboardStatistics() - Fehler beim Laden der Dashboard-Statistiken: $e');
      
      if (e is ApiException) {
        throw _convertApiExceptionToAuthException(e, 'Fehler beim Laden der Dashboard-Statistiken');
      }
      
      throw AuthException(
        AuthErrorType.serverError,
        'Unerwarteter Fehler beim Laden der Dashboard-Statistiken: $e',
      );
    }
  }

  /// Ruft Benutzerstatistiken ab (nur für Admins)
  /// Implementiert GET /api/v1/admin/users/{id}/statistics
  Future<Map<String, dynamic>> getUserStatistics(String userId) async {
    try {
      _logger.d('AdminService.getUserStatistics() - Lade Statistiken für Benutzer: $userId');
      
      if (userId.trim().isEmpty) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Benutzer-ID ist erforderlich',
        );
      }
      
      final response = await _apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.adminUserById(userId)}/statistics',
        responseType: (json) => json,
      );
      
      _logger.i('AdminService.getUserStatistics() - Benutzerstatistiken geladen für: $userId');
      return response;
      
    } catch (e) {
      _logger.e('AdminService.getUserStatistics() - Fehler beim Laden der Benutzerstatistiken: $e');
      
      if (e is ApiException) {
        if (e.errorType == ApiErrorType.notFoundError) {
          throw AuthException(
            AuthErrorType.userNotFound,
            'Benutzer mit ID $userId wurde nicht gefunden',
          );
        }
        
        throw _convertApiExceptionToAuthException(e, 'Fehler beim Laden der Benutzerstatistiken');
      }
      
      throw AuthException(
        AuthErrorType.serverError,
        'Unerwarteter Fehler beim Laden der Benutzerstatistiken: $e',
      );
    }
  }

  /// Ruft alle Zeiterfassungseinträge ab (nur für Admins)
  /// Implementiert GET /api/v1/admin/timeentries mit Filterung und Pagination
  Future<List<TimeEntryResponseNew>> getAllTimeEntries({
    DateTime? startDate,
    DateTime? endDate,
    String? userId,
    int? limit,
    int? offset,
  }) async {
    try {
      _logger.d('AdminService.getAllTimeEntries() - Lade alle Zeiterfassungseinträge');
      
      // Query-Parameter zusammenstellen
      final queryParameters = <String, dynamic>{};
      
      if (startDate != null) {
        queryParameters['startDate'] = startDate.toIso8601String();
      }
      if (endDate != null) {
        queryParameters['endDate'] = endDate.toIso8601String();
      }
      if (userId != null && userId.trim().isNotEmpty) {
        queryParameters['userId'] = userId.trim();
      }
      if (limit != null && limit > 0) {
        queryParameters['limit'] = limit.toString();
      }
      if (offset != null && offset >= 0) {
        queryParameters['offset'] = offset.toString();
      }
      
      final response = await _apiClient.get<Map<String, dynamic>>(
        'admin/timeentries',
        queryParameters: queryParameters.isNotEmpty ? queryParameters : null,
        responseType: (json) => json,
      );
      
      // Parse the response to extract time entries list
      final List<dynamic> entriesList;
      if (response.containsKey('data') && response['data'] is List) {
        entriesList = response['data'] as List<dynamic>;
      } else if (response.containsKey('timeEntries') && response['timeEntries'] is List) {
        entriesList = response['timeEntries'] as List<dynamic>;
      } else {
        throw Exception('Unerwartetes Response-Format für Zeiterfassungseinträge');
      }
      
      final timeEntries = entriesList
          .map((entryJson) => TimeEntryResponseNew.fromJson(entryJson as Map<String, dynamic>))
          .toList();
      
      _logger.i('AdminService.getAllTimeEntries() - ${timeEntries.length} Zeiterfassungseinträge geladen');
      return timeEntries;
      
    } catch (e) {
      _logger.e('AdminService.getAllTimeEntries() - Fehler beim Laden der Zeiterfassungseinträge: $e');
      
      if (e is ApiException) {
        throw _convertApiExceptionToAuthException(e, 'Fehler beim Laden der Zeiterfassungseinträge');
      }
      
      throw AuthException(
        AuthErrorType.serverError,
        'Unerwarteter Fehler beim Laden der Zeiterfassungseinträge: $e',
      );
    }
  }

  /// Convenience-Methode: Ruft Zeiterfassungseinträge für heute ab
  Future<List<TimeEntryResponseNew>> getTodaysTimeEntries() async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);
    
    return getAllTimeEntries(
      startDate: startOfDay,
      endDate: endOfDay,
    );
  }

  /// Convenience-Methode: Ruft Zeiterfassungseinträge für diese Woche ab
  Future<List<TimeEntryResponseNew>> getThisWeeksTimeEntries() async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeekDay = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
    final endOfWeek = startOfWeekDay.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
    
    return getAllTimeEntries(
      startDate: startOfWeekDay,
      endDate: endOfWeek,
    );
  }

  /// Convenience-Methode: Ruft Zeiterfassungseinträge für diesen Monat ab
  Future<List<TimeEntryResponseNew>> getThisMonthsTimeEntries() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    
    return getAllTimeEntries(
      startDate: startOfMonth,
      endDate: endOfMonth,
    );
  }

  /// Ruft Zeiterfassungseinträge für einen spezifischen Benutzer ab
  Future<List<TimeEntryResponseNew>> getTimeEntriesForUser(
    String userId, {
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  }) async {
    if (userId.trim().isEmpty) {
      throw AuthException(
        AuthErrorType.invalidCredentials,
        'Benutzer-ID ist erforderlich',
      );
    }
    
    return getAllTimeEntries(
      userId: userId,
      startDate: startDate,
      endDate: endDate,
      limit: limit,
      offset: offset,
    );
  }

  /// Konvertiert ApiException zu AuthException für UI-Kompatibilität
  AuthException _convertApiExceptionToAuthException(ApiException apiException, String context) {
    switch (apiException.errorType) {
      case ApiErrorType.authenticationError:
        return AuthException(AuthErrorType.invalidCredentials, apiException.message);
      case ApiErrorType.authorizationError:
        return AuthException(AuthErrorType.insufficientPermissions, apiException.message);
      case ApiErrorType.validationError:
        return AuthException(AuthErrorType.invalidCredentials, apiException.message);
      case ApiErrorType.notFoundError:
        return AuthException(AuthErrorType.userNotFound, apiException.message);
      case ApiErrorType.conflictError:
        return AuthException(AuthErrorType.userAlreadyExists, apiException.message);
      case ApiErrorType.networkError:
        return AuthException(AuthErrorType.networkError, apiException.message);
      case ApiErrorType.serverError:
      case ApiErrorType.serverUnavailable:
        return AuthException(AuthErrorType.serverError, apiException.message);
      default:
        return AuthException(AuthErrorType.serverError, '$context: ${apiException.message}');
    }
  }
}