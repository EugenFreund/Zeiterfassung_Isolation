import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/time_entry.dart';
import '../models/auth_request.dart';
import '../models/auth_response.dart';
import '../models/password_setup_request.dart';
import '../models/user_check_request.dart';
import '../models/user_check_response.dart';
import '../models/login_request.dart';
import '../models/time_entries_request.dart';
import '../models/time_entry_response.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';

class NetworkService {
  final String zeiterfassungkUrl;
  final String? apiKey;
  final String? verifyUserUrl;
  final String? setPasswordUrl;
  final String? userCheckUrl;
  final String? userLoginUrl;
  final String? getTimeEntriesUrl;
  final http.Client _client;

  NetworkService({
    required this.zeiterfassungkUrl,
    this.apiKey,
    this.verifyUserUrl,
    this.setPasswordUrl,
    this.userCheckUrl,
    this.userLoginUrl,
    this.getTimeEntriesUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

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

      // Füge API Key hinzu, falls vorhanden (X-API-Key Header)
      if (apiKey != null && apiKey!.isNotEmpty) {
        headers['X-API-Key'] = apiKey!;
      }

      final response = await _client
          .post(
            Uri.parse(zeiterfassungkUrl),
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

  /// Verifiziert einen Benutzer über das Backend
  ///
  /// Sendet Vorname, Nachname und Initial-Passwort zur Verifizierung
  /// Wirft AuthException bei Fehlern
  Future<AuthResponse> verifyUser(AuthRequest request) async {
    if (verifyUserUrl == null || verifyUserUrl!.isEmpty) {
      throw AuthException(
        AuthErrorType.serverError,
        'Verify User URL ist nicht konfiguriert',
      );
    }

    try {
      final headers = {'Content-Type': 'application/json'};

      if (apiKey != null && apiKey!.isNotEmpty) {
        headers['X-API-Key'] = apiKey!;
      }

      final requestBody = json.encode(request.toJson());

      // Debug-Ausgabe
      print('🔵 [AUTH] Sende Verifizierungs-Request:');
      print('   URL: $verifyUserUrl');
      print('   Body: $requestBody');

      final response = await _client
          .post(Uri.parse(verifyUserUrl!), headers: headers, body: requestBody)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              print('🔴 [AUTH] Request Timeout!');
              throw AuthException(
                AuthErrorType.networkError,
                'Request timeout nach 10 Sekunden',
              );
            },
          );

      // Debug-Ausgabe Response
      print('🟢 [AUTH] Response erhalten:');
      print('   Status: ${response.statusCode}');
      print('   Body: ${response.body}');

      // Parse Response
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
        return AuthResponse.fromJson(jsonResponse);
      } else if (response.statusCode >= 400 && response.statusCode < 500) {
        // Client-Fehler (z.B. ungültige Credentials)
        final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
        final authResponse = AuthResponse.fromJson(jsonResponse);

        if (!authResponse.success) {
          throw AuthException(
            AuthErrorType.invalidCredentials,
            authResponse.errorMessage ?? 'Ungültige Anmeldedaten',
          );
        }
        return authResponse;
      } else {
        // Server-Fehler
        throw AuthException(
          AuthErrorType.serverError,
          'Server-Fehler: ${response.statusCode}',
        );
      }
    } on SocketException catch (e) {
      throw AuthException(
        AuthErrorType.networkError,
        'Keine Internetverbindung',
        e,
      );
    } on FormatException catch (e) {
      throw AuthException(
        AuthErrorType.serverError,
        'Ungültige Server-Antwort',
        e,
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Unbekannter Fehler bei der Verifizierung',
        e,
      );
    }
  }

  /// Setzt ein neues Passwort für einen Benutzer
  ///
  /// Sendet userId und neues Passwort an das Backend
  /// Gibt true zurück bei Erfolg, wirft AuthException bei Fehlern
  Future<bool> setPassword(PasswordSetupRequest request) async {
    if (setPasswordUrl == null || setPasswordUrl!.isEmpty) {
      throw AuthException(
        AuthErrorType.serverError,
        'Set Password URL ist nicht konfiguriert',
      );
    }

    try {
      final headers = {'Content-Type': 'application/json'};

      if (apiKey != null && apiKey!.isNotEmpty) {
        headers['X-API-Key'] = apiKey!;
      }

      final requestBody = json.encode(request.toJson());

      // Debug-Ausgabe
      print('🔵 [PASSWORD] Sende Password-Setup Request:');
      print('   URL: $setPasswordUrl');
      print('   Body: $requestBody');

      final response = await _client
          .post(Uri.parse(setPasswordUrl!), headers: headers, body: requestBody)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              print('🔴 [PASSWORD] Request Timeout!');
              throw AuthException(
                AuthErrorType.networkError,
                'Request timeout nach 10 Sekunden',
              );
            },
          );

      // Debug-Ausgabe Response
      print('🟢 [PASSWORD] Response erhalten:');
      print('   Status: ${response.statusCode}');
      print('   Body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
        return jsonResponse['success'] == true;
      } else if (response.statusCode == 404) {
        // Webhook nicht gefunden
        throw AuthException(
          AuthErrorType.serverError,
          'Webhook nicht gefunden. Bitte aktiviere den Workflow in n8n.',
        );
      } else if (response.statusCode >= 400 && response.statusCode < 500) {
        // Client-Fehler (z.B. schwaches Passwort)
        try {
          final jsonResponse =
              json.decode(response.body) as Map<String, dynamic>;
          throw AuthException(
            AuthErrorType.weakPassword,
            jsonResponse['errorMessage'] ??
                'Passwort entspricht nicht den Anforderungen',
          );
        } catch (e) {
          // Wenn JSON-Parsing fehlschlägt
          throw AuthException(
            AuthErrorType.serverError,
            'Ungültige Server-Antwort: ${response.statusCode}',
          );
        }
      } else {
        // Server-Fehler
        throw AuthException(
          AuthErrorType.serverError,
          'Server-Fehler: ${response.statusCode}',
        );
      }
    } on SocketException catch (e) {
      throw AuthException(
        AuthErrorType.networkError,
        'Keine Internetverbindung',
        e,
      );
    } on FormatException catch (e) {
      throw AuthException(
        AuthErrorType.serverError,
        'Ungültige Server-Antwort',
        e,
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Unbekannter Fehler beim Setzen des Passworts',
        e,
      );
    }
  }

  /// Überprüft ob ein Benutzer existiert und ob er bereits aktiviert ist
  ///
  /// Sendet Vorname und Nachname zur Überprüfung
  /// Wirft AuthException bei Fehlern
  Future<UserCheckResponse> checkUser(UserCheckRequest request) async {
    if (userCheckUrl == null || userCheckUrl!.isEmpty) {
      throw AuthException(
        AuthErrorType.serverError,
        'User Check URL ist nicht konfiguriert',
      );
    }

    try {
      final headers = {'Content-Type': 'application/json'};

      if (apiKey != null && apiKey!.isNotEmpty) {
        headers['X-API-Key'] = apiKey!;
      }

      final requestBody = json.encode(request.toJson());

      // Debug-Ausgabe
      print('🔵 [USER_CHECK] Sende User-Check Request:');
      print('   URL: $userCheckUrl');
      print('   Body: $requestBody');

      final response = await _client
          .post(Uri.parse(userCheckUrl!), headers: headers, body: requestBody)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              print('🔴 [USER_CHECK] Request Timeout!');
              throw AuthException(
                AuthErrorType.networkError,
                'Request timeout nach 10 Sekunden',
              );
            },
          );

      // Debug-Ausgabe Response
      print('🟢 [USER_CHECK] Response erhalten:');
      print('   Status: ${response.statusCode}');
      print('   Body: ${response.body}');

      // Parse Response
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
        return UserCheckResponse.fromJson(jsonResponse);
      } else {
        // Server-Fehler
        throw AuthException(
          AuthErrorType.serverError,
          'Server-Fehler: ${response.statusCode}',
        );
      }
    } on SocketException catch (e) {
      throw AuthException(
        AuthErrorType.networkError,
        'Keine Internetverbindung',
        e,
      );
    } on FormatException catch (e) {
      throw AuthException(
        AuthErrorType.serverError,
        'Ungültige Server-Antwort',
        e,
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Unbekannter Fehler bei der User-Überprüfung',
        e,
      );
    }
  }

  /// Login für bereits aktivierte Benutzer
  ///
  /// Sendet Vorname, Nachname und Passwort zur Anmeldung
  /// Wirft AuthException bei Fehlern
  Future<AuthResponse> loginUser(LoginRequest request) async {
    if (userLoginUrl == null || userLoginUrl!.isEmpty) {
      throw AuthException(
        AuthErrorType.serverError,
        'User Login URL ist nicht konfiguriert',
      );
    }

    try {
      final headers = {'Content-Type': 'application/json'};

      if (apiKey != null && apiKey!.isNotEmpty) {
        headers['X-API-Key'] = apiKey!;
      }

      final requestBody = json.encode(request.toJson());

      // Debug-Ausgabe
      print('🔵 [LOGIN] Sende Login Request:');
      print('   URL: $userLoginUrl');
      print('   Body: $requestBody');

      final response = await _client
          .post(Uri.parse(userLoginUrl!), headers: headers, body: requestBody)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              print('🔴 [LOGIN] Request Timeout!');
              throw AuthException(
                AuthErrorType.networkError,
                'Request timeout nach 10 Sekunden',
              );
            },
          );

      // Debug-Ausgabe Response
      print('🟢 [LOGIN] Response erhalten:');
      print('   Status: ${response.statusCode}');
      print('   Body: ${response.body}');

      // Parse Response
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
        return AuthResponse.fromJson(jsonResponse);
      } else if (response.statusCode >= 400 && response.statusCode < 500) {
        // Client-Fehler (z.B. ungültige Credentials)
        final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
        final authResponse = AuthResponse.fromJson(jsonResponse);

        if (!authResponse.success) {
          throw AuthException(
            AuthErrorType.invalidCredentials,
            authResponse.errorMessage ?? 'Ungültige Anmeldedaten',
          );
        }
        return authResponse;
      } else {
        // Server-Fehler
        throw AuthException(
          AuthErrorType.serverError,
          'Server-Fehler: ${response.statusCode}',
        );
      }
    } on SocketException catch (e) {
      throw AuthException(
        AuthErrorType.networkError,
        'Keine Internetverbindung',
        e,
      );
    } on FormatException catch (e) {
      throw AuthException(
        AuthErrorType.serverError,
        'Ungültige Server-Antwort',
        e,
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Unbekannter Fehler beim Login',
        e,
      );
    }
  }

  /// Lädt Zeiteinträge für einen Benutzer
  ///
  /// Sendet mitarbeiterId und optionale Filter zur Abfrage
  /// Wirft AuthException bei Fehlern
  Future<TimeEntryResponse> getTimeEntries(TimeEntriesRequest request) async {
    if (getTimeEntriesUrl == null || getTimeEntriesUrl!.isEmpty) {
      throw AuthException(
        AuthErrorType.serverError,
        'Get Time Entries URL ist nicht konfiguriert',
      );
    }

    try {
      final headers = {'Content-Type': 'application/json'};

      if (apiKey != null && apiKey!.isNotEmpty) {
        headers['X-API-Key'] = apiKey!;
      }

      final requestBody = json.encode(request.toJson());

      // Debug-Ausgabe
      print('🔵 [TIME_ENTRIES] Sende Time Entries Request:');
      print('   URL: $getTimeEntriesUrl');
      print('   Body: $requestBody');

      final response = await _client
          .post(Uri.parse(getTimeEntriesUrl!), headers: headers, body: requestBody)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              print('🔴 [TIME_ENTRIES] Request Timeout!');
              throw AuthException(
                AuthErrorType.networkError,
                'Request timeout nach 15 Sekunden',
              );
            },
          );

      // Debug-Ausgabe Response
      print('🟢 [TIME_ENTRIES] Response erhalten:');
      print('   Status: ${response.statusCode}');
      print('   Body: ${response.body}');

      // Parse Response
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
        return TimeEntryResponse.fromJson(jsonResponse);
      } else {
        // Server-Fehler
        throw AuthException(
          AuthErrorType.serverError,
          'Server-Fehler: ${response.statusCode}',
        );
      }
    } on SocketException catch (e) {
      throw AuthException(
        AuthErrorType.networkError,
        'Keine Internetverbindung',
        e,
      );
    } on FormatException catch (e) {
      throw AuthException(
        AuthErrorType.serverError,
        'Ungültige Server-Antwort',
        e,
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(
        AuthErrorType.unknown,
        'Unbekannter Fehler beim Laden der Zeiteinträge',
        e,
      );
    }
  }

  /// Dispose-Methode zum Aufräumen
  void dispose() {
    _client.close();
  }
}
