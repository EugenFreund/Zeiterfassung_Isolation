import 'package:flutter/material.dart';
import '../models/auth_state.dart';
import '../services/permission_service.dart';

/// Guard-Klasse für Berechtigungsprüfungen vor API-Aufrufen
///
/// Stellt sicher, dass nur autorisierte Benutzer Admin-APIs aufrufen können
/// Verwendet JWT-basierte Authentifizierung über AuthService
class PermissionGuard {
  static final PermissionService _permissionService = PermissionService();

  /// Prüft Berechtigung vor Admin-API-Aufruf
  ///
  /// [action] Die auszuführende Admin-Aktion
  /// [context] BuildContext für Fehlermeldungen (optional)
  ///
  /// Gibt true zurück wenn die Aktion erlaubt ist, sonst false
  /// Zeigt automatisch Fehlermeldung an wenn context übergeben wird
  static Future<bool> checkAdminPermission(
    AdminAction action, [
    BuildContext? context,
  ]) async {
    final result = await _permissionService.validateAdminAction(action);

    if (result.isDenied && context != null && context.mounted) {
      _showPermissionDeniedDialog(context, result.errorMessage);
    }

    return result.isAllowed;
  }

  /// Prüft Berechtigung basierend auf AuthState
  ///
  /// [authState] Der aktuelle Authentifizierungsstatus
  /// [action] Die auszuführende Admin-Aktion
  /// [context] BuildContext für Fehlermeldungen (optional)
  static Future<bool> checkPermissionFromAuthState(
    AuthState authState,
    AdminAction action, [
    BuildContext? context,
  ]) async {
    final result = await _permissionService.checkPermission(authState, action);

    if (result.isDenied && context != null && context.mounted) {
      _showPermissionDeniedDialog(context, result.errorMessage);
    }

    return result.isAllowed;
  }

  /// Wrapper für Admin-API-Aufrufe mit automatischer Berechtigungsprüfung
  ///
  /// [action] Die Admin-Aktion
  /// [apiCall] Die auszuführende API-Funktion
  /// [context] BuildContext für Fehlermeldungen
  ///
  /// Führt den API-Aufruf nur aus wenn die Berechtigung vorhanden ist
  static Future<T?> guardedAdminApiCall<T>(
    AdminAction action,
    Future<T> Function() apiCall,
    BuildContext context,
  ) async {
    final hasPermission = await checkAdminPermission(action, context);
    if (!hasPermission) {
      return null;
    }

    try {
      return await apiCall();
    } catch (e) {
      if (context.mounted) {
        _showApiErrorDialog(context, e.toString());
      }
      rethrow;
    }
  }

  /// Zeigt Permission-Denied-Dialog an
  static void _showPermissionDeniedDialog(
    BuildContext context,
    String message,
  ) {
    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.security, color: Colors.red),
              SizedBox(width: 8),
              Text('Zugriff verweigert'),
            ],
          ),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  /// Zeigt API-Fehler-Dialog an
  static void _showApiErrorDialog(BuildContext context, String error) {
    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text('API-Fehler'),
            ],
          ),
          content: Text('Ein Fehler ist aufgetreten: $error'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  /// Hilfsmethoden für UI-Komponenten

  /// Prüft ob ein Widget angezeigt werden soll basierend auf Berechtigungen
  static Future<bool> shouldShowWidget(AdminAction requiredAction) async {
    final result = await _permissionService.validateAdminAction(requiredAction);
    return result.isAllowed;
  }

  /// Wrapper-Widget das Kinder nur anzeigt wenn Berechtigung vorhanden
  /// Verwendet FutureBuilder für async Berechtigungsprüfung
  static Widget conditionalWidget({
    required AdminAction requiredAction,
    required Widget child,
    Widget? fallback,
    Widget? loading,
  }) {
    return FutureBuilder<bool>(
      future: shouldShowWidget(requiredAction),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return loading ?? const SizedBox.shrink();
        }

        if (snapshot.data == true) {
          return child;
        }

        return fallback ?? const SizedBox.shrink();
      },
    );
  }

  /// Schnelle Validierung für Admin-Tab-Anzeige
  static Future<bool> shouldShowAdminTab() async {
    return await _permissionService.shouldShowAdminTab();
  }

  /// Schnelle Validierung für Admin-Menüpunkte
  static Future<bool> shouldShowAdminMenuItems() async {
    return await _permissionService.shouldShowAdminMenuItems();
  }
}
