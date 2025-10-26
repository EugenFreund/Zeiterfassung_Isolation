import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';
import '../config/service_locator.dart';

/// Token Manager für JWT-Token-Verwaltung
/// Implementiert sichere Token-Speicherung, Validierung und automatisches Logout
class TokenManager implements Disposable {
  final FlutterSecureStorage _secureStorage;
  final Logger _logger;
  
  static const String _tokenKey = 'jwt_token';
  static const String _expiryKey = 'token_expiry';
  static const String _userDataKey = 'user_data';
  
  // Stream Controller für Token-Expiry-Events
  final StreamController<TokenExpiryEvent> _tokenExpiryController = 
      StreamController<TokenExpiryEvent>.broadcast();
  
  // Timer für automatische Token-Überwachung
  Timer? _tokenExpiryTimer;

  TokenManager({
    required FlutterSecureStorage secureStorage,
    required Logger logger,
  }) : _secureStorage = secureStorage,
       _logger = logger {
    // Automatische Token-Überwachung starten
    _startTokenExpiryMonitoring();
  }

  /// Stream für Token-Expiry-Events (für UI-Benachrichtigungen)
  Stream<TokenExpiryEvent> get tokenExpiryStream => _tokenExpiryController.stream;

  /// Speichert JWT-Token sicher mit automatischer Expiry-Extraktion
  Future<void> saveToken(String token) async {
    try {
      _logger.d('TokenManager.saveToken() - Speichere JWT-Token');
      
      // JWT-Token dekodieren um Expiry-Zeit zu extrahieren
      final payload = _decodeJwtPayload(token);
      
      // Expiry-Zeit aus JWT-Payload extrahieren
      DateTime? expiry;
      if (payload.containsKey('exp')) {
        final expTimestamp = payload['exp'] as int;
        expiry = DateTime.fromMillisecondsSinceEpoch(expTimestamp * 1000);
        _logger.d('Token läuft ab am: ${expiry.toIso8601String()}');
      }
      
      // Benutzer-Daten aus JWT-Payload extrahieren
      final userData = <String, dynamic>{};
      if (payload.containsKey('sub')) userData['userId'] = payload['sub'];
      if (payload.containsKey('given_name')) userData['firstName'] = payload['given_name'];
      if (payload.containsKey('family_name')) userData['lastName'] = payload['family_name'];
      if (payload.containsKey('first_name')) userData['firstName'] = payload['first_name'];
      if (payload.containsKey('last_name')) userData['lastName'] = payload['last_name'];
      
      // Rolle extrahieren (kann Array oder String sein)
      if (payload.containsKey('role')) {
        final roleValue = payload['role'];
        if (roleValue is List && roleValue.isNotEmpty) {
          userData['role'] = roleValue.first.toString();
        } else if (roleValue is String) {
          userData['role'] = roleValue;
        }
      }
      
      // isAdmin extrahieren (kann String oder bool sein)
      if (payload.containsKey('is_admin')) {
        final adminValue = payload['is_admin'];
        if (adminValue is bool) {
          userData['isAdmin'] = adminValue;
        } else if (adminValue is String) {
          userData['isAdmin'] = adminValue.toLowerCase() == 'true';
        }
      }
      
      // Token und Metadaten sicher speichern
      await _secureStorage.write(key: _tokenKey, value: token);
      
      if (expiry != null) {
        await _secureStorage.write(key: _expiryKey, value: expiry.toIso8601String());
      }
      
      if (userData.isNotEmpty) {
        await _secureStorage.write(key: _userDataKey, value: json.encode(userData));
      }
      
      _logger.i('JWT-Token erfolgreich gespeichert');
      
      // Token-Überwachung neu starten
      _restartTokenExpiryMonitoring();
    } catch (e) {
      _logger.e('Fehler beim Speichern des JWT-Tokens: $e');
      rethrow;
    }
  }

  /// Gibt gespeichertes JWT-Token zurück (nur wenn noch gültig)
  Future<String?> getToken() async {
    try {
      _logger.d('TokenManager.getToken() - Lade JWT-Token');
      
      final token = await _secureStorage.read(key: _tokenKey);
      if (token == null) {
        _logger.d('Kein Token gefunden');
        return null;
      }
      
      // Token-Gültigkeit prüfen
      if (await _isTokenExpired()) {
        _logger.w('Token ist abgelaufen - automatische Bereinigung');
        await clearToken();
        return null;
      }
      
      _logger.d('Gültiges Token gefunden');
      return token;
    } catch (e) {
      _logger.e('Fehler beim Laden des JWT-Tokens: $e');
      return null;
    }
  }

  /// Löscht alle gespeicherten Token und Benutzer-Daten
  Future<void> clearToken() async {
    try {
      _logger.d('TokenManager.clearToken() - Lösche alle Token-Daten');
      
      await Future.wait([
        _secureStorage.delete(key: _tokenKey),
        _secureStorage.delete(key: _expiryKey),
        _secureStorage.delete(key: _userDataKey),
      ]);
      
      _logger.i('Alle Token-Daten erfolgreich gelöscht');
    } catch (e) {
      _logger.e('Fehler beim Löschen der Token-Daten: $e');
      rethrow;
    }
  }

  /// Gibt gespeicherte Benutzer-Daten aus dem JWT-Token zurück
  Future<Map<String, dynamic>?> getUserData() async {
    try {
      final userDataStr = await _secureStorage.read(key: _userDataKey);
      if (userDataStr == null) return null;
      
      return json.decode(userDataStr) as Map<String, dynamic>;
    } catch (e) {
      _logger.e('Fehler beim Laden der Benutzer-Daten: $e');
      return null;
    }
  }

  /// Prüft ob ein Token gespeichert und gültig ist
  Future<bool> hasValidToken() async {
    final token = await getToken();
    return token != null;
  }

  /// Validiert JWT-Token vor API-Calls (erweiterte Validierung)
  Future<TokenValidationResult> validateToken() async {
    try {
      _logger.d('TokenManager.validateToken() - Führe Token-Validierung durch');
      
      final token = await _secureStorage.read(key: _tokenKey);
      if (token == null) {
        return TokenValidationResult.invalid('Kein Token gefunden');
      }
      
      // JWT-Format validieren
      final parts = token.split('.');
      if (parts.length != 3) {
        await clearToken();
        return TokenValidationResult.invalid('Ungültiges JWT-Token-Format');
      }
      
      // Payload dekodieren und validieren
      Map<String, dynamic> payload;
      try {
        payload = _decodeJwtPayload(token);
      } catch (e) {
        await clearToken();
        return TokenValidationResult.invalid('JWT-Payload kann nicht dekodiert werden');
      }
      
      // Expiry-Zeit prüfen
      if (payload.containsKey('exp')) {
        final expTimestamp = payload['exp'] as int;
        final expiry = DateTime.fromMillisecondsSinceEpoch(expTimestamp * 1000);
        final now = DateTime.now();
        
        // 30 Sekunden Puffer für Netzwerk-Latenz
        if (now.isAfter(expiry.subtract(const Duration(seconds: 30)))) {
          await clearToken();
          return TokenValidationResult.expired('Token ist abgelaufen');
        }
      }
      
      // Issued-At Zeit prüfen (Token darf nicht aus der Zukunft sein)
      if (payload.containsKey('iat')) {
        final iatTimestamp = payload['iat'] as int;
        final issuedAt = DateTime.fromMillisecondsSinceEpoch(iatTimestamp * 1000);
        final now = DateTime.now();
        
        if (issuedAt.isAfter(now.add(const Duration(minutes: 5)))) {
          await clearToken();
          return TokenValidationResult.invalid('Token wurde in der Zukunft ausgestellt');
        }
      }
      
      // Erforderliche Claims prüfen
      if (!payload.containsKey('sub') || payload['sub'] == null) {
        await clearToken();
        return TokenValidationResult.invalid('Token enthält keine Benutzer-ID (sub)');
      }
      
      _logger.d('Token-Validierung erfolgreich');
      return TokenValidationResult.valid('Token ist gültig', payload);
      
    } catch (e) {
      _logger.e('Fehler bei Token-Validierung: $e');
      await clearToken();
      return TokenValidationResult.invalid('Unerwarteter Fehler bei Token-Validierung');
    }
  }

  /// Extrahiert Benutzer-Claims aus dem JWT-Token
  Future<UserClaims?> getUserClaims() async {
    try {
      final validationResult = await validateToken();
      if (!validationResult.isValid) {
        return null;
      }
      
      final payload = validationResult.payload!;
      
      // Rolle aus JWT-Token extrahieren (kann Array oder String sein)
      String? rolle;
      if (payload.containsKey('role')) {
        final roleValue = payload['role'];
        if (roleValue is List && roleValue.isNotEmpty) {
          rolle = roleValue.first.toString();
        } else if (roleValue is String) {
          rolle = roleValue;
        }
      }
      
      // isAdmin aus JWT-Token extrahieren (kann String oder bool sein)
      bool isAdmin = false;
      if (payload.containsKey('is_admin')) {
        final adminValue = payload['is_admin'];
        if (adminValue is bool) {
          isAdmin = adminValue;
        } else if (adminValue is String) {
          isAdmin = adminValue.toLowerCase() == 'true';
        }
      }
      
      return UserClaims(
        userId: payload['sub'] as String,
        firstName: payload['given_name'] as String? ?? payload['first_name'] as String?,
        lastName: payload['family_name'] as String? ?? payload['last_name'] as String?,
        role: rolle,
        isAdmin: isAdmin,
        expiry: payload.containsKey('exp') 
            ? DateTime.fromMillisecondsSinceEpoch((payload['exp'] as int) * 1000)
            : null,
      );
    } catch (e) {
      _logger.e('Fehler beim Extrahieren der Benutzer-Claims: $e');
      return null;
    }
  }

  /// Prüft ob der Benutzer Admin-Rechte hat
  Future<bool> isUserAdmin() async {
    final claims = await getUserClaims();
    return claims?.isAdmin ?? false;
  }

  /// Führt automatisches Logout durch bei Token-Expiry
  Future<void> performAutomaticLogout({
    required String reason,
    bool notifyUser = true,
  }) async {
    try {
      _logger.w('Führe automatisches Logout durch: $reason');
      
      // Alle Token-Daten löschen
      await clearToken();
      
      // Timer stoppen
      _tokenExpiryTimer?.cancel();
      _tokenExpiryTimer = null;
      
      // Event senden für UI-Benachrichtigung
      if (notifyUser) {
        _tokenExpiryController.add(TokenExpiryEvent.logout(reason));
      }
      
      _logger.i('Automatisches Logout abgeschlossen');
    } catch (e) {
      _logger.e('Fehler beim automatischen Logout: $e');
      // Event trotzdem senden
      _tokenExpiryController.add(TokenExpiryEvent.logout('Logout-Fehler: $e'));
    }
  }

  /// Startet automatische Token-Überwachung
  void _startTokenExpiryMonitoring() {
    _logger.d('Starte automatische Token-Überwachung');
    
    // Alle 30 Sekunden Token-Gültigkeit prüfen
    _tokenExpiryTimer = Timer.periodic(const Duration(seconds: 30), (timer) async {
      await _checkTokenExpiry();
    });
  }

  /// Prüft Token-Gültigkeit und führt automatisches Logout durch
  Future<void> _checkTokenExpiry() async {
    try {
      final validationResult = await validateToken();
      
      if (validationResult.isExpired) {
        await performAutomaticLogout(
          reason: 'Session ist abgelaufen',
          notifyUser: true,
        );
      } else if (!validationResult.isValid) {
        await performAutomaticLogout(
          reason: 'Ungültiges Token erkannt',
          notifyUser: true,
        );
      } else {
        // Token ist gültig - prüfe ob Warnung erforderlich
        await _checkForExpiryWarning(validationResult.payload!);
      }
    } catch (e) {
      _logger.e('Fehler bei Token-Expiry-Prüfung: $e');
    }
  }

  /// Prüft ob eine Expiry-Warnung gesendet werden soll
  Future<void> _checkForExpiryWarning(Map<String, dynamic> payload) async {
    if (!payload.containsKey('exp')) return;
    
    final expTimestamp = payload['exp'] as int;
    final expiry = DateTime.fromMillisecondsSinceEpoch(expTimestamp * 1000);
    final now = DateTime.now();
    final timeUntilExpiry = expiry.difference(now);
    
    // Warnung 5 Minuten vor Ablauf
    if (timeUntilExpiry.inMinutes <= 5 && timeUntilExpiry.inMinutes > 0) {
      _tokenExpiryController.add(TokenExpiryEvent.warning(
        'Session läuft in ${timeUntilExpiry.inMinutes} Minuten ab',
        timeUntilExpiry,
      ));
    }
  }

  /// Erneuert die Token-Überwachung nach Token-Update
  void _restartTokenExpiryMonitoring() {
    _tokenExpiryTimer?.cancel();
    _startTokenExpiryMonitoring();
  }

  /// Dekodiert JWT-Payload ohne Signatur-Verifikation (nur für Metadaten)
  Map<String, dynamic> _decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        throw FormatException('Ungültiges JWT-Token-Format');
      }
      
      // Base64-Payload dekodieren
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalized));
      
      return json.decode(decoded) as Map<String, dynamic>;
    } catch (e) {
      _logger.e('Fehler beim Dekodieren des JWT-Payloads: $e');
      rethrow;
    }
  }

  /// Prüft ob das gespeicherte Token abgelaufen ist
  Future<bool> _isTokenExpired() async {
    try {
      final expiryStr = await _secureStorage.read(key: _expiryKey);
      if (expiryStr == null) {
        // Kein Expiry gespeichert - Token als gültig betrachten
        return false;
      }
      
      final expiry = DateTime.parse(expiryStr);
      final now = DateTime.now();
      
      // 30 Sekunden Puffer für Netzwerk-Latenz
      final isExpired = now.isAfter(expiry.subtract(const Duration(seconds: 30)));
      
      if (isExpired) {
        _logger.w('Token ist abgelaufen: $expiryStr (jetzt: ${now.toIso8601String()})');
      }
      
      return isExpired;
    } catch (e) {
      _logger.e('Fehler beim Prüfen der Token-Gültigkeit: $e');
      // Bei Fehlern Token als abgelaufen betrachten
      return true;
    }
  }

  @override
  Future<void> dispose() async {
    _logger.d('TokenManager disposed');
    
    // Timer stoppen
    _tokenExpiryTimer?.cancel();
    _tokenExpiryTimer = null;
    
    // Stream Controller schließen
    await _tokenExpiryController.close();
  }
}

/// Ergebnis der Token-Validierung
class TokenValidationResult {
  final bool isValid;
  final bool isExpired;
  final String message;
  final Map<String, dynamic>? payload;

  const TokenValidationResult._({
    required this.isValid,
    required this.isExpired,
    required this.message,
    this.payload,
  });

  factory TokenValidationResult.valid(String message, Map<String, dynamic> payload) {
    return TokenValidationResult._(
      isValid: true,
      isExpired: false,
      message: message,
      payload: payload,
    );
  }

  factory TokenValidationResult.expired(String message) {
    return TokenValidationResult._(
      isValid: false,
      isExpired: true,
      message: message,
    );
  }

  factory TokenValidationResult.invalid(String message) {
    return TokenValidationResult._(
      isValid: false,
      isExpired: false,
      message: message,
    );
  }

  @override
  String toString() {
    return 'TokenValidationResult(isValid: $isValid, isExpired: $isExpired, message: $message)';
  }
}

/// Benutzer-Claims aus JWT-Token
class UserClaims {
  final String userId;
  final String? firstName;
  final String? lastName;
  final String? role;
  final bool isAdmin;
  final DateTime? expiry;

  const UserClaims({
    required this.userId,
    this.firstName,
    this.lastName,
    this.role,
    required this.isAdmin,
    this.expiry,
  });

  /// Vollständiger Name des Benutzers
  String get fullName {
    final parts = <String>[];
    if (firstName?.isNotEmpty == true) parts.add(firstName!);
    if (lastName?.isNotEmpty == true) parts.add(lastName!);
    return parts.isEmpty ? 'Unbekannt' : parts.join(' ');
  }

  /// Prüft ob der Benutzer eine bestimmte Rolle hat
  bool hasRole(String role) {
    return this.role?.toLowerCase() == role.toLowerCase();
  }

  @override
  String toString() {
    return 'UserClaims(userId: $userId, name: $fullName, role: $role, isAdmin: $isAdmin)';
  }
}

/// Event für Token-Expiry-Benachrichtigungen
class TokenExpiryEvent {
  final TokenExpiryEventType type;
  final String message;
  final Duration? timeUntilExpiry;

  const TokenExpiryEvent._({
    required this.type,
    required this.message,
    this.timeUntilExpiry,
  });

  factory TokenExpiryEvent.warning(String message, Duration timeUntilExpiry) {
    return TokenExpiryEvent._(
      type: TokenExpiryEventType.warning,
      message: message,
      timeUntilExpiry: timeUntilExpiry,
    );
  }

  factory TokenExpiryEvent.logout(String message) {
    return TokenExpiryEvent._(
      type: TokenExpiryEventType.logout,
      message: message,
    );
  }

  @override
  String toString() {
    return 'TokenExpiryEvent(type: $type, message: $message, timeUntilExpiry: $timeUntilExpiry)';
  }
}

/// Typ des Token-Expiry-Events
enum TokenExpiryEventType {
  warning,  // Warnung vor Ablauf
  logout,   // Automatisches Logout
}