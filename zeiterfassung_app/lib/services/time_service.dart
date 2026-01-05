import 'dart:collection';
import '../models/action_type.dart';
import '../models/work_status.dart';
import '../models/location_info.dart';
import '../utils/time_utils.dart';
import 'storage_service.dart';
import 'gps_service.dart';
import 'time_entry_service.dart';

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

  final Queue<_ActionQueueItem> _actionQueue = Queue();
  bool _isProcessingQueue = false;

  TimeService({
    required StorageService storageService,
    required GPSService gpsService,
    required TimeEntryService timeEntryService,
    required this.getUserId,
  }) : _storageService = storageService,
       _gpsService = gpsService,
       _timeEntryService = timeEntryService;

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

    while (_actionQueue.isNotEmpty) {
      final item = _actionQueue.removeFirst();
      await _processActionInBackground(item);
    }

    _isProcessingQueue = false;
  }

  /// Verarbeitet eine einzelne Aktion komplett im Hintergrund
  Future<void> _processActionInBackground(_ActionQueueItem item) async {
    try {
      // GPS-Koordinaten abrufen (kann 1-2 Sekunden dauern)
      final locationInfo = await _gpsService.getCurrentLocation();

      // Direkt über neue API senden
      await _sendTimeEntryAsync(item.action, locationInfo, item.onSuccess, item.onFailure);
    } catch (e) {
      // Bei GPS-Fehlern ohne Standortdaten senden
      await _sendTimeEntryAsync(item.action, null, item.onSuccess, item.onFailure);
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
      // Bei API-Fehlern lokale Speicherung für Offline-Sync
      await _saveForOfflineSync(action, locationInfo);
      onFailure?.call();
    }
  }

  /// Speichert Eintrag für Offline-Synchronisation
  Future<void> _saveForOfflineSync(ActionType action, LocationInfo? locationInfo) async {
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
              ? LocationInfo.fromJson(entry['locationInfo'] as Map<String, dynamic>)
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
          // Einzelner Eintrag fehlgeschlagen - weiter mit nächstem
          continue;
        }
      }
    } catch (e) {
      // Fehler beim Laden der ausstehenden Einträge
      rethrow;
    }
  }

  /// Gibt die Anzahl der ausstehenden Einträge zurück
  Future<int> getPendingEntriesCount() async {
    final pendingEntries = await _storageService.getPendingTimeEntries();
    return pendingEntries.length;
  }
}
