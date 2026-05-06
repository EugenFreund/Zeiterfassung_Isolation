import 'package:flutter/foundation.dart';
import '../models/app_state.dart';
import '../models/action_type.dart';
import '../services/time_service.dart';
import '../services/storage_service.dart';
import '../models/api_exception.dart';

class AppStateNotifier extends ChangeNotifier {
  final TimeService _timeService;
  final StorageService _storageService;

  AppState _state = AppState();
  bool _isBackgroundSyncRunning = false;
  bool _isDisposed = false;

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
      // 1. Zuerst lokalen Status laden für sofortige UI-Reaktion
      final localWorkStatus = await _storageService.getWorkStatus();

      // 2. Ausstehende Einträge zählen
      final pendingEntriesCount = await _timeService.getPendingEntriesCount();

      _updateState(
        _state.copyWith(
          workStatus: localWorkStatus,
          pendingEntriesCount: pendingEntriesCount,
        ),
      );

      // 3. Status vom Server abgleichen (falls online und eingeloggt)
      final userId = await _timeService.getUserId();
      if (userId.isNotEmpty) {
        await _timeService.refreshWorkStatusFromServer();
      }

      // 4. Aktualisierten Status laden
      final updatedStatus = await _timeService.getWorkStatus();

      _updateState(
        _state.copyWith(workStatus: updatedStatus, isLoading: false),
      );

      // 5. Versuche ausstehende Einträge zu synchronisieren
      // Nur wenn ein Benutzer eingeloggt ist (userId nicht leer)
      if (pendingEntriesCount > 0 && userId.isNotEmpty) {
        await syncPendingEntries();
      }

      // Starte Background-Synchronisation für Offline-Einträge
      // Nur starten wenn tatsächlich Einträge vorhanden sind
      if (pendingEntriesCount > 0) {
        _startBackgroundSync();
      }
    } catch (e) {
      if (e is ApiException &&
          (e.isNetworkError || e.errorType == ApiErrorType.serverUnavailable)) {
        // Netzwerkfehler bei Initialisierung ignorieren (Offline-Modus)
        _updateState(_state.copyWith(isLoading: false));
        return;
      }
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
          // Background Sync starten falls noch nicht läuft
          _startBackgroundSync();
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
    // Abbrechen wenn kein Benutzer eingeloggt ist
    final userId = await _timeService.getUserId();
    if (userId.isEmpty) return;

    try {
      await _timeService.syncPendingEntries(
        onEntryProcessed: () async {
          // UI-Update nach jedem erfolgreich gesendeten Eintrag
          final pendingCount = await _timeService.getPendingEntriesCount();
          _updateState(_state.copyWith(pendingEntriesCount: pendingCount));
        },
      );
    } catch (e) {
      if (e is ApiException &&
          (e.isNetworkError || e.errorType == ApiErrorType.serverUnavailable)) {
        // Netzwerkfehler bei Synchronisation ignorieren
        return;
      }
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
    // Verhindere mehrfache Instanzen oder Start wenn disposed
    if (_isBackgroundSyncRunning || _isDisposed) return;
    _isBackgroundSyncRunning = true;

    // Synchronisiere periodisch ausstehende Offline-Einträge
    _runSyncLoop();
  }

  /// Interner Sync-Loop der sich selbst beendet wenn nichts mehr zu tun ist
  Future<void> _runSyncLoop() async {
    if (_isDisposed) {
      _isBackgroundSyncRunning = false;
      return;
    }

    // Warte 30 Sekunden vor dem nächsten Versuch
    await Future.delayed(const Duration(seconds: 30));

    if (_isDisposed) {
      _isBackgroundSyncRunning = false;
      return;
    }

    // Prüfe aktuellen Status
    final pendingCount = await _timeService.getPendingEntriesCount();
    final userId = await _timeService.getUserId();

    // Loop beenden wenn:
    // 1. Keine Einträge mehr da sind
    // 2. Benutzer nicht eingeloggt ist (Sync unmöglich)
    if (pendingCount == 0 || userId.isEmpty) {
      _isBackgroundSyncRunning = false;
      return;
    }

    // Synchronisation versuchen
    await syncPendingEntries();

    // Nächsten Durchlauf planen
    _runSyncLoop();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
