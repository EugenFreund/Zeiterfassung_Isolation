import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';

/// Retry-Mechanismus für Admin-API-Aufrufe
/// 
/// Implementiert exponential backoff und intelligente Retry-Logik
/// für verschiedene Arten von Fehlern
class RetryMechanism {
  /// Führt eine Operation mit automatischen Wiederholungen aus
  static Future<T> executeWithRetry<T>(
    Future<T> Function() operation, {
    int maxRetries = 3,
    Duration initialDelay = const Duration(seconds: 1),
    double backoffMultiplier = 2.0,
    Duration maxDelay = const Duration(seconds: 30),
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
        
        // Prüfe ob Retry sinnvoll ist
        if (attempt > maxRetries || !_shouldRetryError(error, shouldRetry)) {
          rethrow;
        }

        // Informiere über Retry-Versuch
        onRetry?.call(attempt, error);

        // Warte vor nächstem Versuch
        await Future.delayed(currentDelay);
        
        // Erhöhe Delay für nächsten Versuch (exponential backoff)
        currentDelay = Duration(
          milliseconds: min(
            (currentDelay.inMilliseconds * backoffMultiplier).round(),
            maxDelay.inMilliseconds,
          ),
        );
      }
    }

    // Sollte nie erreicht werden, aber für Typsicherheit
    throw StateError('Retry loop ended unexpectedly');
  }

  /// Führt eine Operation mit UI-Feedback für Retries aus
  static Future<T?> executeWithRetryUI<T>(
    BuildContext context,
    Future<T> Function() operation, {
    String operationName = 'Operation',
    int maxRetries = 3,
    Duration initialDelay = const Duration(seconds: 1),
    bool showRetryDialog = true,
  }) async {
    int attempt = 0;
    
    while (attempt <= maxRetries) {
      try {
        return await operation();
      } catch (error) {
        attempt++;
        
        if (attempt > maxRetries || !_shouldRetryError(error)) {
          // Zeige finalen Fehler
          if (context.mounted) {
            _showFinalErrorDialog(context, error, operationName);
          }
          return null;
        }

        // Zeige Retry-Dialog
        if (showRetryDialog && context.mounted) {
          final shouldContinue = await _showRetryDialog(
            context,
            error,
            operationName,
            attempt,
            maxRetries,
          );
          
          if (!shouldContinue) {
            return null;
          }
        }

        // Warte vor nächstem Versuch
        await Future.delayed(initialDelay);
      }
    }

    return null;
  }

  /// Erstellt einen Retry-Button für manuelle Wiederholungen
  static Widget buildRetryButton({
    required VoidCallback onRetry,
    String label = 'Erneut versuchen',
    IconData icon = Icons.refresh,
    bool isLoading = false,
  }) {
    return ElevatedButton.icon(
      onPressed: isLoading ? null : onRetry,
      icon: isLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
    );
  }

  /// Erstellt ein Widget mit automatischem Retry
  static Widget buildAutoRetryWidget({
    required Future<Widget> Function() builder,
    int maxRetries = 3,
    Duration retryDelay = const Duration(seconds: 2),
    String loadingMessage = 'Lädt...',
    String retryMessage = 'Verbindung wird wiederhergestellt...',
  }) {
    return _AutoRetryWidget(
      builder: builder,
      maxRetries: maxRetries,
      retryDelay: retryDelay,
      loadingMessage: loadingMessage,
      retryMessage: retryMessage,
    );
  }

  /// Prüft ob ein Fehler für Retry geeignet ist
  static bool _shouldRetryError(
    dynamic error, [
    bool Function(dynamic error)? customShouldRetry,
  ]) {
    // Verwende custom Logik wenn vorhanden
    if (customShouldRetry != null) {
      return customShouldRetry(error);
    }

    // Standard Retry-Logik
    if (error is AuthException) {
      switch (error.type) {
        case AuthErrorType.networkError:
        case AuthErrorType.timeoutError:
        case AuthErrorType.serverError:
          return true;
        case AuthErrorType.insufficientPermissions:
        case AuthErrorType.invalidCredentials:
        case AuthErrorType.userNotFound:
        case AuthErrorType.userAlreadyExists:
        case AuthErrorType.validationError:
          return false;
        case AuthErrorType.unknownError:
        default:
          return true; // Bei unbekannten Fehlern versuchen
      }
    }

    // Bei anderen Exceptions versuchen
    return true;
  }

  /// Zeigt Retry-Dialog
  static Future<bool> _showRetryDialog(
    BuildContext context,
    dynamic error,
    String operationName,
    int currentAttempt,
    int maxRetries,
  ) async {
    if (!context.mounted) return false;

    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning, color: Colors.orange),
              SizedBox(width: 8),
              Text('Fehler aufgetreten'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$operationName ist fehlgeschlagen.',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Versuch $currentAttempt von $maxRetries',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error, color: Colors.red.shade700, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _getShortErrorMessage(error),
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Abbrechen'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Erneut versuchen'),
            ),
          ],
        );
      },
    ) ?? false;
  }

  /// Zeigt finalen Fehlerdialog
  static void _showFinalErrorDialog(
    BuildContext context,
    dynamic error,
    String operationName,
  ) {
    if (!context.mounted) return;

    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text('Operation fehlgeschlagen'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$operationName konnte nicht ausgeführt werden.',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error, color: Colors.red.shade700, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _getShortErrorMessage(error),
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  /// Gibt eine kurze Fehlermeldung zurück
  static String _getShortErrorMessage(dynamic error) {
    if (error is AuthException) {
      switch (error.type) {
        case AuthErrorType.networkError:
          return 'Keine Internetverbindung';
        case AuthErrorType.timeoutError:
          return 'Zeitüberschreitung';
        case AuthErrorType.serverError:
          return 'Serverfehler';
        case AuthErrorType.insufficientPermissions:
          return 'Keine Berechtigung';
        default:
          return error.message.isNotEmpty ? error.message : 'Unbekannter Fehler';
      }
    }
    return error.toString();
  }
}

/// Widget für automatische Retry-Funktionalität
class _AutoRetryWidget extends StatefulWidget {
  final Future<Widget> Function() builder;
  final int maxRetries;
  final Duration retryDelay;
  final String loadingMessage;
  final String retryMessage;

  const _AutoRetryWidget({
    required this.builder,
    required this.maxRetries,
    required this.retryDelay,
    required this.loadingMessage,
    required this.retryMessage,
  });

  @override
  State<_AutoRetryWidget> createState() => _AutoRetryWidgetState();
}

class _AutoRetryWidgetState extends State<_AutoRetryWidget> {
  int _currentAttempt = 0;
  bool _isRetrying = false;
  dynamic _lastError;
  Widget? _content;

  @override
  void initState() {
    super.initState();
    _loadContent();
  }

  Future<void> _loadContent() async {
    setState(() {
      _isRetrying = _currentAttempt > 0;
    });

    try {
      final content = await widget.builder();
      if (mounted) {
        setState(() {
          _content = content;
          _lastError = null;
          _isRetrying = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _lastError = error;
          _isRetrying = false;
        });

        // Automatischer Retry wenn möglich
        if (_currentAttempt < widget.maxRetries && 
            RetryMechanism._shouldRetryError(error)) {
          _currentAttempt++;
          await Future.delayed(widget.retryDelay);
          if (mounted) {
            _loadContent();
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_content != null) {
      return _content!;
    }

    if (_isRetrying) {
      return Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              widget.retryMessage,
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Versuch $_currentAttempt von ${widget.maxRetries}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    if (_lastError != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error,
              color: Colors.red,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              RetryMechanism._getShortErrorMessage(_lastError),
              style: const TextStyle(
                color: Colors.red,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            RetryMechanism.buildRetryButton(
              onRetry: () {
                _currentAttempt = 0;
                _loadContent();
              },
            ),
          ],
        ),
      );
    }

    // Initial loading
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            widget.loadingMessage,
            style: const TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}