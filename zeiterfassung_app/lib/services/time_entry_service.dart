import 'package:logger/logger.dart';
import 'api_client.dart';
import '../config/api_config.dart';
import '../models/create_time_entry_request.dart';
import '../models/time_entry_response_new.dart';
import '../models/time_entries_response.dart';
import '../models/time_entry_statistics.dart';
import '../models/location_info.dart';
import '../models/api_exception.dart';

/// Time Entry Service für Zeiterfassungs-Operationen
/// Implementiert REST-API-Integration für Zeiterfassungseinträge
class TimeEntryService {
  final ApiClient _apiClient;
  final Logger _logger;

  TimeEntryService({required ApiClient apiClient, required Logger logger})
    : _apiClient = apiClient,
      _logger = logger;

  /// Erstellt einen neuen Zeiterfassungseintrag über REST API
  Future<TimeEntryResponseNew> createTimeEntry({
    required String entryType,
    required DateTime timestamp,
    String? notes,
    LocationInfo? locationInfo,
    String? deviceInfo,
  }) async {
    try {
      // Request-Model erstellen und validieren
      final request = CreateTimeEntryRequest(
        entryType: entryType,
        timestamp: timestamp,
        notes: notes,
        locationInfo: locationInfo,
        deviceInfo: deviceInfo,
      );

      // Validierung der Request-Daten
      if (!request.isValid()) {
        final errors = request.getValidationErrors();
        _logger.w(
          'Validierungsfehler bei TimeEntry-Erstellung: ${errors.join(', ')}',
        );
        throw ArgumentError('Ungültige TimeEntry-Daten: ${errors.join(', ')}');
      }

      // POST-Request an ASP.NET API senden
      final response = await _apiClient.post<TimeEntryResponseNew>(
        ApiEndpoints.timeEntries,
        data: request.toJson(),
        responseType: TimeEntryResponseNew.fromJson,
      );

      _logger.i('TimeEntry erfolgreich erstellt: ${response.id}');

      return response;
    } on ApiException catch (e) {
      _logger.e('API-Fehler beim Erstellen des TimeEntry: ${e.message}');
      rethrow;
    } catch (e) {
      _logger.e('Unerwarteter Fehler beim Erstellen des TimeEntry: $e');
      throw Exception('Unerwarteter Fehler bei der Zeiterfassung: $e');
    }
  }

  /// Ruft Zeiterfassungseinträge über REST API ab
  Future<TimeEntriesResponse> getTimeEntries({
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  }) async {
    try {
      final queryParameters = <String, dynamic>{};

      if (startDate != null) {
        queryParameters['startDate'] = startDate
            .toUtc()
            .toIso8601String()
            .split('T')[0];
      }

      if (endDate != null) {
        queryParameters['endDate'] = endDate.toUtc().toIso8601String().split(
          'T',
        )[0];
      }

      if (limit != null && limit > 0) {
        queryParameters['limit'] = limit.toString();
      }

      if (offset != null && offset >= 0) {
        queryParameters['offset'] = offset.toString();
      }

      // GET-Request an ASP.NET API senden
      final response = await _apiClient.get<TimeEntriesResponse>(
        ApiEndpoints.timeEntries,
        queryParameters: queryParameters,
        responseType: TimeEntriesResponse.fromJson,
      );

      _logger.i(
        'TimeEntries erfolgreich geladen: ${response.entries.length} Einträge',
      );

      return response;
    } on ApiException catch (e) {
      _logger.e('API-Fehler beim Laden der TimeEntries: ${e.message}');
      rethrow;
    } catch (e) {
      _logger.e('Unerwarteter Fehler beim Laden der TimeEntries: $e');
      throw Exception('Unerwarteter Fehler beim Laden der Zeiterfassung: $e');
    }
  }

  /// Convenience-Methode für heutige Zeiterfassungseinträge
  Future<TimeEntriesResponse> getTodayTimeEntries() async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay
        .add(const Duration(days: 1))
        .subtract(const Duration(microseconds: 1));
    return getTimeEntries(startDate: startOfDay, endDate: endOfDay);
  }

  /// Convenience-Methode für wöchentliche Zeiterfassungseinträge
  Future<TimeEntriesResponse> getWeekTimeEntries() async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeekDay = DateTime(
      startOfWeek.year,
      startOfWeek.month,
      startOfWeek.day,
    );
    final endOfWeek = startOfWeekDay
        .add(const Duration(days: 7))
        .subtract(const Duration(microseconds: 1));
    return getTimeEntries(startDate: startOfWeekDay, endDate: endOfWeek);
  }

  /// Convenience-Methode für monatliche Zeiterfassungseinträge
  Future<TimeEntriesResponse> getMonthTimeEntries() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(
      now.year,
      now.month + 1,
      1,
    ).subtract(const Duration(microseconds: 1));
    return getTimeEntries(startDate: startOfMonth, endDate: endOfMonth);
  }

  /// Ruft den letzten Zeiterfassungseintrag ab
  Future<TimeEntryResponseNew?> getLastTimeEntry() async {
    try {
      final response = await _apiClient.get<TimeEntryResponseNew>(
        ApiEndpoints.lastTimeEntry,
        responseType: TimeEntryResponseNew.fromJson,
      );

      _logger.i(
        'Letzter TimeEntry erfolgreich geladen: ${response.actionIcon}  ${response.actionDescription} um ${response.formattedTime}',
      );
      return response;
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        _logger.i('Keine Zeiterfassungseinträge vorhanden');
        return null;
      }
      rethrow;
    } catch (e) {
      _logger.e('Unerwarteter Fehler beim Laden des letzten TimeEntry: $e');
      throw Exception(
        'Unerwarteter Fehler beim Laden des letzten Zeiterfassungseintrags: $e',
      );
    }
  }

  /// Ruft Zeiterfassungsstatistiken ab
  Future<TimeEntryStatistics> getTimeEntryStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final queryParameters = <String, dynamic>{};
      if (startDate != null) {
        queryParameters['startDate'] = startDate
            .toUtc()
            .toIso8601String()
            .split('T')[0];
      }
      if (endDate != null) {
        queryParameters['endDate'] = endDate.toUtc().toIso8601String().split(
          'T',
        )[0];
      }

      final response = await _apiClient.get<TimeEntryStatistics>(
        ApiEndpoints.timeEntryStatistics,
        queryParameters: queryParameters,
        responseType: TimeEntryStatistics.fromJson,
      );

      _logger.i('TimeEntry-Statistiken erfolgreich geladen');
      return response;
    } on ApiException catch (e) {
      _logger.e(
        'API-Fehler beim Laden der TimeEntry-Statistiken: ${e.message}',
      );
      rethrow;
    } catch (e) {
      _logger.e('Unerwarteter Fehler beim Laden der TimeEntry-Statistiken: $e');
      throw Exception('Unerwarteter Fehler beim Laden der Statistiken: $e');
    }
  }

  /// Validiert Zeiterfassungsdaten vor der Übertragung
  Future<bool> validateTimeEntry({
    required String entryType,
    required DateTime timestamp,
  }) async {
    try {
      if (entryType.trim().isEmpty) {
        throw ArgumentError('Entry-Type darf nicht leer sein');
      }

      const validTypes = ['start', 'end', 'pause_start', 'pause_end'];
      if (!validTypes.contains(entryType.toLowerCase())) {
        throw ArgumentError('Ungültiger Entry-Type: $entryType');
      }

      final now = DateTime.now();
      if (timestamp.isAfter(now.add(const Duration(minutes: 5)))) {
        throw ArgumentError('Zeitstempel darf nicht in der Zukunft liegen');
      }

      final lastEntry = await getLastTimeEntry();
      if (lastEntry != null) {
        await _validateBusinessLogic(entryType, timestamp, lastEntry);
      }

      return true;
    } catch (e) {
      _logger.e('Fehler bei TimeEntry-Validierung: $e');
      rethrow;
    }
  }

  /// Interne Geschäftslogik-Validierung
  Future<void> _validateBusinessLogic(
    String entryType,
    DateTime timestamp,
    TimeEntryResponseNew lastEntry,
  ) async {
    switch (entryType.toLowerCase()) {
      case 'start':
        if (lastEntry.entryType.toLowerCase() == 'start') {
          throw ArgumentError('Arbeit wurde bereits gestartet.');
        }
        break;
      case 'end':
        if (lastEntry.entryType.toLowerCase() == 'end') {
          throw ArgumentError('Arbeit wurde bereits beendet.');
        }
        if (lastEntry.entryType.toLowerCase() == 'pause_start') {
          throw ArgumentError('Pause ist aktiv.');
        }
        break;
      case 'pause_start':
        if (lastEntry.entryType.toLowerCase() != 'start') {
          throw ArgumentError(
            'Pause kann nur während aktiver Arbeitszeit gestartet werden.',
          );
        }
        break;
      case 'pause_end':
        if (lastEntry.entryType.toLowerCase() != 'pause_start') {
          throw ArgumentError('Keine aktive Pause vorhanden.');
        }
        break;
    }

    if (timestamp.isBefore(lastEntry.timestamp)) {
      throw ArgumentError('Zeitstempel muss nach dem letzten Eintrag liegen.');
    }
  }
}
