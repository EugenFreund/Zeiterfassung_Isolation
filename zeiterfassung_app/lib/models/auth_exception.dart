import 'auth_error_type.dart';

/// Exception-Klasse für Authentifizierungs-Fehler
class AuthException implements Exception {
  final AuthErrorType type;
  final String message;
  final dynamic originalError;

  AuthException(
    this.type,
    this.message, [
    this.originalError,
  ]);

  @override
  String toString() {
    if (originalError != null) {
      return 'AuthException($type): $message (Original: $originalError)';
    }
    return 'AuthException($type): $message';
  }
}
