import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/time_entry.dart';

class NetworkService {
  final String webhookUrl;
  final String? apiKey;
  final http.Client _client;

  NetworkService({required this.webhookUrl, this.apiKey, http.Client? client})
    : _client = client ?? http.Client();

  /// Prüft ob eine Internetverbindung verfügbar ist
  Future<bool> isConnected() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Sendet einen TimeEntry an das Backend
  Future<bool> sendTimeEntry(TimeEntry entry) async {
    try {
      final headers = {'Content-Type': 'application/json'};

      // Füge API Key hinzu, falls vorhanden
      if (apiKey != null && apiKey!.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
        // Alternativ: headers['X-API-Key'] = apiKey;
      }

      final response = await _client
          .post(
            Uri.parse(webhookUrl),
            headers: headers,
            body: json.encode(entry.toJson()),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw Exception('Request timeout');
            },
          );

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (e) {
      return false;
    }
  }

  /// Sendet einen TimeEntry mit Retry-Mechanismus
  Future<bool> sendTimeEntryWithRetry(
    TimeEntry entry, {
    int maxRetries = 3,
    Duration initialDelay = const Duration(seconds: 2),
  }) async {
    int retryCount = 0;
    Duration delay = initialDelay;

    while (retryCount < maxRetries) {
      final success = await sendTimeEntry(entry);
      if (success) {
        return true;
      }

      retryCount++;
      if (retryCount < maxRetries) {
        await Future.delayed(delay);
        // Exponential backoff
        delay = delay * 2;
      }
    }

    return false;
  }

  /// Sendet mehrere TimeEntries
  Future<List<String>> sendMultipleEntries(List<TimeEntry> entries) async {
    final failedIds = <String>[];

    for (final entry in entries) {
      final success = await sendTimeEntry(entry);
      if (!success) {
        failedIds.add(entry.id);
      }
    }

    return failedIds;
  }

  /// Dispose-Methode zum Aufräumen
  void dispose() {
    _client.close();
  }
}
