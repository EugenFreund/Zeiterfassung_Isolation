import 'dart:async';
import 'dart:math';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';
import '../models/api_exception.dart';

/// Retry-Mechanismus für fehlerhafte Operationen
/// Implementiert exponential backoff und intelligente Retry-Logik
class RetryMechanism {
  /// Führt eine Operation mit Retry-Logik aus
  static Future<T> executeWithRetry<T>(
    Future<T> Function() operation, {
    int maxRetries = 3,
    Duration initialDelay = const Duration(milliseconds: 500),
    double backoffMultiplier = 2.0,
    Duration maxDelay = const Duration(seconds: 10),
    bool Function(dynamic error)? shouldRetry,
    void Function(int attempt, dynamic error)? onRetry,
  }) async {
    int attempt = 0;
    Duration currentDelay = initialDelay;

    while (attempt <= maxRetries) {
      try {
        return await operation();
      } catch (error) {
        attempt++;
        
        // Prüfe ob wir noch weitere Versuche haben
        if (attempt > maxRetries) {
          rethrow;
        }
        
        // Prüfe ob ein Retry sinnvoll ist
        if (shouldRetry != null && !shouldRetry(error)) {
          rethrow;
        }
        
        // Standard-Retry-Logik basierend auf Fehlertyp
        if (!_shouldRetryByDefault(error)) {
          rethrow;
        }
        
        // Benachrichtige über Retry-Versuch
        onRetry?.call(attempt, error);
        
        // Warte mit exponential backoff
        await Future.delayed(currentDelay);
        
        // Erhöhe Delay für nächsten Versuch
        currentDelay = Duration(
          milliseconds: min(
            (currentDelay.inMilliseconds * backoffMultiplier).round(),
            maxDelay.inMilliseconds,
          ),
        );
      }
    }
    
    // Sollte nie erreicht werden, aber für Typsicherheit
    throw Exception('Retry-Mechanismus: Unerwarteter Zustand');
  }

  /// Bestimmt ob ein Retry basierend auf dem Fehlertyp sinnvoll ist
  static bool _shouldRetryByDefault(dynamic error) {
    if (error is ApiException) {
      switch (error.errorType) {
        case ApiErrorType.networkError:
        case ApiErrorType.serverError:
        case ApiErrorType.serverUnavailable:
          return true; // Netzwerk- und Server-Fehler können temporär sein
        
        case ApiErrorType.authenticationError:
        case ApiErrorType.authorizationError:
        case ApiErrorType.validationError:
        case ApiErrorType.notFoundError:
        case ApiErrorType.conflictError:
          return false; // Diese Fehler sind permanent
        
        case ApiErrorType.parseError:
        case ApiErrorType.cancelled:
        case ApiErrorType.unknown:
        default:
          return false; // Unbekannte Fehler nicht wiederholen
      }
    }
    
    if (error is AuthException) {
      switch (error.type) {
        case AuthErrorType.networkError:
        case AuthErrorType.serverError:
          return true; // Netzwerk- und Server-Fehler können temporär sein
        
        case AuthErrorType.invalidCredentials:
        case AuthErrorType.insufficientPermissions:
        case AuthErrorType.userNotFound:
        case AuthErrorType.userAlreadyExists:
          return false; // Diese Fehler sind permanent
        
        case AuthErrorType.unknown:
        default:
          return false; // Unbekannte Fehler nicht wiederholen
      }
    }
    
    // Für andere Exception-Typen: nur bei bestimmten Fehlern wiederholen
    if (error is TimeoutException || 
        error is SocketException ||
        error.toString().contains('Connection') ||
        error.toString().contains('timeout')) {
      return true;
    }
    
    return false; // Standard: nicht wiederholen
  }

  /// Spezialisierte Retry-Logik für Authentifizierung
  static Future<T> executeAuthRetry<T>(
    Future<T> Function() operation, {
    int maxRetries = 2,
    Duration initialDelay = const Duration(milliseconds: 1000),
    void Function(int attempt, dynamic error)? onRetry,
  }) async {
    return executeWithRetry(
      operation,
      maxRetries: maxRetries,
      initialDelay: initialDelay,
      shouldRetry: (error) {
        // Nur bei Netzwerk- und Server-Fehlern wiederholen
        if (error is AuthException) {
          return error.type == AuthErrorType.networkError ||
                 error.type == AuthErrorType.serverError;
        }
        if (error is ApiException) {
          return error.errorType == ApiErrorType.networkError ||
                 error.errorType == ApiErrorType.serverError ||
                 error.errorType == ApiErrorType.serverUnavailable;
        }
        return false;
      },
      onRetry: onRetry,
    );
  }

  /// Spezialisierte Retry-Logik für API-Calls
  static Future<T> executeApiRetry<T>(
    Future<T> Function() operation, {
    int maxRetries = 3,
    Duration initialDelay = const Duration(milliseconds: 500),
    void Function(int attempt, dynamic error)? onRetry,
  }) async {
    return executeWithRetry(
      operation,
      maxRetries: maxRetries,
      initialDelay: initialDelay,
      shouldRetry: (error) {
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
        return _shouldRetryByDefault(error);
      },
      onRetry: onRetry,
    );
  }

  /// Retry-Logik für kritische Operationen (mehr Versuche)
  static Future<T> executeCriticalRetry<T>(
    Future<T> Function() operation, {
    int maxRetries = 5,
    Duration initialDelay = const Duration(milliseconds: 1000),
    void Function(int attempt, dynamic error)? onRetry,
  }) async {
    return executeWithRetry(
      operation,
      maxRetries: maxRetries,
      initialDelay: initialDelay,
      backoffMultiplier: 1.5, // Langsamerer Backoff für kritische Ops
      maxDelay: const Duration(seconds: 30),
      onRetry: onRetry,
    );
  }

  /// Schnelle Retry-Logik für unkritische Operationen
  static Future<T> executeFastRetry<T>(
    Future<T> Function() operation, {
    int maxRetries = 2,
    Duration initialDelay = const Duration(milliseconds: 200),
    void Function(int attempt, dynamic error)? onRetry,
  }) async {
    return executeWithRetry(
      operation,
      maxRetries: maxRetries,
      initialDelay: initialDelay,
      backoffMultiplier: 1.5,
      maxDelay: const Duration(seconds: 2),
      onRetry: onRetry,
    );
  }

  /// Utility-Methode: Prüft ob ein Fehler als temporär eingestuft wird
  static bool isTemporaryError(dynamic error) {
    return _shouldRetryByDefault(error);
  }

  /// Utility-Methode: Berechnet die nächste Retry-Verzögerung
  static Duration calculateNextDelay(
    int attempt,
    Duration initialDelay,
    double backoffMultiplier,
    Duration maxDelay,
  ) {
    final calculatedDelay = Duration(
      milliseconds: (initialDelay.inMilliseconds * 
                    pow(backoffMultiplier, attempt - 1)).round(),
    );
    
    return Duration(
      milliseconds: min(calculatedDelay.inMilliseconds, maxDelay.inMilliseconds),
    );
  }
}

/// Mixin für Widgets die Retry-Funktionalität benötigen
mixin RetryMixin<T extends StatefulWidget> on State<T> {
  /// Führt eine Operation mit Retry aus und zeigt Feedback
  Future<R> executeWithRetryFeedback<R>(
    Future<R> Function() operation, {
    int maxRetries = 3,
    String? operationName,
    bool showRetryFeedback = true,
  }) async {
    return RetryMechanism.executeWithRetry(
      operation,
      maxRetries: maxRetries,
      onRetry: showRetryFeedback ? (attempt, error) {
        if (mounted) {
          final message = operationName != null
              ? 'Wiederhole $operationName... Versuch $attempt'
              : 'Wiederhole Vorgang... Versuch $attempt';
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              duration: const Duration(seconds: 2),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } : null,
    );
  }
}