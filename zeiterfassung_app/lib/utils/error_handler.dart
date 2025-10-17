import 'package:flutter/material.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';

/// Umfassende Fehlerbehandlung für Admin-Funktionen
/// 
/// Bietet einheitliche Fehlerbehandlung, Benutzerfreundliche Nachrichten
/// und Retry-Mechanismen für alle Admin-Operationen
class AdminErrorHandler {
  /// Zeigt eine benutzerfreundliche Fehlermeldung als SnackBar
  static void showErrorSnackBar(
    BuildContext context,
    dynamic error, {
    Duration duration = const Duration(seconds: 5),
    bool showRetry = false,
    VoidCallback? onRetry,
  }) {
    if (!context.mounted) return;

    final errorMessage = _getErrorMessage(error);
    final errorType = _getErrorType(error);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _getErrorIcon(errorType),
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                errorMessage,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: _getErrorColor(errorType),
        duration: duration,
        action: showRetry && onRetry != null
            ? SnackBarAction(
                label: 'Wiederholen',
                textColor: Colors.white,
                onPressed: onRetry,
              )
            : null,
      ),
    );
  }

  /// Zeigt einen detaillierten Fehlerdialog
  static void showErrorDialog(
    BuildContext context,
    dynamic error, {
    String? title,
    bool showRetry = false,
    VoidCallback? onRetry,
  }) {
    if (!context.mounted) return;

    final errorMessage = _getErrorMessage(error);
    final errorType = _getErrorType(error);
    final errorDetails = _getErrorDetails(error);
    
    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                _getErrorIcon(errorType),
                color: _getErrorColor(errorType),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title ?? _getErrorTitle(errorType),
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                errorMessage,
                style: const TextStyle(fontSize: 16),
              ),
              if (errorDetails != null) ...[
                const SizedBox(height: 12),
                ExpansionTile(
                  title: const Text(
                    'Technische Details',
                    style: TextStyle(fontSize: 14),
                  ),
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: SelectableText(
                        errorDetails,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _buildErrorSuggestions(errorType),
            ],
          ),
          actions: [
            if (showRetry && onRetry != null)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onRetry();
                },
                child: const Text('Wiederholen'),
              ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  /// Erstellt ein Error-Widget für Inline-Anzeige
  static Widget buildErrorWidget(
    dynamic error, {
    VoidCallback? onRetry,
    String? customMessage,
  }) {
    final errorMessage = customMessage ?? _getErrorMessage(error);
    final errorType = _getErrorType(error);
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _getErrorColor(errorType).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _getErrorColor(errorType).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getErrorIcon(errorType),
            color: _getErrorColor(errorType),
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            errorMessage,
            style: TextStyle(
              color: _getErrorColor(errorType),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Erneut versuchen'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _getErrorColor(errorType),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Erstellt ein Loading-Widget mit Fehlerbehandlung
  static Widget buildLoadingWidget({
    String message = 'Lädt...',
    VoidCallback? onCancel,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          if (onCancel != null) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: onCancel,
              child: const Text('Abbrechen'),
            ),
          ],
        ],
      ),
    );
  }

  /// Wrapper für sichere Async-Operationen mit Fehlerbehandlung
  static Future<T?> safeAsyncOperation<T>(
    Future<T> Function() operation, {
    required BuildContext context,
    String? loadingMessage,
    String? successMessage,
    bool showLoadingDialog = false,
    bool showSuccessSnackBar = false,
    VoidCallback? onSuccess,
    Function(dynamic error)? onError,
  }) async {
    BuildContext? dialogContext;
    
    try {
      // Zeige Loading-Dialog wenn gewünscht
      if (showLoadingDialog && context.mounted) {
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            dialogContext = context;
            return AlertDialog(
              content: buildLoadingWidget(
                message: loadingMessage ?? 'Lädt...',
              ),
            );
          },
        );
      }

      // Führe Operation aus
      final result = await operation();

      // Schließe Loading-Dialog
      if (dialogContext != null && dialogContext!.mounted) {
        Navigator.of(dialogContext!).pop();
      }

      // Zeige Erfolgsmeldung
      if (showSuccessSnackBar && context.mounted && successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text(successMessage),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      // Rufe Success-Callback auf
      onSuccess?.call();

      return result;
    } catch (error) {
      // Schließe Loading-Dialog bei Fehler
      if (dialogContext != null && dialogContext!.mounted) {
        Navigator.of(dialogContext!).pop();
      }

      // Behandle Fehler
      if (onError != null) {
        onError(error);
      } else if (context.mounted) {
        showErrorSnackBar(context, error, showRetry: false);
      }

      return null;
    }
  }

  /// Extrahiert benutzerfreundliche Fehlermeldung
  static String _getErrorMessage(dynamic error) {
    if (error is AuthException) {
      switch (error.type) {
        case AuthErrorType.networkError:
          return 'Keine Internetverbindung. Bitte prüfen Sie Ihre Netzwerkverbindung.';
        case AuthErrorType.insufficientPermissions:
          return 'Sie haben keine Berechtigung für diese Aktion. Wenden Sie sich an Ihren Administrator.';
        case AuthErrorType.userNotFound:
          return 'Der angegebene Benutzer wurde nicht gefunden.';
        case AuthErrorType.userAlreadyExists:
          return 'Ein Benutzer mit diesen Daten existiert bereits.';
        case AuthErrorType.invalidCredentials:
          return 'Die angegebenen Anmeldedaten sind ungültig.';
        case AuthErrorType.serverError:
          return error.message.isNotEmpty 
              ? error.message 
              : 'Ein Serverfehler ist aufgetreten. Bitte versuchen Sie es später erneut.';
        case AuthErrorType.validationError:
          return error.message.isNotEmpty 
              ? error.message 
              : 'Die eingegebenen Daten sind ungültig.';
        case AuthErrorType.timeoutError:
          return 'Die Anfrage ist abgelaufen. Bitte versuchen Sie es erneut.';
        case AuthErrorType.unknownError:
        default:
          return error.message.isNotEmpty 
              ? error.message 
              : 'Ein unbekannter Fehler ist aufgetreten.';
      }
    }
    
    return error.toString();
  }

  /// Bestimmt den Fehlertyp
  static AuthErrorType _getErrorType(dynamic error) {
    if (error is AuthException) {
      return error.type;
    }
    return AuthErrorType.unknownError;
  }

  /// Extrahiert technische Details
  static String? _getErrorDetails(dynamic error) {
    if (error is AuthException && error.details != null) {
      return error.details;
    }
    return null;
  }

  /// Gibt das passende Icon für den Fehlertyp zurück
  static IconData _getErrorIcon(AuthErrorType errorType) {
    switch (errorType) {
      case AuthErrorType.networkError:
        return Icons.wifi_off;
      case AuthErrorType.insufficientPermissions:
        return Icons.security;
      case AuthErrorType.userNotFound:
        return Icons.person_off;
      case AuthErrorType.userAlreadyExists:
        return Icons.person_add_disabled;
      case AuthErrorType.invalidCredentials:
        return Icons.lock;
      case AuthErrorType.serverError:
        return Icons.dns;
      case AuthErrorType.validationError:
        return Icons.warning;
      case AuthErrorType.timeoutError:
        return Icons.access_time;
      case AuthErrorType.unknownError:
      default:
        return Icons.error;
    }
  }

  /// Gibt die passende Farbe für den Fehlertyp zurück
  static Color _getErrorColor(AuthErrorType errorType) {
    switch (errorType) {
      case AuthErrorType.networkError:
        return Colors.orange;
      case AuthErrorType.insufficientPermissions:
        return Colors.red;
      case AuthErrorType.userNotFound:
        return Colors.grey;
      case AuthErrorType.userAlreadyExists:
        return Colors.amber;
      case AuthErrorType.invalidCredentials:
        return Colors.red;
      case AuthErrorType.serverError:
        return Colors.red;
      case AuthErrorType.validationError:
        return Colors.orange;
      case AuthErrorType.timeoutError:
        return Colors.blue;
      case AuthErrorType.unknownError:
      default:
        return Colors.red;
    }
  }

  /// Gibt den passenden Titel für den Fehlertyp zurück
  static String _getErrorTitle(AuthErrorType errorType) {
    switch (errorType) {
      case AuthErrorType.networkError:
        return 'Verbindungsfehler';
      case AuthErrorType.insufficientPermissions:
        return 'Zugriff verweigert';
      case AuthErrorType.userNotFound:
        return 'Benutzer nicht gefunden';
      case AuthErrorType.userAlreadyExists:
        return 'Benutzer existiert bereits';
      case AuthErrorType.invalidCredentials:
        return 'Ungültige Anmeldedaten';
      case AuthErrorType.serverError:
        return 'Serverfehler';
      case AuthErrorType.validationError:
        return 'Eingabefehler';
      case AuthErrorType.timeoutError:
        return 'Zeitüberschreitung';
      case AuthErrorType.unknownError:
      default:
        return 'Fehler aufgetreten';
    }
  }

  /// Erstellt Lösungsvorschläge für verschiedene Fehlertypen
  static Widget _buildErrorSuggestions(AuthErrorType errorType) {
    List<String> suggestions = [];
    
    switch (errorType) {
      case AuthErrorType.networkError:
        suggestions = [
          'Prüfen Sie Ihre Internetverbindung',
          'Versuchen Sie es in einem anderen Netzwerk',
          'Kontaktieren Sie Ihren IT-Administrator'
        ];
        break;
      case AuthErrorType.insufficientPermissions:
        suggestions = [
          'Wenden Sie sich an Ihren Administrator',
          'Prüfen Sie Ihre Benutzerrolle',
          'Melden Sie sich erneut an'
        ];
        break;
      case AuthErrorType.userNotFound:
        suggestions = [
          'Prüfen Sie die Benutzer-ID',
          'Aktualisieren Sie die Benutzerliste',
          'Kontaktieren Sie den Administrator'
        ];
        break;
      case AuthErrorType.serverError:
        suggestions = [
          'Versuchen Sie es in wenigen Minuten erneut',
          'Kontaktieren Sie den technischen Support',
          'Prüfen Sie den Serverstatus'
        ];
        break;
      case AuthErrorType.timeoutError:
        suggestions = [
          'Versuchen Sie es erneut',
          'Prüfen Sie Ihre Internetgeschwindigkeit',
          'Kontaktieren Sie den Support bei wiederholten Problemen'
        ];
        break;
      default:
        suggestions = [
          'Versuchen Sie es erneut',
          'Kontaktieren Sie den Support bei anhaltenden Problemen'
        ];
    }

    if (suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb, color: Colors.blue.shade700, size: 16),
              const SizedBox(width: 8),
              Text(
                'Lösungsvorschläge:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...suggestions.map((suggestion) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: TextStyle(color: Colors.blue.shade700),
                ),
                Expanded(
                  child: Text(
                    suggestion,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
}