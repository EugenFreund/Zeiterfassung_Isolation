import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';
import '../config/service_locator.dart';
import '../services/auth_service.dart';

/// Token Manager für JWT-Token-Verwaltung
/// Implementiert sichere Token-Speicherung, Validierung und automatisches Logout
class TokenManager implements Disposable {
  final FlutterSecureStorage _secureStorage;
  final Logger _logger;

  static const String _tokenKey = 'jwt_token';
  static const String _expiryKey = 'token_expiry';
  static const String _userDataKey = 'user_data';

  final StreamController<TokenExpiryEvent> _tokenExpiryController =
      StreamController<TokenExpiryEvent>.broadcast();
  Timer? _tokenExpiryTimer;

  TokenManager({
    required FlutterSecureStorage secureStorage,
    required Logger logger,
  }) : _secureStorage = secureStorage,
       _logger = logger {
    _startTokenExpiryMonitoring();
  }

  Stream<TokenExpiryEvent> get tokenExpiryStream =>
      _tokenExpiryController.stream;

  /// Speichert JWT-Token sicher
  Future<void> saveToken(String token) async {
    try {
      final payload = _decodeJwtPayload(token);

      DateTime? expiry;
      if (payload.containsKey('exp')) {
        final expTimestamp = payload['exp'] as int;
        expiry = DateTime.fromMillisecondsSinceEpoch(expTimestamp * 1000);
      }

      final userData = <String, dynamic>{};
      if (payload.containsKey('sub')) userData['userId'] = payload['sub'];
      if (payload.containsKey('given_name')) {
        userData['firstName'] = payload['given_name'];
      }
      if (payload.containsKey('family_name')) {
        userData['lastName'] = payload['family_name'];
      }
      if (payload.containsKey('first_name')) {
        userData['firstName'] = payload['first_name'];
      }
      if (payload.containsKey('last_name')) {
        userData['lastName'] = payload['last_name'];
      }

      if (payload.containsKey('role')) {
        final roleValue = payload['role'];
        if (roleValue is List && roleValue.isNotEmpty) {
          userData['role'] = roleValue.first.toString();
        } else if (roleValue is String) {
          userData['role'] = roleValue;
        }
      }

      if (payload.containsKey('is_admin')) {
        final adminValue = payload['is_admin'];
        if (adminValue is bool) {
          userData['isAdmin'] = adminValue;
        } else if (adminValue is String) {
          userData['isAdmin'] = adminValue.toLowerCase() == 'true';
        }
      }

      await _secureStorage.write(key: _tokenKey, value: token);
      if (expiry != null) {
        await _secureStorage.write(
          key: _expiryKey,
          value: expiry.toIso8601String(),
        );
      }
      if (userData.isNotEmpty) {
        await _secureStorage.write(
          key: _userDataKey,
          value: json.encode(userData),
        );
      }

      _logger.i('JWT-Token erfolgreich gespeichert');
      _restartTokenExpiryMonitoring();
    } catch (e) {
      _logger.e('Fehler beim Speichern des JWT-Tokens: $e');
      rethrow;
    }
  }

  /// Gibt gespeichertes JWT-Token zurück
  Future<String?> getToken() async {
    try {
      final token = await _secureStorage.read(key: _tokenKey);
      if (token == null) return null;

      if (await _isTokenExpired()) {
        await clearToken();
        return null;
      }
      return token;
    } catch (e) {
      _logger.e('Fehler beim Laden des JWT-Tokens: $e');
      return null;
    }
  }

  /// Löscht alle gespeicherten Token
  Future<void> clearToken() async {
    try {
      await Future.wait([
        _secureStorage.delete(key: _tokenKey),
        _secureStorage.delete(key: _expiryKey),
        _secureStorage.delete(key: _userDataKey),
      ]);
      _logger.i('Alle Token-Daten gelöscht');
    } catch (e) {
      _logger.e('Fehler beim Löschen der Token-Daten: $e');
      rethrow;
    }
  }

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

  Future<bool> hasValidToken() async {
    final token = await getToken();
    return token != null;
  }

  Future<TokenValidationResult> validateToken() async {
    try {
      final token = await _secureStorage.read(key: _tokenKey);
      if (token == null) {
        return TokenValidationResult.invalid('Kein Token gefunden');
      }

      final parts = token.split('.');
      if (parts.length != 3) {
        await clearToken();
        return TokenValidationResult.invalid('Ungültiges JWT-Format');
      }

      Map<String, dynamic> payload = _decodeJwtPayload(token);

      if (payload.containsKey('exp')) {
        final expTimestamp = payload['exp'] as int;
        final expiry = DateTime.fromMillisecondsSinceEpoch(expTimestamp * 1000);
        if (DateTime.now().isAfter(
          expiry.subtract(const Duration(seconds: 30)),
        )) {
          await clearToken();
          return TokenValidationResult.expired('Token abgelaufen');
        }
      }

      return TokenValidationResult.valid('Token ist gültig', payload);
    } catch (e) {
      _logger.e('Fehler bei Token-Validierung: $e');
      await clearToken();
      return TokenValidationResult.invalid('Fehler bei Validierung');
    }
  }

  Future<UserClaims?> getUserClaims() async {
    final validationResult = await validateToken();
    if (!validationResult.isValid) return null;

    final payload = validationResult.payload!;
    String? rolle;
    if (payload.containsKey('role')) {
      final roleValue = payload['role'];
      rolle = (roleValue is List && roleValue.isNotEmpty)
          ? roleValue.first.toString()
          : roleValue?.toString();
    }

    bool isAdmin = false;
    if (payload.containsKey('is_admin')) {
      final adminValue = payload['is_admin'];
      isAdmin = adminValue is bool
          ? adminValue
          : adminValue.toString().toLowerCase() == 'true';
    }

    return UserClaims(
      userId: payload['sub'] as String,
      firstName:
          payload['given_name'] as String? ?? payload['first_name'] as String?,
      lastName:
          payload['family_name'] as String? ?? payload['last_name'] as String?,
      role: rolle,
      isAdmin: isAdmin,
      expiry: payload.containsKey('exp')
          ? DateTime.fromMillisecondsSinceEpoch((payload['exp'] as int) * 1000)
          : null,
    );
  }

  Future<void> performAutomaticLogout({
    required String reason,
    bool notifyUser = true,
  }) async {
    try {
      _logger.w('Automatisches Logout: $reason');
      await clearToken();
      _tokenExpiryTimer?.cancel();
      if (notifyUser) {
        _tokenExpiryController.add(TokenExpiryEvent.logout(reason));
      }
    } catch (e) {
      _logger.e('Fehler beim Logout: $e');
    }
  }

  void _startTokenExpiryMonitoring() {
    _tokenExpiryTimer = Timer.periodic(const Duration(minutes: 5), (
      timer,
    ) async {
      final validationResult = await validateToken();
      if (validationResult.isExpired) {
        await performAutomaticLogout(reason: 'Session abgelaufen');
      } else if (validationResult.isValid) {
        await _checkForExpiryWarning(validationResult.payload!);
      }
    });
  }

  Future<void> _checkForExpiryWarning(Map<String, dynamic> payload) async {
    if (!payload.containsKey('exp')) return;
    final expTimestamp = payload['exp'] as int;
    final expiry = DateTime.fromMillisecondsSinceEpoch(expTimestamp * 1000);
    final timeUntilExpiry = expiry.difference(DateTime.now());

    if (timeUntilExpiry.inHours <= 24) {
      try {
        final authService = ServiceLocator.get<AuthService>();
        await authService.refreshToken();
      } catch (e) {
        _logger.e('Fehler beim Session-Refresh: $e');
      }
    }
  }

  void _restartTokenExpiryMonitoring() {
    _tokenExpiryTimer?.cancel();
    _startTokenExpiryMonitoring();
  }

  Map<String, dynamic> _decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalized));
      return json.decode(decoded) as Map<String, dynamic>;
    } catch (e) {
      _logger.e('Fehler beim Dekodieren des JWT-Payloads: $e');
      rethrow;
    }
  }

  Future<bool> _isTokenExpired() async {
    try {
      final expiryStr = await _secureStorage.read(key: _expiryKey);
      if (expiryStr == null) return false;
      final expiry = DateTime.parse(expiryStr);
      return DateTime.now().isAfter(
        expiry.subtract(const Duration(seconds: 30)),
      );
    } catch (_) {
      return true;
    }
  }

  @override
  Future<void> dispose() async {
    _tokenExpiryTimer?.cancel();
    await _tokenExpiryController.close();
  }
}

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
  factory TokenValidationResult.valid(
    String message,
    Map<String, dynamic> payload,
  ) => TokenValidationResult._(
    isValid: true,
    isExpired: false,
    message: message,
    payload: payload,
  );
  factory TokenValidationResult.expired(String message) =>
      TokenValidationResult._(
        isValid: false,
        isExpired: true,
        message: message,
      );
  factory TokenValidationResult.invalid(String message) =>
      TokenValidationResult._(
        isValid: false,
        isExpired: false,
        message: message,
      );
}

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
  String get fullName =>
      [
        firstName,
        lastName,
      ].where((s) => s != null && s.isNotEmpty).join(' ').isEmpty
      ? 'Unbekannt'
      : [firstName, lastName].where((s) => s != null && s.isNotEmpty).join(' ');

  /// Prüft ob der Benutzer eine bestimmte Rolle hat
  bool hasRole(String role) {
    return this.role?.toLowerCase() == role.toLowerCase();
  }
}

class TokenExpiryEvent {
  final TokenExpiryEventType type;
  final String message;
  const TokenExpiryEvent._({required this.type, required this.message});
  factory TokenExpiryEvent.logout(String message) =>
      TokenExpiryEvent._(type: TokenExpiryEventType.logout, message: message);
}

enum TokenExpiryEventType { logout }
