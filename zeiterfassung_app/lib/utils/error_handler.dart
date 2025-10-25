import 'package:flutter/material.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';
import '../models/api_exception.dart';

/// Zentraler Error Handler für die gesamte App
/// Bietet einheitliche Fehlerbehandlung und Benutzer-Feedback
class ErrorHandler {
  /// Zeigt eine Fehler-SnackBar mit optionaler Retry-Funktionalität
  static void showErrorSnackBar(
    BuildContext context,
    dynamic error, {
    bool showRetry = false,
    VoidCallback? onRetry,
    Duration duration = const Duration(seconds: 4),
  }) {
    final message = _getErrorMessage(error);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red,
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

  /// Zeigt einen Fehler-Dialog mit detaillierten Informationen
  static void showErrorDialog(
    BuildContext context,
    dynamic error, {
    String? title,
    bool showRetry = false,
    VoidCallback? onRetry,
  }) {
    final message = _getErrorMessage(error);
    final errorTitle = title ?? _getErrorTitle(error);

    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.error, color: Colors.red),
              const SizedBox(width: 8),
              Expanded(
                child: Text(errorTitle, style: const TextStyle(fontSize: 18)),
              ),
            ],
          ),
          content: Text(message),
          actions: [
            if (showRetry && onRetry != null)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onRetry();
                },
                child: const Text('Wiederholen'),
              ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  /// Erstellt ein Error-Widget für Listen und andere UI-Komponenten
  static Widget buildErrorWidget(
    dynamic error, {
    VoidCallback? onRetry,
    String? customMessage,
  }) {
    final message = customMessage ?? _getErrorMessage(error);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _getErrorIcon(error),
              size: 64,
              color: Colors.red.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Wiederholen'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Extrahiert eine benutzerfreundliche Fehlermeldung
  static String _getErrorMessage(dynamic error) {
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

  /// Bestimmt den Titel für Fehler-Dialoge
  static String _getErrorTitle(dynamic error) {
    if (error is ApiException) {
      switch (error.errorType) {
        case ApiErrorType.networkError:
          return 'Verbindungsfehler';
        case ApiErrorType.authenticationError:
          return 'Anmeldung fehlgeschlagen';
        case ApiErrorType.authorizationError:
          return 'Keine Berechtigung';
        case ApiErrorType.validationError:
          return 'Eingabefehler';
        case ApiErrorType.notFoundError:
          return 'Nicht gefunden';
        case ApiErrorType.serverError:
        case ApiErrorType.serverUnavailable:
          return 'Server-Fehler';
        default:
          return 'Fehler';
      }
    }

    if (error is AuthException) {
      switch (error.type) {
        case AuthErrorType.networkError:
          return 'Verbindungsfehler';
        case AuthErrorType.serverError:
          return 'Server-Fehler';
        case AuthErrorType.invalidCredentials:
          return 'Anmeldung fehlgeschlagen';
        case AuthErrorType.insufficientPermissions:
          return 'Keine Berechtigung';
        default:
          return 'Fehler';
      }
    }

    return 'Fehler';
  }

  /// Bestimmt das passende Icon für den Fehlertyp
  static IconData _getErrorIcon(dynamic error) {
    if (error is ApiException) {
      switch (error.errorType) {
        case ApiErrorType.networkError:
          return Icons.wifi_off;
        case ApiErrorType.authenticationError:
        case ApiErrorType.authorizationError:
          return Icons.security;
        case ApiErrorType.validationError:
          return Icons.warning;
        case ApiErrorType.notFoundError:
          return Icons.search_off;
        case ApiErrorType.serverError:
        case ApiErrorType.serverUnavailable:
          return Icons.cloud_off;
        default:
          return Icons.error;
      }
    }

    if (error is AuthException) {
      switch (error.type) {
        case AuthErrorType.networkError:
          return Icons.wifi_off;
        case AuthErrorType.invalidCredentials:
        case AuthErrorType.insufficientPermissions:
          return Icons.security;
        case AuthErrorType.serverError:
          return Icons.cloud_off;
        default:
          return Icons.error;
      }
    }

    return Icons.error;
  }
}

/// Spezialisierter Error Handler für Admin-Funktionen
class AdminErrorHandler extends ErrorHandler {
  /// Zeigt Admin-spezifische Fehler-SnackBar
  static void showErrorSnackBar(
    BuildContext context,
    dynamic error, {
    bool showRetry = false,
    VoidCallback? onRetry,
  }) {
    ErrorHandler.showErrorSnackBar(
      context,
      error,
      showRetry: showRetry,
      onRetry: onRetry,
      duration: const Duration(seconds: 5), // Längere Dauer für Admin-Fehler
    );
  }

  /// Zeigt Admin-spezifische Fehler-Dialoge
  static void showErrorDialog(
    BuildContext context,
    dynamic error, {
    String? title,
    bool showRetry = false,
    VoidCallback? onRetry,
  }) {
    ErrorHandler.showErrorDialog(
      context,
      error,
      title: title ?? 'Admin-Fehler',
      showRetry: showRetry,
      onRetry: onRetry,
    );
  }

  /// Erstellt Admin-spezifische Error-Widgets
  static Widget buildErrorWidget(
    dynamic error, {
    VoidCallback? onRetry,
    String? customMessage,
  }) {
    return ErrorHandler.buildErrorWidget(
      error,
      onRetry: onRetry,
      customMessage: customMessage,
    );
  }

  /// Behandelt 401 Unauthorized Responses (Session abgelaufen)
  static void handle401Response(BuildContext context) {
    // Zeige Session-Expired Dialog
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.logout, color: Colors.orange),
              SizedBox(width: 8),
              Text('Session abgelaufen'),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ihre Sitzung ist abgelaufen.'),
              SizedBox(height: 8),
              Text(
                'Bitte melden Sie sich erneut an, um fortzufahren.',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _navigateToLogin(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange[700],
                foregroundColor: Colors.white,
              ),
              child: const Text('Zur Anmeldung'),
            ),
          ],
        );
      },
    );
  }

  /// Navigiert zur Login-Seite
  static void _navigateToLogin(BuildContext context) {
    // TODO: Implementiere Navigation zur Login-Seite
    // Navigator.of(context).pushNamedAndRemoveUntil(
    //   '/login',
    //   (route) => false,
    // );
    
    // Fallback: Zeige SnackBar mit Anweisung
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.info, color: Colors.white),
            SizedBox(width: 8),
            Text('Bitte melden Sie sich erneut an'),
          ],
        ),
        backgroundColor: Colors.blue,
        duration: Duration(seconds: 5),
      ),
    );
  }
}

/// Loading-Widgets für Admin-Bereiche
class AdminLoadingWidgets {
  /// Skeleton für Benutzerliste
  static Widget userListSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              backgroundColor: Colors.grey.withValues(alpha: 0.3),
            ),
            title: Container(
              height: 16,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Container(
                  height: 12,
                  width: 100,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: 12,
                  width: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Skeleton für Dashboard-Karten
  static Widget dashboardSkeleton() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Welcome Card Skeleton
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.grey.withValues(alpha: 0.3),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 20,
                          width: 200,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 14,
                          width: 120,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Action Cards Skeleton
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.2,
            children: List.generate(4, (index) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.grey.withValues(alpha: 0.3),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 14,
                        width: 80,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 12,
                        width: 60,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
