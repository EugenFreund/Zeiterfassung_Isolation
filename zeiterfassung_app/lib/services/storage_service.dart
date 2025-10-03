import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/time_entry.dart';
import '../models/work_status.dart';

class StorageService {
  static const String _pendingEntriesKey = 'pending_entries';
  static const String _workStatusKey = 'work_status';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  /// Factory-Methode zum Initialisieren des StorageService
  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  /// Speichert einen TimeEntry lokal
  Future<void> saveTimeEntry(TimeEntry entry) async {
    final entries = await getPendingEntries();
    entries.add(entry);
    await _savePendingEntries(entries);
  }

  /// Lädt alle ausstehenden TimeEntries
  Future<List<TimeEntry>> getPendingEntries() async {
    final jsonString = _prefs.getString(_pendingEntriesKey);
    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((json) {
        final id = json['id'] as String;
        return TimeEntry.fromJson(json, id);
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Entfernt einen ausstehenden TimeEntry
  Future<void> removePendingEntry(String id) async {
    final entries = await getPendingEntries();
    entries.removeWhere((entry) => entry.id == id);
    await _savePendingEntries(entries);
  }

  /// Speichert die Liste der ausstehenden Entries
  Future<void> _savePendingEntries(List<TimeEntry> entries) async {
    final jsonList = entries.map((entry) {
      final json = entry.toJson();
      json['id'] = entry.id;
      json['synced'] = entry.synced;
      return json;
    }).toList();

    final jsonString = json.encode(jsonList);
    await _prefs.setString(_pendingEntriesKey, jsonString);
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
    await _prefs.remove(_pendingEntriesKey);
    await _prefs.remove(_workStatusKey);
  }
}
