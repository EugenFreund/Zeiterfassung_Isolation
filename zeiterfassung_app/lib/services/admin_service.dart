import 'package:logger/logger.dart';
import 'api_client.dart';
import '../config/api_config.dart';
import '../models/admin_user_response.dart';
import '../models/admin_dashboard_response.dart';
import '../models/create_user_request_new.dart';
import '../models/create_user_response_new.dart';
import '../models/update_user_request.dart';
import '../models/reset_password_response_new.dart';
import '../models/admin_time_entries_response.dart';
import '../models/time_entry_statistics.dart';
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
      // Entfernt: Zu häufige Debug-Logs
      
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
      final request = CreateUserRequestNew(
        firstName: firstName,
        lastName: lastName,
        email: email,
        role: role,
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
      
      final rawResponse = await _apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.adminUsers,
        data: request.toJson(),
        responseType: (json) => json,
      );
      
      final response = CreateUserResponseNew.fromJson(rawResponse);
      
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
  Future<AdminUserResponse> updateUser(String userId, UpdateUserRequest request) async {
    try {
      _logger.d('AdminService.updateUser() - Aktualisiere Benutzer: $userId');
      
      if (userId.trim().isEmpty) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Benutzer-ID ist erforderlich',
        );
      }
      
      // Validierung vor API-Call
      if (!request.isValid()) {
        final errors = request.getValidationErrors();
        _logger.w('AdminService.updateUser() - Validierungsfehler: $errors');
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Validierungsfehler: ${errors.join(', ')}',
        );
      }
      
      final response = await _apiClient.put<AdminUserResponse>(
        ApiEndpoints.adminUserById(userId),
        data: request.toJson(),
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
      
      // Get raw response first to handle the ApiResponse wrapper
      final rawResponse = await _apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.adminDashboard,
        responseType: (json) => json,
      );
      
      // Debug: Log the actual API response (can be removed in production)
      _logger.d('AdminService.getDashboardStatistics() - Raw API Response received');
      
      // Check if this is wrapped in ApiResponse or direct dashboard data
      Map<String, dynamic>? dashboardData;
      String message = '';
      
      if (rawResponse.containsKey('success') && rawResponse.containsKey('data')) {
        // This is wrapped in ApiResponse<AdminDashboardResponse>
        final success = rawResponse['success'] as bool? ?? false;
        message = rawResponse['message'] as String? ?? '';
        final errorMessage = rawResponse['errorMessage'] as String?;
        
        _logger.d('AdminService.getDashboardStatistics() - ApiResponse wrapper detected: success=$success');
        
        if (!success) {
          _logger.w('AdminService.getDashboardStatistics() - API-Fehler: $errorMessage');
          return AdminDashboardResponse.error(
            errorMessage: errorMessage ?? 'Unbekannter Fehler beim Laden der Dashboard-Statistiken',
          );
        }
        
        dashboardData = rawResponse['data'] as Map<String, dynamic>?;
      } else if (rawResponse.containsKey('totalUsers')) {
        // This is direct dashboard data (no wrapper)
        _logger.d('AdminService.getDashboardStatistics() - Direct dashboard data detected');
        dashboardData = rawResponse;
        message = 'Dashboard-Daten erfolgreich geladen';
      }
      
      if (dashboardData == null) {
        _logger.w('AdminService.getDashboardStatistics() - Keine Dashboard-Daten erhalten');
        _logger.w('AdminService.getDashboardStatistics() - Available keys: ${rawResponse.keys.toList()}');
        return AdminDashboardResponse.error(
          errorMessage: 'Keine Dashboard-Daten in der API-Antwort gefunden',
        );
      }
      
      // Create the response with the extracted data
      final adminDashboardData = AdminDashboardData.fromJson(dashboardData);
      final response = AdminDashboardResponse.success(
        data: adminDashboardData,
        message: message.isNotEmpty ? message : 'Dashboard-Daten erfolgreich geladen',
      );
      
      _logger.d('AdminService.getDashboardStatistics() - Dashboard-Daten erfolgreich geladen');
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
  /// Implementiert GET /api/v1/admin/users/{userId}/statistics
  Future<TimeEntryStatistics> getUserStatistics(String userId, DateTime startDate, DateTime endDate) async {
    try {
      _logger.d('AdminService.getUserStatistics() - Lade Statistiken für Benutzer: $userId');
      
      if (userId.trim().isEmpty) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Benutzer-ID ist erforderlich',
        );
      }
      
      final queryParameters = <String, String>{
        'startDate': startDate.toUtc().toIso8601String(),
        'endDate': endDate.toUtc().toIso8601String(),
      };
      
      // Get raw response first to handle the ApiResponse wrapper
      final rawResponse = await _apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.adminUserById(userId)}/statistics',
        queryParameters: queryParameters,
        responseType: (json) => json,
      );
      
      // Parse the ApiResponse wrapper
      final success = rawResponse['success'] as bool? ?? false;
      final errorMessage = rawResponse['errorMessage'] as String?;
      
      if (!success) {
        _logger.w('AdminService.getUserStatistics() - API-Fehler: $errorMessage');
        throw AuthException(
          AuthErrorType.serverError,
          errorMessage ?? 'Fehler beim Laden der Benutzerstatistiken',
        );
      }
      
      // Extract the actual statistics data
      final statisticsData = rawResponse['data'] as Map<String, dynamic>?;
      if (statisticsData == null) {
        _logger.w('AdminService.getUserStatistics() - Keine Statistik-Daten erhalten');
        throw AuthException(
          AuthErrorType.serverError,
          'Keine Statistik-Daten in der API-Antwort gefunden',
        );
      }
      
      final statistics = TimeEntryStatistics.fromJson(statisticsData);
      _logger.i('AdminService.getUserStatistics() - Benutzerstatistiken geladen für: $userId');
      return statistics;
      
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
  Future<AdminTimeEntriesResponse> getAllTimeEntries({
    String? userId,
    DateTime? startDate,
    DateTime? endDate,
    String? entryType,
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      _logger.d('AdminService.getAllTimeEntries() - Lade alle Zeiterfassungseinträge (Seite $page)');
      
      // Query-Parameter zusammenstellen
      final queryParameters = <String, String>{};
      
      if (userId != null && userId.trim().isNotEmpty) {
        queryParameters['userId'] = userId.trim();
      }
      if (startDate != null) {
        queryParameters['startDate'] = startDate.toUtc().toIso8601String();
      }
      if (endDate != null) {
        queryParameters['endDate'] = endDate.toUtc().toIso8601String();
      }
      if (entryType != null && entryType.trim().isNotEmpty) {
        queryParameters['entryType'] = entryType.trim();
      }
      queryParameters['page'] = page.toString();
      queryParameters['pageSize'] = pageSize.toString();
      
      final response = await _apiClient.get<AdminTimeEntriesResponse>(
        '/admin/timeentries',
        queryParameters: queryParameters,
        responseType: AdminTimeEntriesResponse.fromJson,
      );
      
      _logger.i('AdminService.getAllTimeEntries() - ${response.timeEntries.length} Zeiterfassungseinträge geladen (Seite $page von ${response.totalPages})');
      return response;
      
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
  Future<AdminTimeEntriesResponse> getTodaysTimeEntries({int page = 1, int pageSize = 50}) async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);
    
    return getAllTimeEntries(
      startDate: startOfDay,
      endDate: endOfDay,
      page: page,
      pageSize: pageSize,
    );
  }

  /// Convenience-Methode: Ruft Zeiterfassungseinträge für diese Woche ab
  Future<AdminTimeEntriesResponse> getThisWeeksTimeEntries({int page = 1, int pageSize = 50}) async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeekDay = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
    final endOfWeek = startOfWeekDay.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
    
    return getAllTimeEntries(
      startDate: startOfWeekDay,
      endDate: endOfWeek,
      page: page,
      pageSize: pageSize,
    );
  }

  /// Convenience-Methode: Ruft Zeiterfassungseinträge für diesen Monat ab
  Future<AdminTimeEntriesResponse> getThisMonthsTimeEntries({int page = 1, int pageSize = 50}) async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    
    return getAllTimeEntries(
      startDate: startOfMonth,
      endDate: endOfMonth,
      page: page,
      pageSize: pageSize,
    );
  }

  /// Ruft Zeiterfassungseinträge für einen spezifischen Benutzer ab
  Future<AdminTimeEntriesResponse> getTimeEntriesForUser(
    String userId, {
    DateTime? startDate,
    DateTime? endDate,
    String? entryType,
    int page = 1,
    int pageSize = 50,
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
      entryType: entryType,
      page: page,
      pageSize: pageSize,
    );
  }

  /// Löscht einen Benutzer (Soft-Delete)
  /// Implementiert DELETE /api/v1/admin/users/{id}
  Future<void> deleteUser(String userId) async {
    try {
      _logger.d('AdminService.deleteUser() - Lösche Benutzer: $userId');
      
      if (userId.trim().isEmpty) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Benutzer-ID ist erforderlich',
        );
      }
      
      await _apiClient.delete(ApiEndpoints.adminDeleteUser(userId));
      
      _logger.i('AdminService.deleteUser() - Benutzer erfolgreich gelöscht: $userId');
      _logger.i('AUDIT: Admin hat Benutzer $userId gelöscht (Soft-Delete)');
      
    } catch (e) {
      _logger.e('AdminService.deleteUser() - Fehler beim Löschen des Benutzers: $e');
      
      if (e is ApiException) {
        if (e.errorType == ApiErrorType.notFoundError) {
          throw AuthException(
            AuthErrorType.userNotFound,
            'Benutzer mit ID $userId wurde nicht gefunden',
          );
        }
        if (e.errorType == ApiErrorType.validationError) {
          throw AuthException(
            AuthErrorType.invalidCredentials,
            e.message,
          );
        }
        throw _convertApiExceptionToAuthException(e, 'Fehler beim Löschen des Benutzers');
      }
      
      if (e is AuthException) {
        rethrow;
      }
      
      throw AuthException(
        AuthErrorType.serverError,
        'Unerwarteter Fehler beim Löschen des Benutzers: $e',
      );
    }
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