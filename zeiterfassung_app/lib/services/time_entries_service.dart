import '../models/time_entries_request.dart';
import '../models/time_entry_response.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';
import 'network_service.dart';

/// Service für Zeiteinträge-Verwaltung
/// 
/// Lädt und verwaltet Zeiteinträge von der Backend-API
class TimeEntriesService {
  final NetworkService _networkService;

  TimeEntriesService({
    required NetworkService networkService,
  }) : _networkService = networkService;

  /// Lädt Zeiteinträge für einen Benutzer
  /// 
  /// Sendet userId und optionale Filter zur Abfrage
  /// Gibt TimeEntryResponse zurück oder wirft AuthException bei Fehlern
  Future<TimeEntryResponse> getTimeEntries({
    required String userId,
    String? startDate,
    String? endDate,
    int? limit,
  }) async {
    try {
      // Validiere userId
      if (userId.trim().isEmpty) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'User-ID ist erforderlich',
        );
      }

      // Prüfe Internetverbindung
      final isConnected = await _networkService.isConnected();
      if (!isConnected) {
        throw AuthException(
          AuthErrorType.networkError,
          'Keine Internetverbindung verfügbar',
        );
      }

      // Erstelle Request
      final request = TimeEntriesRequest(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
        limit: limit ?? 50,
      );

      // Lade Zeiteinträge über Backend
      final response = await _networkService.getTimeEntries(request);

      return response;
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Fehler beim Laden der Zeiteinträge',
        e,
      );
    }
  }

  /// Lädt die letzten Zeiteinträge für einen Benutzer
  /// 


  /// Lädt Zeiteinträge für einen bestimmten Zeitraum
  /// 
  /// Convenience-Methode für Datumsbereich-Abfragen
  Future<TimeEntryResponse> getTimeEntriesForDateRange({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final startDateStr = startDate.toIso8601String().split('T')[0];
    final endDateStr = endDate.toIso8601String().split('T')[0];

    return getTimeEntries(
      userId: userId,
      startDate: startDateStr,
      endDate: endDateStr,
      limit: 100,
    );
  }

  /// Lädt Zeiteinträge für heute
  /// 
  /// Convenience-Methode für heutige Einträge
  Future<TimeEntryResponse> getTodayTimeEntries(String userId) async {
    final today = DateTime.now();
    final todayStr = today.toIso8601String().split('T')[0];

    return getTimeEntries(
      userId: userId,
      startDate: todayStr,
      endDate: todayStr,
      limit: 20,
    );
  }

  /// Lädt Zeiteinträge für diese Woche
  /// 
  /// Convenience-Methode für wöchentliche Übersicht
  Future<TimeEntryResponse> getWeekTimeEntries(String userId) async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    return getTimeEntriesForDateRange(
      userId: userId,
      startDate: startOfWeek,
      endDate: endOfWeek,
    );
  }
}