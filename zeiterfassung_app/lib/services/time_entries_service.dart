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
  /// Sendet mitarbeiterId und optionale Filter zur Abfrage
  /// Gibt TimeEntryResponse zurück oder wirft AuthException bei Fehlern
  Future<TimeEntryResponse> getTimeEntries({
    required String mitarbeiterId,
    String? startDate,
    String? endDate,
    int? limit,
  }) async {
    try {
      // Validiere mitarbeiterId
      if (mitarbeiterId.trim().isEmpty) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Mitarbeiter-ID ist erforderlich',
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
        mitarbeiterId: mitarbeiterId,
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
  /// Convenience-Methode für die häufigste Abfrage
  Future<TimeEntryResponse> getRecentTimeEntries(String mitarbeiterId) async {
    return getTimeEntries(
      mitarbeiterId: mitarbeiterId,
      limit: 20,
    );
  }

  /// Lädt Zeiteinträge für einen bestimmten Zeitraum
  /// 
  /// Convenience-Methode für Datumsbereich-Abfragen
  Future<TimeEntryResponse> getTimeEntriesForDateRange({
    required String mitarbeiterId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final startDateStr = startDate.toIso8601String().split('T')[0];
    final endDateStr = endDate.toIso8601String().split('T')[0];

    return getTimeEntries(
      mitarbeiterId: mitarbeiterId,
      startDate: startDateStr,
      endDate: endDateStr,
      limit: 100,
    );
  }

  /// Lädt Zeiteinträge für heute
  /// 
  /// Convenience-Methode für heutige Einträge
  Future<TimeEntryResponse> getTodayTimeEntries(String mitarbeiterId) async {
    final today = DateTime.now();
    final todayStr = today.toIso8601String().split('T')[0];

    return getTimeEntries(
      mitarbeiterId: mitarbeiterId,
      startDate: todayStr,
      endDate: todayStr,
      limit: 20,
    );
  }

  /// Lädt Zeiteinträge für diese Woche
  /// 
  /// Convenience-Methode für wöchentliche Übersicht
  Future<TimeEntryResponse> getWeekTimeEntries(String mitarbeiterId) async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    return getTimeEntriesForDateRange(
      mitarbeiterId: mitarbeiterId,
      startDate: startOfWeek,
      endDate: endOfWeek,
    );
  }
}