import 'dart:collection';
import 'package:logger/logger.dart';
import '../models/action_type.dart';
import '../models/work_status.dart';
import '../models/location_info.dart';
import '../utils/time_utils.dart';
import 'storage_service.dart';
import 'gps_service.dart';
import 'time_entry_service.dart';
import '../models/api_exception.dart';

class _ActionQueueItem {
  final ActionType action;
  final Function()? onSuccess;
  final Function()? onFailure;

  _ActionQueueItem(this.action, this.onSuccess, this.onFailure);
}

class TimeService {
  final StorageService _storageService;
  final GPSService _gpsService;
  final TimeEntryService _timeEntryService;
  final Future<String> Function() getUserId;
  final Logger _logger;

  final Queue<_ActionQueueItem> _actionQueue = Queue();
  bool _isProcessingQueue = false;

  TimeService({
    required StorageService storageService,
    required GPSService gpsService,
    required TimeEntryService timeEntryService,
    required this.getUserId,
    required Logger logger,
  }) : _storageService = storageService,
       _gpsService = gpsService,
       _timeEntryService = timeEntryService,
       _logger = logger;

  /// Zeichnet eine Aktion auf (kommen, gehen, pauseStart, pauseEnd)
  Future<void> recordAction(
    ActionType action, {
    Function()? onBackgroundSyncComplete,
    Function()? onBackgroundSyncFailed,
  }) async {
    // WorkStatus SOFORT aktualisieren (User kann sofort weiterarbeiten)
    await _updateWorkStatus(action);

    // Aktion zur Queue hinzufügen
    _actionQueue.add(
      _ActionQueueItem(
        action,
        onBackgroundSyncComplete,
        onBackgroundSyncFailed,
      ),
    );

    // Queue-Verarbeitung starten (falls nicht bereits läuft)
    _processQueue();
  }

  /// Verarbeitet die Action-Queue sequenziell
  void _processQueue() async {
    // Verhindere parallele Verarbeitung
    if (_isProcessingQueue) return;
    _isProcessingQueue = true;

    try {
      while (_actionQueue.isNotEmpty) {
        final item = _actionQueue.removeFirst();
        try {
          await _processActionInBackground(item);
        } catch (e) {
          // Bei Fehlern die Queue-Verarbeitung sofort stoppen
          // Die verbleibenden Elemente bleiben in der Queue für den nächsten Versuch
          _logger.e('Fehler bei Queue-Verarbeitung. Stoppe Queue: $e');
          break;
        }
      }
    } finally {
      _isProcessingQueue = false;
    }
  }

  /// Verarbeitet eine einzelne Aktion komplett im Hintergrund
  Future<void> _processActionInBackground(_ActionQueueItem item) async {
    try {
      // GPS-Koordinaten abrufen (kann 1-2 Sekunden dauern)
      final locationInfo = await _gpsService.getCurrentLocation();

      // Direkt über neue API senden
      await _sendTimeEntryAsync(
        item.action,
        locationInfo,
        item.onSuccess,
        item.onFailure,
      );
    } catch (e) {
      // Bei GPS-Fehlern ohne Standortdaten versuchen
      if (e is! ApiException) {
        try {
          await _sendTimeEntryAsync(
            item.action,
            null,
            item.onSuccess,
            item.onFailure,
          );
          return;
        } catch (innerError) {
          // Auch zweiter Versuch fehlgeschlagen
          rethrow;
        }
      }
      // API-Fehler (z.B. Sequence) direkt weiterreichen
      rethrow;
    }
  }

  /// Sendet TimeEntry über neue REST API
  Future<void> _sendTimeEntryAsync(
    ActionType action,
    LocationInfo? locationInfo,
    Function()? onSuccess,
    Function()? onFailure,
  ) async {
    try {
      // Konvertiere ActionType zu API EntryType
      final entryType = _mapActionToEntryType(action);

      // Sende direkt über neue API
      await _timeEntryService.createTimeEntry(
        entryType: entryType,
        timestamp: DateTime.now(),
        locationInfo: locationInfo,
        deviceInfo: 'Flutter App',
      );

      onSuccess?.call();
    } catch (e) {
      // Spezifische Behandlung für Sequenzfehler (400 Bad Request)
      final isSequenceError = e.toString().contains(
        'Zeiterfassungssequenz ist ungültig',
      );

      if (isSequenceError) {
        // Status vom Server neu laden um wieder synchron zu sein
        await refreshWorkStatusFromServer();

        // Bei Sequenzfehlern NICHT lokal speichern, da der Eintrag
        // nie erfolgreich sein wird (er ist logisch falsch für den aktuellen Status)
        onFailure?.call();
        return;
      }

      // Bei anderen API-Fehlern (z.B. Offline) lokale Speicherung für Offline-Sync
      await _saveForOfflineSync(action, locationInfo);
      onFailure?.call();
    }
  }

  /// Speichert Eintrag für Offline-Synchronisation
  Future<void> _saveForOfflineSync(
    ActionType action,
    LocationInfo? locationInfo,
  ) async {
    // Erstelle lokalen TimeEntry für Offline-Speicherung
    final userId = await getUserId();
    final timestamp = DateTime.now();

    // Erstelle ein einfaches Map für lokale Speicherung
    final offlineEntry = {
      'id': '${timestamp.millisecondsSinceEpoch}_${action.name}',
      'entryType': _mapActionToEntryType(action),
      'timestamp': timestamp.toUtc().toIso8601String(),
      'userId': userId,
      'locationInfo': locationInfo?.toJson(),
      'deviceInfo': 'Flutter App',
      'synced': false,
    };

    // Speichere in lokaler Storage für späteren Sync
    await _storageService.savePendingTimeEntry(offlineEntry);
  }

  /// Konvertiert ActionType zu API EntryType
  String _mapActionToEntryType(ActionType action) {
    switch (action) {
      case ActionType.start:
        return 'start';
      case ActionType.end:
        return 'end';
      case ActionType.pauseStart:
        return 'pause_start';
      case ActionType.pauseEnd:
        return 'pause_end';
    }
  }

  /// Aktualisiert den lokalen WorkStatus basierend auf dem Backend
  /// Dies stellt sicher, dass UI und Backend synchron sind
  Future<void> refreshWorkStatusFromServer() async {
    try {
      // Letzten Eintrag direkt von der API abrufen
      final lastEntry = await _timeEntryService.getLastTimeEntry();

      if (lastEntry == null || lastEntry.id.isEmpty) {
        // Falls kein Eintrag vorhanden ist, auf Start-Zustand setzen
        await _storageService.setWorkStatus(WorkStatus.notStarted);
        return;
      }

      WorkStatus newStatus;
      final type = lastEntry.entryType.toLowerCase();

      switch (type) {
        case 'start':
        case 'pause_end':
          newStatus = WorkStatus.working;
          break;
        case 'pause_start':
          newStatus = WorkStatus.onBreak;
          break;
        case 'end':
          newStatus = WorkStatus.notStarted;
          break;
        default:
          newStatus = WorkStatus.notStarted;
          break;
      }

      await _storageService.setWorkStatus(newStatus);
    } catch (e) {
      // Bei Fehlern (z.B. Offline) behalten wir den lokalen Status bei
      // da die offline gespeicherten Aktionen Vorrang haben könnten
    }
  }

  /// Aktualisiert den WorkStatus basierend auf der Aktion
  Future<void> _updateWorkStatus(ActionType action) async {
    WorkStatus newStatus;

    switch (action) {
      case ActionType.start:
        newStatus = WorkStatus.working;
        break;
      case ActionType.end:
        newStatus = WorkStatus.notStarted;
        break;
      case ActionType.pauseStart:
        newStatus = WorkStatus.onBreak;
        break;
      case ActionType.pauseEnd:
        newStatus = WorkStatus.working;
        break;
    }

    await _storageService.setWorkStatus(newStatus);
  }

  /// Gibt den aktuellen Zeitstempel zurück
  String getCurrentTimestamp() {
    return TimeUtils.getCurrentTimestamp();
  }

  /// Gibt den aktuellen WorkStatus zurück
  Future<WorkStatus> getWorkStatus() async {
    return await _storageService.getWorkStatus();
  }

  /// Synchronisiert ausstehende Einträge mit dem Backend
  Future<void> syncPendingEntries({Function()? onEntryProcessed}) async {
    try {
      final pendingEntries = await _storageService.getPendingTimeEntries();
      if (pendingEntries.isEmpty) {
        return;
      }

      for (final entry in pendingEntries) {
        try {
          // Konvertiere zurück zu API-Format
          final locationInfo = entry['locationInfo'] != null
              ? LocationInfo.fromJson(
                  entry['locationInfo'] as Map<String, dynamic>,
                )
              : null;

          // Sende über neue API
          await _timeEntryService.createTimeEntry(
            entryType: entry['entryType'] as String,
            timestamp: DateTime.parse(entry['timestamp'] as String),
            locationInfo: locationInfo,
            deviceInfo: entry['deviceInfo'] as String?,
          );

          // Erfolgreich gesendet - entferne aus lokaler Storage
          await _storageService.removePendingTimeEntry(entry['id'] as String);
          onEntryProcessed?.call();
        } catch (e) {
          // Kritischer Fehler bei der Synchronisation eines Eintrags.
          // Wir müssen den Loop abbrechen, da nachfolgende Einträge
          // wahrscheinlich auf diesem aufbauen (Sequenz-Abhängigkeit).
          _logger.w(
            'Sync-Fehler bei Eintrag ${entry['id']}: $e. Breche Synchronization ab.',
          );
          rethrow;
        }
      }
    } catch (e) {
      // Fehler beim Laden der ausstehenden Einträge oder Abbruch durch rethrow
      rethrow;
    }
  }

  /// Gibt die Anzahl der ausstehenden Einträge zurück
  Future<int> getPendingEntriesCount() async {
    final pendingEntries = await _storageService.getPendingTimeEntries();
    return pendingEntries.length;
  }
}
