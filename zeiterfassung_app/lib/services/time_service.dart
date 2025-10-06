import '../models/action_type.dart';
import '../models/time_entry.dart';
import '../models/work_status.dart';
import '../utils/id_generator.dart';
import '../utils/time_utils.dart';
import 'storage_service.dart';
import 'gps_service.dart';
import 'network_service.dart';

class TimeService {
  final StorageService _storageService;
  final GPSService _gpsService;
  final NetworkService _networkService;
  final String mitarbeiterId;

  TimeService({
    required StorageService storageService,
    required GPSService gpsService,
    required NetworkService networkService,
    required this.mitarbeiterId,
  })  : _storageService = storageService,
        _gpsService = gpsService,
        _networkService = networkService;

  /// Zeichnet eine Aktion auf (kommen, gehen, pauseStart, pauseEnd)
  Future<void> recordAction(ActionType action) async {
    // GPS-Koordinaten abrufen
    final location = await _gpsService.getCurrentLocation();

    // TimeEntry erstellen
    final entry = TimeEntry(
      id: IdGenerator.generateId(),
      timestamp: TimeUtils.getCurrentTimestamp(),
      aktion: action,
      latitude: location.latitude,
      longitude: location.longitude,
      mitarbeiterId: mitarbeiterId,
      synced: false,
    );

    // Versuche sofort zu senden wenn online
    final isOnline = await _networkService.isConnected();
    if (isOnline) {
      final success = await _networkService.sendTimeEntry(entry);
      if (success) {
        // Erfolgreich gesendet, WorkStatus aktualisieren
        await _updateWorkStatus(action);
        return;
      }
    }

    // Offline oder Fehler: Lokal speichern
    await _storageService.saveTimeEntry(entry);
    await _updateWorkStatus(action);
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
