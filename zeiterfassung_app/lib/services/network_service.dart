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
import '../models/admin_user.dart';
import '../models/password_reset_request.dart';
import '../models/password_reset_response.dart';
import '../models/create_user_request.dart';
import '../models/create_user_response.dart';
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
  final String? getAllUsersUrl;
  final String? resetPasswordUrl;
  final String? createUserUrl;
  final http.Client _client;

  NetworkService({
    required this.zeiterfassungkUrl,
    this.apiKey,
    this.verifyUserUrl,
    this.setPasswordUrl,
    this.userCheckUrl,
    this.userLoginUrl,
    this.getTimeEntriesUrl,
    this.getAllUsersUrl,
    this.resetPasswordUrl,
    this.createUserUrl,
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

      final requestBody = json.encode(entry.toJson());
      print('🔵 [NETWORK] Sende TimeEntry:');
      print('   URL: $zeiterfassungkUrl');
      print('   Body: $requestBody');

      final response = await _client
          .post(
            Uri.parse(zeiterfassungkUrl),
            headers: headers,
            body: requestBody,
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              print('🔴 [NETWORK] Request Timeout!');
              throw Exception('Request timeout');
            },
          );

      print('🟢 [NETWORK] Response erhalten:');
      print('   Status: ${response.statusCode}');
      print('   Body: ${response.body}');

      final success = response.statusCode >= 200 && response.statusCode < 300;
      
      if (!success) {
        print('❌ [NETWORK] Webhook-Fehler: Status ${response.statusCode}');
      }
      
      return success;
    } catch (e) {
      print('❌ [NETWORK] Exception beim Senden: $e');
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
  /// Sendet userId und optionale Filter zur Abfrage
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

  /// Lädt alle Benutzer vom Backend (Admin-Funktion)
  /// 
  /// Gibt eine Liste aller Benutzer mit Rollen und Status zurück
  /// Wirft AuthException bei Fehlern
  Future<List<AdminUser>> getAllUsers(String adminId) async {
    if (getAllUsersUrl == null || getAllUsersUrl!.isEmpty) {
      throw AuthException(
        AuthErrorType.serverError,
        'Get All Users URL ist nicht konfiguriert',
      );
    }

    try {
      final headers = {'Content-Type': 'application/json'};

      if (apiKey != null && apiKey!.isNotEmpty) {
        headers['X-API-Key'] = apiKey!;
      }

      // Füge Admin-ID als Query-Parameter hinzu
      final uri = Uri.parse(getAllUsersUrl!).replace(
        queryParameters: {'adminId': adminId},
      );

      // Debug-Ausgabe
      print('🔵 [ADMIN] Sende Get All Users Request (GET):');
      print('   URL: $uri');
      print('   Admin-ID: $adminId');

      final response = await _client
          .get(uri, headers: headers)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              print('🔴 [ADMIN] Get All Users Request Timeout!');
              throw AuthException(
                AuthErrorType.networkError,
                'Request timeout nach 15 Sekunden',
              );
            },
          );

      // Debug-Ausgabe Response
      print('🟢 [ADMIN] Get All Users Response erhalten:');
      print('   Status: ${response.statusCode}');
      print('   Body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
        
        if (jsonResponse['success'] == true && jsonResponse['users'] != null) {
          final usersList = jsonResponse['users'] as List;
          return usersList.map((userJson) => AdminUser.fromJson(userJson as Map<String, dynamic>)).toList();
        } else {
          throw AuthException(
            AuthErrorType.serverError,
            jsonResponse['errorMessage'] as String? ?? 'Unbekannter Fehler beim Laden der Benutzer',
          );
        }
      } else if (response.statusCode == 403) {
        throw AuthException(
          AuthErrorType.insufficientPermissions,
          'Keine Berechtigung für diese Aktion',
        );
      } else if (response.statusCode == 404) {
        throw AuthException(
          AuthErrorType.serverError,
          'Admin-Endpoint nicht gefunden. Bitte aktiviere den Workflow in n8n.',
        );
      } else {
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
        'Unbekannter Fehler beim Laden der Benutzer',
        e,
      );
    }
  }

  /// Setzt das Passwort eines Benutzers zurück (Admin-Funktion)
  /// 
  /// Generiert ein neues temporäres Passwort für den angegebenen Benutzer
  /// Gibt das temporäre Passwort bei Erfolg zurück
  /// Wirft AuthException bei Fehlern
  Future<String> resetUserPassword(String userId, String adminId) async {
    if (resetPasswordUrl == null || resetPasswordUrl!.isEmpty) {
      throw AuthException(
        AuthErrorType.serverError,
        'Reset Password URL ist nicht konfiguriert',
      );
    }

    try {
      final headers = {'Content-Type': 'application/json'};

      if (apiKey != null && apiKey!.isNotEmpty) {
        headers['X-API-Key'] = apiKey!;
      }

      final request = PasswordResetRequest(
        userId: userId,
        adminId: adminId,
      );

      final requestBody = json.encode(request.toJson());

      // Debug-Ausgabe
      print('🔵 [ADMIN] Sende Password Reset Request:');
      print('   URL: $resetPasswordUrl');
      print('   Body: $requestBody');

      final response = await _client
          .post(Uri.parse(resetPasswordUrl!), headers: headers, body: requestBody)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              print('🔴 [ADMIN] Password Reset Request Timeout!');
              throw AuthException(
                AuthErrorType.networkError,
                'Request timeout nach 15 Sekunden',
              );
            },
          );

      // Debug-Ausgabe Response
      print('🟢 [ADMIN] Password Reset Response erhalten:');
      print('   Status: ${response.statusCode}');
      print('   Body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
        final resetResponse = PasswordResetResponse.fromJson(jsonResponse);
        
        if (resetResponse.success && resetResponse.temporaryPassword != null) {
          return resetResponse.temporaryPassword!;
        } else {
          throw AuthException(
            AuthErrorType.serverError,
            resetResponse.errorMessage ?? 'Passwort-Reset fehlgeschlagen',
          );
        }
      } else if (response.statusCode == 403) {
        throw AuthException(
          AuthErrorType.insufficientPermissions,
          'Keine Berechtigung für diese Aktion',
        );
      } else if (response.statusCode == 404) {
        // Benutzer nicht gefunden oder Endpoint nicht verfügbar
        try {
          final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
          throw AuthException(
            AuthErrorType.userNotFound,
            jsonResponse['errorMessage'] as String? ?? 'Benutzer nicht gefunden',
          );
        } catch (e) {
          throw AuthException(
            AuthErrorType.serverError,
            'Password Reset Endpoint nicht gefunden. Bitte aktiviere den Workflow in n8n.',
          );
        }
      } else if (response.statusCode >= 400 && response.statusCode < 500) {
        // Client-Fehler
        try {
          final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
          final resetResponse = PasswordResetResponse.fromJson(jsonResponse);
          throw AuthException(
            AuthErrorType.serverError,
            resetResponse.errorMessage ?? 'Fehler beim Passwort-Reset',
          );
        } catch (e) {
          throw AuthException(
            AuthErrorType.serverError,
            'Ungültige Anfrage: ${response.statusCode}',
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
        'Unbekannter Fehler beim Passwort-Reset',
        e,
      );
    }
  }

  /// Erstellt einen neuen Benutzer (Admin-Funktion)
  /// 
  /// Sendet eine Anfrage zur Benutzer-Erstellung an das Backend
  /// Gibt CreateUserResponse mit Benutzer-ID und temporärem Passwort zurück
  /// Wirft AuthException bei Fehlern
  Future<CreateUserResponse> createUser(CreateUserRequest request) async {
    if (createUserUrl == null || createUserUrl!.isEmpty) {
      throw AuthException(
        AuthErrorType.serverError,
        'Create User URL ist nicht konfiguriert',
      );
    }

    // Validiere Request-Daten
    if (!request.isValid()) {
      final errors = request.getValidationErrors();
      throw AuthException(
        AuthErrorType.invalidCredentials,
        'Ungültige Benutzerdaten: ${errors.join(', ')}',
      );
    }

    try {
      final headers = {'Content-Type': 'application/json'};

      if (apiKey != null && apiKey!.isNotEmpty) {
        headers['X-API-Key'] = apiKey!;
      }

      final requestBody = json.encode(request.toJson());

      // Debug-Ausgabe
      print('🔵 [ADMIN] Sende Create User Request:');
      print('   URL: $createUserUrl');
      print('   Body: $requestBody');

      final response = await _client
          .post(Uri.parse(createUserUrl!), headers: headers, body: requestBody)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              print('🔴 [ADMIN] Create User Request Timeout!');
              throw AuthException(
                AuthErrorType.networkError,
                'Request timeout nach 15 Sekunden',
              );
            },
          );

      // Debug-Ausgabe Response
      print('🟢 [ADMIN] Create User Response erhalten:');
      print('   Status: ${response.statusCode}');
      print('   Body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
        final createResponse = CreateUserResponse.fromJson(jsonResponse);
        
        if (createResponse.success && createResponse.isValidSuccess()) {
          return createResponse;
        } else {
          throw AuthException(
            AuthErrorType.serverError,
            createResponse.getErrorMessage(),
          );
        }
      } else if (response.statusCode == 403) {
        throw AuthException(
          AuthErrorType.insufficientPermissions,
          'Keine Berechtigung für diese Aktion',
        );
      } else if (response.statusCode == 409) {
        // Benutzer bereits vorhanden
        try {
          final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
          final createResponse = CreateUserResponse.fromJson(jsonResponse);
          throw AuthException(
            AuthErrorType.userAlreadyExists,
            createResponse.getErrorMessage(),
          );
        } catch (e) {
          throw AuthException(
            AuthErrorType.userAlreadyExists,
            'Ein Benutzer mit diesen Daten existiert bereits',
          );
        }
      } else if (response.statusCode == 404) {
        throw AuthException(
          AuthErrorType.serverError,
          'Create User Endpoint nicht gefunden. Bitte aktiviere den Workflow in n8n.',
        );
      } else if (response.statusCode >= 400 && response.statusCode < 500) {
        // Client-Fehler
        try {
          final jsonResponse = json.decode(response.body) as Map<String, dynamic>;
          final createResponse = CreateUserResponse.fromJson(jsonResponse);
          throw AuthException(
            AuthErrorType.serverError,
            createResponse.getErrorMessage(),
          );
        } catch (e) {
          throw AuthException(
            AuthErrorType.serverError,
            'Ungültige Anfrage: ${response.statusCode}',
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
        'Unbekannter Fehler bei der Benutzer-Erstellung',
        e,
      );
    }
  }

  /// Dispose-Methode zum Aufräumen
  void dispose() {
    _client.close();
  }
}
