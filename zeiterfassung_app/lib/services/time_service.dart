import 'dart:collection';
import '../models/action_type.dart';
import '../models/time_entry.dart';
import '../models/work_status.dart';
import '../utils/id_generator.dart';
import '../utils/time_utils.dart';
import 'storage_service.dart';
import 'gps_service.dart';
import 'network_service.dart';

class _ActionQueueItem {
  final ActionType action;
  final Function()? onSuccess;
  final Function()? onFailure;

  _ActionQueueItem(this.action, this.onSuccess, this.onFailure);
}

class TimeService {
  final StorageService _storageService;
  final GPSService _gpsService;
  final NetworkService _networkService;
  final String Function() getMitarbeiterId;

  final Queue<_ActionQueueItem> _actionQueue = Queue();
  bool _isProcessingQueue = false;

  TimeService({
    required StorageService storageService,
    required GPSService gpsService,
    required NetworkService networkService,
    required this.getMitarbeiterId,
  }) : _storageService = storageService,
       _gpsService = gpsService,
       _networkService = networkService;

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
      final location = await _gpsService.getCurrentLocation();

      // TimeEntry erstellen
      final entry = TimeEntry(
        id: IdGenerator.generateId(),
        timestamp: TimeUtils.getCurrentTimestamp(),
        aktion: item.action,
        latitude: location.latitude,
        longitude: location.longitude,
        mitarbeiterId: getMitarbeiterId(),
        synced: false,
      );

      // Versuchen zu senden
      await _trySendInBackgroundAsync(entry, item.onSuccess, item.onFailure);
    } catch (e) {
      // GPS-Fehler: Speichere mit Dummy-Koordinaten
      final entry = TimeEntry(
        id: IdGenerator.generateId(),
        timestamp: TimeUtils.getCurrentTimestamp(),
        aktion: item.action,
        latitude: '0.0',
        longitude: '0.0',
        mitarbeiterId: getMitarbeiterId(),
        synced: false,
      );
      await _storageService.saveTimeEntry(entry);
      item.onFailure?.call();
    }
  }

  /// Versucht im Hintergrund einen Eintrag zu senden
  Future<void> _trySendInBackgroundAsync(
    TimeEntry entry,
    Function()? onSuccess,
    Function()? onFailure,
  ) async {
    final isOnline = await _networkService.isConnected();

    if (!isOnline) {
      // Offline: Als pending speichern
      await _storageService.saveTimeEntry(entry);
      onFailure?.call();
      return;
    }

    // Online: Versuch zu senden
    final success = await _networkService.sendTimeEntry(entry);

    if (success) {
      // Erfolgreich gesendet - nichts zu tun
      onSuccess?.call();
    } else {
      // Fehlgeschlagen: Als pending speichern
      await _storageService.saveTimeEntry(entry);
      onFailure?.call();
    }
  }

  /// Aktualisiert den WorkStatus basierend auf der Aktion
  Future<void> _updateWorkStatus(ActionType action) async {
    WorkStatus newStatus;

    switch (action) {
      case ActionType.kommen:
        newStatus = WorkStatus.working;
        break;
      case ActionType.gehen:
        newStatus = WorkStatus.notStarted;
        break;
      case ActionType.pauseStart:
        newStatus = WorkStatus.onBreak;
        break;
      case ActionType.pauseEnde:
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
  /// [onEntryProcessed] wird nach jedem erfolgreich gesendeten Eintrag aufgerufen
  Future<void> syncPendingEntries({Function()? onEntryProcessed}) async {
    final isOnline = await _networkService.isConnected();
    if (!isOnline) {
      return;
    }

    final pendingEntries = await _storageService.getPendingEntries();
    if (pendingEntries.isEmpty) {
      return;
    }

    for (final entry in pendingEntries) {
      final success = await _networkService.sendTimeEntryWithRetry(entry);
      if (success) {
        await _storageService.removePendingEntry(entry.id);
        // Callback nach jedem erfolgreichen Eintrag für UI-Update
        onEntryProcessed?.call();
      }
    }
  }

  /// Gibt die Anzahl der ausstehenden Einträge zurück
  Future<int> getPendingEntriesCount() async {
    final entries = await _storageService.getPendingEntries();
    return entries.length;
  }
}
