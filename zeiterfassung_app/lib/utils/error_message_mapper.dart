import '../models/api_exception.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';

/// Utility-Klasse für die Zuordnung von Fehlern zu benutzerfreundlichen Nachrichten
/// 
/// Bietet einheitliche Fehlerbehandlung für die gesamte App
class ErrorMessageMapper {
  /// Gibt eine generische Fehlermeldung für jeden Fehlertyp zurück
  static String getGenericErrorMessage(dynamic error) {
    if (error is ApiException) {
      return error.userFriendlyMessage;
    }
    
    if (error is AuthException) {
      switch (error.type) {
        case AuthErrorType.networkError:
          return 'Keine Internetverbindung - bitte Verbindung prüfen';
        case AuthErrorType.serverError:
          return 'Server-Fehler - bitte später versuchen';
        case AuthErrorType.invalidCredentials:
          return 'Ungültige Anmeldedaten';
        case AuthErrorType.insufficientPermissions:
          return 'Keine Berechtigung für diese Aktion';
        case AuthErrorType.userNotFound:
          return 'Benutzer nicht gefunden';
        case AuthErrorType.userAlreadyExists:
          return 'Benutzer existiert bereits';
        case AuthErrorType.unknown:
        default:
          return error.message;
      }
    }
    
    if (error is Exception) {
      return error.toString().replaceFirst('Exception: ', '');
    }
    
    return error?.toString() ?? 'Unbekannter Fehler';
  }

  /// Gibt eine vorgeschlagene Aktion für den Fehler zurück
  static String? getSuggestedAction(dynamic error) {
    if (error is ApiException) {
      switch (error.errorType) {
        case ApiErrorType.networkError:
          return 'Überprüfen Sie Ihre Internetverbindung und versuchen Sie es erneut.';
        case ApiErrorType.authenticationError:
          return 'Bitte melden Sie sich erneut an.';
        case ApiErrorType.authorizationError:
          return 'Wenden Sie sich an Ihren Administrator für die erforderlichen Berechtigungen.';
        case ApiErrorType.validationError:
          return 'Überprüfen Sie Ihre Eingaben und korrigieren Sie eventuelle Fehler.';
        case ApiErrorType.serverError:
        case ApiErrorType.serverUnavailable:
          return 'Versuchen Sie es in einigen Minuten erneut.';
        case ApiErrorType.notFoundError:
          return 'Die angeforderten Daten sind möglicherweise nicht mehr verfügbar.';
        case ApiErrorType.conflictError:
          return 'Die Daten wurden bereits geändert. Laden Sie die Seite neu.';
        default:
          return null;
      }
    }
    
    if (error is AuthException) {
      switch (error.type) {
        case AuthErrorType.networkError:
          return 'Überprüfen Sie Ihre Internetverbindung.';
        case AuthErrorType.invalidCredentials:
          return 'Überprüfen Sie Ihre Anmeldedaten.';
        case AuthErrorType.insufficientPermissions:
          return 'Wenden Sie sich an Ihren Administrator.';
        case AuthErrorType.serverError:
          return 'Versuchen Sie es später erneut.';
        default:
          return null;
      }
    }
    
    return null;
  }

  /// Prüft ob der Fehler ein Logout erfordert (401 Unauthorized)
  static bool requiresLogout(dynamic error) {
    if (error is ApiException) {
      return error.errorType == ApiErrorType.authenticationError;
    }
    
    if (error is AuthException) {
      return error.type == AuthErrorType.invalidCredentials;
    }
    
    // Prüfe auch String-basierte Fehler
    final errorString = error.toString().toLowerCase();
    return errorString.contains('401') || 
           errorString.contains('unauthorized') ||
           errorString.contains('session') ||
           errorString.contains('token');
  }

  /// Bestimmt die Schwere des Fehlers
  static ErrorSeverity getErrorSeverity(dynamic error) {
    if (error is ApiException) {
      switch (error.errorType) {
        case ApiErrorType.authenticationError:
        case ApiErrorType.authorizationError:
          return ErrorSeverity.critical;
        case ApiErrorType.serverError:
        case ApiErrorType.serverUnavailable:
          return ErrorSeverity.high;
        case ApiErrorType.validationError:
        case ApiErrorType.conflictError:
          return ErrorSeverity.medium;
        case ApiErrorType.networkError:
        case ApiErrorType.notFoundError:
          return ErrorSeverity.low;
        default:
          return ErrorSeverity.medium;
      }
    }
    
    if (error is AuthException) {
      switch (error.type) {
        case AuthErrorType.invalidCredentials:
        case AuthErrorType.insufficientPermissions:
          return ErrorSeverity.critical;
        case AuthErrorType.serverError:
          return ErrorSeverity.high;
        case AuthErrorType.networkError:
          return ErrorSeverity.medium;
        default:
          return ErrorSeverity.low;
      }
    }
    
    return ErrorSeverity.medium;
  }

  /// Bestimmt ob der Fehler automatisch wiederholt werden sollte
  static bool shouldAutoRetry(dynamic error) {
    if (error is ApiException) {
      switch (error.errorType) {
        case ApiErrorType.networkError:
        case ApiErrorType.serverError:
        case ApiErrorType.serverUnavailable:
          return true;
        default:
          return false;
      }
    }
    
    if (error is AuthException) {
      switch (error.type) {
        case AuthErrorType.networkError:
        case AuthErrorType.serverError:
          return true;
        default:
          return false;
      }
    }
    
    return false;
  }

  /// Gibt die empfohlene Retry-Verzögerung zurück
  static Duration getRetryDelay(dynamic error, int attemptNumber) {
    final baseDuration = Duration(milliseconds: 500);
    final multiplier = shouldAutoRetry(error) ? attemptNumber : 1;
    
    return Duration(
      milliseconds: (baseDuration.inMilliseconds * multiplier).clamp(500, 5000),
    );
  }

  /// Konvertiert Fehler zu einem strukturierten Error-Objekt
  static StructuredError toStructuredError(dynamic error) {
    return StructuredError(
      message: getGenericErrorMessage(error),
      suggestedAction: getSuggestedAction(error),
      severity: getErrorSeverity(error),
      requiresLogout: requiresLogout(error),
      shouldAutoRetry: shouldAutoRetry(error),
      originalError: error,
    );
  }
}

/// Schweregrad von Fehlern
enum ErrorSeverity {
  low,      // Informativ, beeinträchtigt Funktionalität nicht
  medium,   // Beeinträchtigt einige Funktionen
  high,     // Beeinträchtigt wichtige Funktionen
  critical, // Verhindert weitere Nutzung
}

/// Strukturiertes Error-Objekt für einheitliche Behandlung
class StructuredError {
  final String message;
  final String? suggestedAction;
  final ErrorSeverity severity;
  final bool requiresLogout;
  final bool shouldAutoRetry;
  final dynamic originalError;

  const StructuredError({
    required this.message,
    this.suggestedAction,
    required this.severity,
    required this.requiresLogout,
    required this.shouldAutoRetry,
    this.originalError,
  });

  /// Prüft ob es sich um einen kritischen Fehler handelt
  bool get isCritical => severity == ErrorSeverity.critical;

  /// Prüft ob es sich um einen schwerwiegenden Fehler handelt
  bool get isHighSeverity => severity == ErrorSeverity.high || severity == ErrorSeverity.critical;

  @override
  String toString() {
    return 'StructuredError(message: $message, severity: $severity, requiresLogout: $requiresLogout)';
  }
}