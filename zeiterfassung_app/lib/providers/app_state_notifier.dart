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
  })  : _timeService = timeService,
        _storageService = storageService;

  AppState get state => _state;

  /// Initialisiert den State beim App-Start
  Future<void> initialize() async {
    _updateState(_state.copyWith(isLoading: true));

    try {
      // Lade persistierten WorkStatus
      final workStatus = await _storageService.getWorkStatus();
      
      // Lade ausstehende Einträge
      final pendingEntries = await _storageService.getPendingEntries();

      _updateState(_state.copyWith(
        workStatus: workStatus,
        pendingEntries: pendingEntries,
        isLoading: false,
      ));

      // Versuche sofort ausstehende Einträge zu senden
      if (pendingEntries.isNotEmpty) {
        await syncPendingEntries();
      }

      // Starte Background-Synchronisation
      _startBackgroundSync();
    } catch (e) {
      _updateState(_state.copyWith(
        isLoading: false,
        error: 'Fehler beim Laden des Status: $e',
      ));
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
          // Erfolgreich versendet - nichts zu tun (keine pending entries)
        },
        onBackgroundSyncFailed: () async {
          // Versand fehlgeschlagen - zeige Orange-Meldung
          final pendingEntries = await _storageService.getPendingEntries();
          _updateState(_state.copyWith(
            pendingEntries: List.from(pendingEntries),
          ));
        },
      );

      // Aktualisiere WorkStatus
      final newWorkStatus = await _timeService.getWorkStatus();

      _updateState(_state.copyWith(
        workStatus: newWorkStatus,
      ));
    } catch (e) {
      _updateState(_state.copyWith(
        error: 'Fehler beim Aufzeichnen der Aktion: $e',
      ));
    }
  }

  /// Synchronisiert ausstehende Einträge
  Future<void> syncPendingEntries() async {
    try {
      await _timeService.syncPendingEntries(
        onEntryProcessed: () async {
          // UI-Update nach jedem erfolgreich gesendeten Eintrag
          final pendingEntries = await _storageService.getPendingEntries();
          
          _updateState(_state.copyWith(
            pendingEntries: List.from(pendingEntries),
          ));
        },
      );
    } catch (e) {
      _updateState(_state.copyWith(
        error: 'Fehler bei der Synchronisation: $e',
      ));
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

  /// Startet Background-Synchronisation
  void _startBackgroundSync() {
    // Synchronisiere alle 30 Sekunden
    Future.delayed(const Duration(seconds: 30), () async {
      await syncPendingEntries();
      _startBackgroundSync();
    });
  }
}
