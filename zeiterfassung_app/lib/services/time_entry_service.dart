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

  TimeEntryService({
    required ApiClient apiClient,
    required Logger logger,
  }) : _apiClient = apiClient,
       _logger = logger;

  /// Erstellt einen neuen Zeiterfassungseintrag über REST API
  /// 
  /// Sendet POST-Request an /api/v1/timeentries mit JWT-Authentifizierung
  /// Validiert Request-Daten vor dem Senden
  /// 
  /// Throws [ApiException] bei Netzwerk- oder Server-Fehlern
  /// Throws [ArgumentError] bei ungültigen Eingabedaten
  Future<TimeEntryResponseNew> createTimeEntry({
    required String entryType,
    required DateTime timestamp,
    String? notes,
    LocationInfo? locationInfo,
    String? deviceInfo,
  }) async {
    _logger.d('TimeEntryService.createTimeEntry() - Erstelle Zeiterfassungseintrag');
    _logger.d('  EntryType: $entryType');
    _logger.d('  Timestamp: $timestamp');
    _logger.d('  Notes: $notes');
    _logger.d('  HasLocation: ${locationInfo != null}');
    _logger.d('  DeviceInfo: $deviceInfo');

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
        _logger.w('Validierungsfehler bei TimeEntry-Erstellung: ${errors.join(', ')}');
        throw ArgumentError('Ungültige TimeEntry-Daten: ${errors.join(', ')}');
      }

      _logger.i('Sende TimeEntry-Request an API: ${ApiEndpoints.timeEntries}');

      // POST-Request an ASP.NET API senden
      final response = await _apiClient.post<TimeEntryResponseNew>(
        ApiEndpoints.timeEntries,
        data: request.toJson(),
        responseType: TimeEntryResponseNew.fromJson,
      );

      _logger.i('TimeEntry erfolgreich erstellt: ${response.id}');
      _logger.d('  Response: ${response.toString()}');

      return response;

    } on ApiException catch (e) {
      _logger.e('API-Fehler beim Erstellen des TimeEntry: ${e.message}');
      _logger.e('  Status-Code: ${e.statusCode}');
      _logger.e('  Error-Type: ${e.errorType}');
      
      // Spezifische Fehlerbehandlung für verschiedene Szenarien
      if (e.statusCode == 400) {
        // Validierungsfehler vom Server
        final validationMessage = e.validationErrors?.entries
            .map((entry) => '${entry.key}: ${entry.value.join(', ')}')
            .join('; ') ?? e.message;
        throw ArgumentError('Validierungsfehler: $validationMessage');
      } else if (e.statusCode == 401) {
        // Authentifizierungsfehler
        throw Exception('Authentifizierung fehlgeschlagen - bitte erneut anmelden');
      } else if (e.statusCode == 403) {
        // Autorisierungsfehler
        throw Exception('Keine Berechtigung für Zeiterfassung');
      } else {
        // Allgemeine API-Fehler
        throw Exception('Zeiterfassung fehlgeschlagen: ${e.message}');
      }

    } on ArgumentError {
      // Validierungsfehler weiterleiten
      rethrow;
    } catch (e) {
      _logger.e('Unerwarteter Fehler beim Erstellen des TimeEntry: $e');
      throw Exception('Unerwarteter Fehler bei der Zeiterfassung: $e');
    }
  }

  /// Ruft Zeiterfassungseinträge über REST API ab
  /// 
  /// Sendet GET-Request an /api/v1/timeentries mit Query-Parametern
  /// Unterstützt Datumsfilterung und Pagination
  /// 
  /// [startDate] - Startdatum für Filterung (optional)
  /// [endDate] - Enddatum für Filterung (optional)
  /// [limit] - Maximale Anzahl Einträge (optional, Standard: 50)
  /// [offset] - Anzahl zu überspringender Einträge für Pagination (optional)
  /// 
  /// Returns [TimeEntriesResponse] mit Liste der Zeiterfassungseinträge
  /// Throws [ApiException] bei Netzwerk- oder Server-Fehlern
  Future<TimeEntriesResponse> getTimeEntries({
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  }) async {
    _logger.d('TimeEntryService.getTimeEntries() - Lade Zeiterfassungseinträge');
    _logger.d('  StartDate: $startDate');
    _logger.d('  EndDate: $endDate');
    _logger.d('  Limit: $limit');
    _logger.d('  Offset: $offset');

    try {
      // Query-Parameter für API-Request erstellen
      final queryParameters = <String, dynamic>{};
      
      if (startDate != null) {
        queryParameters['startDate'] = startDate.toUtc().toIso8601String().split('T')[0];
      }
      
      if (endDate != null) {
        queryParameters['endDate'] = endDate.toUtc().toIso8601String().split('T')[0];
      }
      
      if (limit != null && limit > 0) {
        queryParameters['limit'] = limit.toString();
      }
      
      if (offset != null && offset >= 0) {
        queryParameters['offset'] = offset.toString();
      }

      _logger.i('Sende TimeEntries-Request an API: ${ApiEndpoints.timeEntries}');
      _logger.d('  Query-Parameter: $queryParameters');

      // GET-Request an ASP.NET API senden
      final response = await _apiClient.get<TimeEntriesResponse>(
        ApiEndpoints.timeEntries,
        queryParameters: queryParameters,
        responseType: TimeEntriesResponse.fromJson,
      );

      _logger.i('TimeEntries erfolgreich geladen: ${response.entries.length} Einträge');
      _logger.d('  Total Count: ${response.totalCount}');
      _logger.d('  Page: ${response.pageNumber}/${response.totalPages}');

      return response;

    } on ApiException catch (e) {
      _logger.e('API-Fehler beim Laden der TimeEntries: ${e.message}');
      _logger.e('  Status-Code: ${e.statusCode}');
      
      // Spezifische Fehlerbehandlung
      if (e.statusCode == 401) {
        throw Exception('Authentifizierung fehlgeschlagen - bitte erneut anmelden');
      } else if (e.statusCode == 403) {
        throw Exception('Keine Berechtigung zum Anzeigen der Zeiterfassung');
      } else if (e.statusCode == 400) {
        throw ArgumentError('Ungültige Filter-Parameter: ${e.message}');
      } else {
        throw Exception('Zeiterfassung konnte nicht geladen werden: ${e.message}');
      }

    } catch (e) {
      _logger.e('Unerwarteter Fehler beim Laden der TimeEntries: $e');
      throw Exception('Unerwarteter Fehler beim Laden der Zeiterfassung: $e');
    }
  }

  /// Convenience-Methode für heutige Zeiterfassungseinträge
  /// 
  /// Lädt alle Einträge für den aktuellen Tag
  /// Returns [TimeEntriesResponse] mit heutigen Einträgen
  Future<TimeEntriesResponse> getTodayTimeEntries() async {
    _logger.d('TimeEntryService.getTodayTimeEntries() - Lade heutige Einträge');
    
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1)).subtract(const Duration(microseconds: 1));
    
    return getTimeEntries(
      startDate: startOfDay,
      endDate: endOfDay,
    );
  }

  /// Convenience-Methode für wöchentliche Zeiterfassungseinträge
  /// 
  /// Lädt alle Einträge für die aktuelle Woche (Montag bis Sonntag)
  /// Returns [TimeEntriesResponse] mit wöchentlichen Einträgen
  Future<TimeEntriesResponse> getWeekTimeEntries() async {
    _logger.d('TimeEntryService.getWeekTimeEntries() - Lade wöchentliche Einträge');
    
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeekDay = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
    final endOfWeek = startOfWeekDay.add(const Duration(days: 7)).subtract(const Duration(microseconds: 1));
    
    return getTimeEntries(
      startDate: startOfWeekDay,
      endDate: endOfWeek,
    );
  }

  /// Convenience-Methode für monatliche Zeiterfassungseinträge
  /// 
  /// Lädt alle Einträge für den aktuellen Monat
  /// Returns [TimeEntriesResponse] mit monatlichen Einträgen
  Future<TimeEntriesResponse> getMonthTimeEntries() async {
    _logger.d('TimeEntryService.getMonthTimeEntries() - Lade monatliche Einträge');
    
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1).subtract(const Duration(microseconds: 1));
    
    return getTimeEntries(
      startDate: startOfMonth,
      endDate: endOfMonth,
    );
  }

  /// Ruft den letzten Zeiterfassungseintrag ab
  /// 
  /// Sendet GET-Request an /api/v1/timeentries/last
  /// Wird verwendet um den aktuellen Arbeitsstatus zu ermitteln
  /// 
  /// Returns [TimeEntryResponseNew] oder null wenn keine Einträge vorhanden
  /// Throws [ApiException] bei Netzwerk- oder Server-Fehlern
  Future<TimeEntryResponseNew?> getLastTimeEntry() async {
    _logger.d('TimeEntryService.getLastTimeEntry() - Lade letzten Zeiterfassungseintrag');

    try {
      _logger.i('Sende LastTimeEntry-Request an API: ${ApiEndpoints.lastTimeEntry}');

      // GET-Request an ASP.NET API senden
      final response = await _apiClient.get<TimeEntryResponseNew>(
        ApiEndpoints.lastTimeEntry,
        responseType: TimeEntryResponseNew.fromJson,
      );

      _logger.i('Letzter TimeEntry erfolgreich geladen: ${response.id}');
      _logger.d('  EntryType: ${response.entryType}');
      _logger.d('  Timestamp: ${response.timestamp}');

      return response;

    } on ApiException catch (e) {
      _logger.e('API-Fehler beim Laden des letzten TimeEntry: ${e.message}');
      
      // 404 bedeutet keine Einträge vorhanden - das ist normal
      if (e.statusCode == 404) {
        _logger.i('Keine Zeiterfassungseinträge vorhanden');
        return null;
      }
      
      // Andere Fehler behandeln
      if (e.statusCode == 401) {
        throw Exception('Authentifizierung fehlgeschlagen - bitte erneut anmelden');
      } else if (e.statusCode == 403) {
        throw Exception('Keine Berechtigung zum Anzeigen der Zeiterfassung');
      } else {
        throw Exception('Letzter Zeiterfassungseintrag konnte nicht geladen werden: ${e.message}');
      }

    } catch (e) {
      _logger.e('Unerwarteter Fehler beim Laden des letzten TimeEntry: $e');
      throw Exception('Unerwarteter Fehler beim Laden des letzten Zeiterfassungseintrags: $e');
    }
  }

  /// Ruft Zeiterfassungsstatistiken ab
  /// 
  /// Sendet GET-Request an /api/v1/timeentries/statistics
  /// Liefert aggregierte Daten für Analysen und Übersichten
  /// 
  /// [startDate] - Startdatum für Statistik-Berechnung (optional)
  /// [endDate] - Enddatum für Statistik-Berechnung (optional)
  /// 
  /// Returns [TimeEntryStatistics] mit aggregierten Daten
  /// Throws [ApiException] bei Netzwerk- oder Server-Fehlern
  Future<TimeEntryStatistics> getTimeEntryStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    _logger.d('TimeEntryService.getTimeEntryStatistics() - Lade Zeiterfassungsstatistiken');
    _logger.d('  StartDate: $startDate');
    _logger.d('  EndDate: $endDate');

    try {
      // Query-Parameter für API-Request erstellen
      final queryParameters = <String, dynamic>{};
      
      if (startDate != null) {
        queryParameters['startDate'] = startDate.toUtc().toIso8601String().split('T')[0];
      }
      
      if (endDate != null) {
        queryParameters['endDate'] = endDate.toUtc().toIso8601String().split('T')[0];
      }

      _logger.i('Sende TimeEntryStatistics-Request an API: ${ApiEndpoints.timeEntryStatistics}');
      _logger.d('  Query-Parameter: $queryParameters');

      // GET-Request an ASP.NET API senden
      final response = await _apiClient.get<TimeEntryStatistics>(
        ApiEndpoints.timeEntryStatistics,
        queryParameters: queryParameters,
        responseType: TimeEntryStatistics.fromJson,
      );

      _logger.i('TimeEntry-Statistiken erfolgreich geladen');
      _logger.d('  Total Hours: ${response.totalHours}');
      _logger.d('  Total Days: ${response.totalDays}');
      _logger.d('  Average Hours: ${response.averageHoursPerDay}');

      return response;

    } on ApiException catch (e) {
      _logger.e('API-Fehler beim Laden der TimeEntry-Statistiken: ${e.message}');
      
      // Spezifische Fehlerbehandlung
      if (e.statusCode == 401) {
        throw Exception('Authentifizierung fehlgeschlagen - bitte erneut anmelden');
      } else if (e.statusCode == 403) {
        throw Exception('Keine Berechtigung zum Anzeigen der Statistiken');
      } else if (e.statusCode == 400) {
        throw ArgumentError('Ungültige Parameter für Statistik-Berechnung: ${e.message}');
      } else {
        throw Exception('Statistiken konnten nicht geladen werden: ${e.message}');
      }

    } catch (e) {
      _logger.e('Unerwarteter Fehler beim Laden der TimeEntry-Statistiken: $e');
      throw Exception('Unerwarteter Fehler beim Laden der Statistiken: $e');
    }
  }

  /// Validiert Zeiterfassungsdaten vor der Übertragung
  /// 
  /// Prüft Geschäftslogik-Regeln wie:
  /// - Keine doppelten Start/End-Einträge
  /// - Logische Reihenfolge der Einträge
  /// - Zeitstempel-Validierung
  /// 
  /// [entryType] - Art des Zeiterfassungseintrags
  /// [timestamp] - Zeitstempel des Eintrags
  /// 
  /// Returns true wenn Validierung erfolgreich
  /// Throws [ArgumentError] bei Validierungsfehlern
  Future<bool> validateTimeEntry({
    required String entryType,
    required DateTime timestamp,
  }) async {
    _logger.d('TimeEntryService.validateTimeEntry() - Validiere Zeiterfassungseintrag');
    _logger.d('  EntryType: $entryType');
    _logger.d('  Timestamp: $timestamp');

    try {
      // Grundlegende Validierung
      if (entryType.trim().isEmpty) {
        throw ArgumentError('Entry-Type darf nicht leer sein');
      }

      // Gültige Entry-Types prüfen
      const validTypes = ['start', 'end', 'pause_start', 'pause_end'];
      if (!validTypes.contains(entryType.toLowerCase())) {
        throw ArgumentError('Ungültiger Entry-Type: $entryType. Erlaubt: ${validTypes.join(', ')}');
      }

      // Zeitstempel-Validierung
      final now = DateTime.now();
      if (timestamp.isAfter(now.add(const Duration(minutes: 5)))) {
        throw ArgumentError('Zeitstempel darf nicht mehr als 5 Minuten in der Zukunft liegen');
      }

      // Geschäftslogik-Validierung mit letztem Eintrag
      final lastEntry = await getLastTimeEntry();
      if (lastEntry != null) {
        await _validateBusinessLogic(entryType, timestamp, lastEntry);
      }

      _logger.i('TimeEntry-Validierung erfolgreich');
      return true;

    } on ArgumentError {
      // Validierungsfehler weiterleiten
      rethrow;
    } catch (e) {
      _logger.e('Fehler bei TimeEntry-Validierung: $e');
      throw ArgumentError('Validierung fehlgeschlagen: $e');
    }
  }

  /// Interne Geschäftslogik-Validierung
  Future<void> _validateBusinessLogic(
    String entryType,
    DateTime timestamp,
    TimeEntryResponseNew lastEntry,
  ) async {
    _logger.d('Validiere Geschäftslogik gegen letzten Eintrag: ${lastEntry.entryType}');

    // Prüfe logische Reihenfolge
    switch (entryType.toLowerCase()) {
      case 'start':
        if (lastEntry.entryType.toLowerCase() == 'start') {
          throw ArgumentError('Arbeit wurde bereits gestartet. Bitte beende zuerst die aktuelle Arbeitszeit.');
        }
        break;
      
      case 'end':
        if (lastEntry.entryType.toLowerCase() == 'end') {
          throw ArgumentError('Arbeit wurde bereits beendet. Bitte starte zuerst eine neue Arbeitszeit.');
        }
        if (lastEntry.entryType.toLowerCase() == 'pause_start') {
          throw ArgumentError('Pause ist aktiv. Bitte beende zuerst die Pause.');
        }
        break;
      
      case 'pause_start':
        if (lastEntry.entryType.toLowerCase() != 'start') {
          throw ArgumentError('Pause kann nur während aktiver Arbeitszeit gestartet werden.');
        }
        break;
      
      case 'pause_end':
        if (lastEntry.entryType.toLowerCase() != 'pause_start') {
          throw ArgumentError('Keine aktive Pause vorhanden.');
        }
        break;
    }

    // Prüfe Zeitstempel-Reihenfolge
    if (timestamp.isBefore(lastEntry.timestamp)) {
      throw ArgumentError('Zeitstempel muss nach dem letzten Eintrag liegen (${lastEntry.timestamp})');
    }

    // Prüfe maximale Arbeitszeit (z.B. 12 Stunden)
    if (entryType.toLowerCase() == 'end' && lastEntry.entryType.toLowerCase() == 'start') {
      final workDuration = timestamp.difference(lastEntry.timestamp);
      if (workDuration.inHours > 12) {
        throw ArgumentError('Arbeitszeit darf 12 Stunden nicht überschreiten');
      }
    }
  }
}