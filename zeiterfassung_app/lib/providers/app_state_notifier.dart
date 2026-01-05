import 'package:flutter/foundation.dart';
import '../models/app_state.dart';
import '../models/action_type.dart';
import '../services/time_service.dart';
import '../services/storage_service.dart';

class AppStateNotifier extends ChangeNotifier {
  final TimeService _timeService;
  final StorageService _storageService;

  AppState _state = AppState();

  AppStateNotifier({
    required TimeService timeService,
    required StorageService storageService,
  }) : _timeService = timeService,
       _storageService = storageService;

  AppState get state => _state;

  /// Initialisiert den State beim App-Start
  Future<void> initialize() async {
    _updateState(_state.copyWith(isLoading: true));

    try {
      // Lade persistierten WorkStatus
      final workStatus = await _storageService.getWorkStatus();

      // Lade ausstehende Einträge für Offline-Sync
      final pendingEntriesCount = await _timeService.getPendingEntriesCount();

      _updateState(
        _state.copyWith(
          workStatus: workStatus,
          pendingEntriesCount: pendingEntriesCount,
          isLoading: false,
        ),
      );

      // Versuche ausstehende Einträge zu synchronisieren
      if (pendingEntriesCount > 0) {
        await syncPendingEntries();
      }

      // Starte Background-Synchronisation für Offline-Einträge
      _startBackgroundSync();
    } catch (e) {
      _updateState(
        _state.copyWith(
          isLoading: false,
          error: 'Fehler beim Laden des Status: $e',
        ),
      );
    }
  }

  /// Zeichnet eine Aktion auf
  Future<void> recordAction(ActionType action) async {
    // Kein isLoading mehr - User kann sofort weiterarbeiten
    _updateState(_state.copyWith(error: null));

    try {
      await _timeService.recordAction(
        action,
        onBackgroundSyncComplete: () async {
          // Erfolgreich über REST API gesendet
          _updateState(_state.copyWith(pendingEntriesCount: 0));
        },
        onBackgroundSyncFailed: () async {
          // API-Fehler - Eintrag wurde lokal gespeichert
          final pendingCount = await _timeService.getPendingEntriesCount();
          _updateState(
            _state.copyWith(
              pendingEntriesCount: pendingCount,
              // Kein Fehler setzen - die gelbe Offline-Anzeige reicht
              error: null,
            ),
          );
        },
      );

      // Aktualisiere WorkStatus
      final newWorkStatus = await _timeService.getWorkStatus();

      _updateState(_state.copyWith(workStatus: newWorkStatus));
    } catch (e) {
      _updateState(
        _state.copyWith(error: 'Fehler beim Aufzeichnen der Aktion: $e'),
      );
    }
  }

  /// Synchronisiert ausstehende Einträge
  Future<void> syncPendingEntries() async {
    try {
      await _timeService.syncPendingEntries(
        onEntryProcessed: () async {
          // UI-Update nach jedem erfolgreich gesendeten Eintrag
          final pendingCount = await _timeService.getPendingEntriesCount();
          _updateState(_state.copyWith(pendingEntriesCount: pendingCount));
        },
      );
    } catch (e) {
      _updateState(
        _state.copyWith(error: 'Fehler bei der Synchronisation: $e'),
      );
    }
  }

  /// Setzt den Fehler zurück
  void clearError() {
    _updateState(_state.copyWith(error: null));
  }

  /// Aktualisiert den State und benachrichtigt Listener
  void _updateState(AppState newState) {
    _state = newState;
    notifyListeners();
  }

  /// Startet Background-Synchronisation für Offline-Einträge
  void _startBackgroundSync() {
    // Synchronisiere alle 30 Sekunden ausstehende Offline-Einträge
    Future.delayed(const Duration(seconds: 30), () async {
      final pendingCount = await _timeService.getPendingEntriesCount();
      if (pendingCount > 0) {
        await syncPendingEntries();
      }
      _startBackgroundSync();
    });
  }
}
