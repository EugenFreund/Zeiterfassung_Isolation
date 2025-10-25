import 'package:flutter/material.dart';
import '../utils/error_message_mapper.dart';
import '../utils/error_handler.dart';

/// Widget für konsistente Fehleranzeige in der gesamten App
///
/// Unterstützt JWT-basierte Fehler und ASP.NET API Response-Formate
class ErrorDisplayWidget extends StatelessWidget {
  final dynamic error;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;
  final bool showRetryButton;
  final bool showDismissButton;
  final String? customMessage;
  final ErrorDisplayType displayType;

  const ErrorDisplayWidget({
    super.key,
    required this.error,
    this.onRetry,
    this.onDismiss,
    this.showRetryButton = true,
    this.showDismissButton = false,
    this.customMessage,
    this.displayType = ErrorDisplayType.card,
  });

  @override
  Widget build(BuildContext context) {
    final errorMessage =
        customMessage ?? ErrorMessageMapper.getGenericErrorMessage(error);
    final suggestedAction = ErrorMessageMapper.getSuggestedAction(error);
    final requiresLogout = ErrorMessageMapper.requiresLogout(error);

    switch (displayType) {
      case ErrorDisplayType.card:
        return _buildErrorCard(
          context,
          errorMessage,
          suggestedAction,
          requiresLogout,
        );
      case ErrorDisplayType.banner:
        return _buildErrorBanner(
          context,
          errorMessage,
          suggestedAction,
          requiresLogout,
        );
      case ErrorDisplayType.dialog:
        return _buildErrorDialog(
          context,
          errorMessage,
          suggestedAction,
          requiresLogout,
        );
      case ErrorDisplayType.snackbar:
        // SnackBar wird direkt über den Context angezeigt
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showErrorSnackBar(context, errorMessage, requiresLogout);
        });
        return const SizedBox.shrink();
    }
  }

  Widget _buildErrorCard(
    BuildContext context,
    String message,
    String? action,
    bool requiresLogout,
  ) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: requiresLogout ? Colors.orange[50] : Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: requiresLogout ? Colors.orange[300]! : Colors.red[300]!,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                requiresLogout ? Icons.warning : Icons.error,
                color: requiresLogout ? Colors.orange[700] : Colors.red[700],
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  requiresLogout ? 'Sitzung abgelaufen' : 'Fehler aufgetreten',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: requiresLogout
                        ? Colors.orange[800]
                        : Colors.red[800],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              fontSize: 14,
              color: requiresLogout ? Colors.orange[700] : Colors.red[700],
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 8),
            Text(
              action,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: requiresLogout ? Colors.orange[600] : Colors.red[600],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (showDismissButton && onDismiss != null)
                TextButton(
                  onPressed: onDismiss,
                  child: const Text('Schließen'),
                ),
              if (showRetryButton && onRetry != null && !requiresLogout) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Erneut versuchen'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[700],
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
              if (requiresLogout) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _handleLogoutRequired(context),
                  icon: const Icon(Icons.login, size: 16),
                  label: const Text('Zur Anmeldung'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange[700],
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(
    BuildContext context,
    String message,
    String? action,
    bool requiresLogout,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: requiresLogout ? Colors.orange[100] : Colors.red[100],
        border: Border(
          bottom: BorderSide(
            color: requiresLogout ? Colors.orange[300]! : Colors.red[300]!,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            requiresLogout ? Icons.warning : Icons.error,
            color: requiresLogout ? Colors.orange[700] : Colors.red[700],
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 14,
                    color: requiresLogout
                        ? Colors.orange[800]
                        : Colors.red[800],
                  ),
                ),
                if (action != null)
                  Text(
                    action,
                    style: TextStyle(
                      fontSize: 12,
                      color: requiresLogout
                          ? Colors.orange[600]
                          : Colors.red[600],
                    ),
                  ),
              ],
            ),
          ),
          if (showRetryButton && onRetry != null && !requiresLogout)
            IconButton(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              color: Colors.red[700],
            ),
          if (requiresLogout)
            TextButton(
              onPressed: () => _handleLogoutRequired(context),
              child: const Text('Anmelden'),
            ),
          if (showDismissButton && onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              icon: const Icon(Icons.close),
              color: requiresLogout ? Colors.orange[700] : Colors.red[700],
            ),
        ],
      ),
    );
  }

  Widget _buildErrorDialog(
    BuildContext context,
    String message,
    String? action,
    bool requiresLogout,
  ) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(
            requiresLogout ? Icons.warning : Icons.error,
            color: requiresLogout ? Colors.orange[700] : Colors.red[700],
          ),
          const SizedBox(width: 8),
          Text(requiresLogout ? 'Sitzung abgelaufen' : 'Fehler aufgetreten'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          if (action != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  Icon(Icons.lightbulb, color: Colors.blue[700], size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      action,
                      style: TextStyle(fontSize: 12, color: Colors.blue[700]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (showDismissButton && onDismiss != null)
          TextButton(onPressed: onDismiss, child: const Text('Schließen')),
        if (showRetryButton && onRetry != null && !requiresLogout)
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('Erneut versuchen'),
          ),
        if (requiresLogout)
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _handleLogoutRequired(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange[700],
              foregroundColor: Colors.white,
            ),
            child: const Text('Zur Anmeldung'),
          ),
      ],
    );
  }

  void _showErrorSnackBar(
    BuildContext context,
    String message,
    bool requiresLogout,
  ) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              requiresLogout ? Icons.warning : Icons.error,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: requiresLogout ? Colors.orange[700] : Colors.red[700],
        duration: Duration(seconds: requiresLogout ? 10 : 5),
        action: requiresLogout
            ? SnackBarAction(
                label: 'Anmelden',
                textColor: Colors.white,
                onPressed: () => _handleLogoutRequired(context),
              )
            : (showRetryButton && onRetry != null)
            ? SnackBarAction(
                label: 'Wiederholen',
                textColor: Colors.white,
                onPressed: onRetry!,
              )
            : null,
      ),
    );
  }

  void _handleLogoutRequired(BuildContext context) {
    AdminErrorHandler.handle401Response(context);
  }

  /// Factory-Methoden für verschiedene Anwendungsfälle
  static Widget forNetworkError({
    VoidCallback? onRetry,
    ErrorDisplayType displayType = ErrorDisplayType.card,
  }) {
    return ErrorDisplayWidget(
      error: 'Netzwerkfehler',
      onRetry: onRetry,
      displayType: displayType,
      customMessage:
          'Keine Internetverbindung. Bitte überprüfen Sie Ihre Netzwerkeinstellungen.',
    );
  }

  static Widget forSessionExpired({
    ErrorDisplayType displayType = ErrorDisplayType.card,
  }) {
    return ErrorDisplayWidget(
      error: '401 Unauthorized',
      displayType: displayType,
      showRetryButton: false,
      customMessage:
          'Ihre Sitzung ist abgelaufen. Bitte melden Sie sich erneut an.',
    );
  }

  static Widget forServerError({
    VoidCallback? onRetry,
    ErrorDisplayType displayType = ErrorDisplayType.card,
  }) {
    return ErrorDisplayWidget(
      error: '500 Internal Server Error',
      onRetry: onRetry,
      displayType: displayType,
      customMessage:
          'Ein Server-Fehler ist aufgetreten. Bitte versuchen Sie es später erneut.',
    );
  }

  static Widget forValidationError(
    String message, {
    ErrorDisplayType displayType = ErrorDisplayType.card,
  }) {
    return ErrorDisplayWidget(
      error: '400 Bad Request',
      displayType: displayType,
      showRetryButton: false,
      customMessage: message,
    );
  }
}

/// Typ der Fehleranzeige
enum ErrorDisplayType {
  card, // Als Karte mit Rahmen
  banner, // Als Banner am oberen Rand
  dialog, // Als Dialog
  snackbar, // Als SnackBar
}

/// Extension für einfache Verwendung in Widgets
extension ErrorDisplayExtension on BuildContext {
  void showErrorSnackBar(dynamic error, {VoidCallback? onRetry}) {
    ErrorDisplayWidget(
      error: error,
      onRetry: onRetry,
      displayType: ErrorDisplayType.snackbar,
    );
  }

  Future<void> showErrorDialog(dynamic error, {VoidCallback? onRetry}) {
    return showDialog<void>(
      context: this,
      builder: (context) => ErrorDisplayWidget(
        error: error,
        onRetry: onRetry,
        displayType: ErrorDisplayType.dialog,
      ),
    );
  }
}
