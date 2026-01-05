import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/work_status.dart';

class StorageService {
  static const String _pendingTimeEntriesKey = 'pending_time_entries_v2';
  static const String _workStatusKey = 'work_status';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  /// Factory-Methode zum Initialisieren des StorageService
  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  /// Speichert einen Offline-TimeEntry für späteren API-Sync
  Future<void> savePendingTimeEntry(Map<String, dynamic> entry) async {
    final entries = await getPendingTimeEntries();
    entries.add(entry);
    await _savePendingTimeEntries(entries);
  }

  /// Lädt alle ausstehenden TimeEntries (neue API-Format)
  Future<List<Map<String, dynamic>>> getPendingTimeEntries() async {
    final jsonString = _prefs.getString(_pendingTimeEntriesKey);
    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  /// Entfernt einen ausstehenden TimeEntry nach erfolgreichem API-Sync
  Future<void> removePendingTimeEntry(String id) async {
    final entries = await getPendingTimeEntries();
    entries.removeWhere((entry) => entry['id'] == id);
    await _savePendingTimeEntries(entries);
  }

  /// Speichert die Liste der ausstehenden Entries
  Future<void> _savePendingTimeEntries(List<Map<String, dynamic>> entries) async {
    final jsonString = json.encode(entries);
    await _prefs.setString(_pendingTimeEntriesKey, jsonString);
  }

  /// Lädt den aktuellen WorkStatus
  Future<WorkStatus> getWorkStatus() async {
    final statusString = _prefs.getString(_workStatusKey);
    if (statusString == null) {
      return WorkStatus.notStarted;
    }

    try {
      return WorkStatus.values.firstWhere(
        (e) => e.name == statusString,
        orElse: () => WorkStatus.notStarted,
      );
    } catch (e) {
      return WorkStatus.notStarted;
    }
  }

  /// Speichert den aktuellen WorkStatus
  Future<void> setWorkStatus(WorkStatus status) async {
    await _prefs.setString(_workStatusKey, status.name);
  }

  /// Löscht alle gespeicherten Daten
  Future<void> clearAll() async {
    await _prefs.remove(_pendingTimeEntriesKey);
    await _prefs.remove(_workStatusKey);
  }
}
