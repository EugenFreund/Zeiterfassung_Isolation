import 'package:flutter/material.dart';
import 'dart:async';
import '../services/token_manager.dart';
import '../config/service_locator.dart';

/// Widget für Session Expiry Handling
/// Überwacht Token-Expiry-Events und zeigt entsprechende UI-Benachrichtigungen
class SessionExpiryHandler extends StatefulWidget {
  final Widget child;
  final VoidCallback? onSessionExpired;
  final VoidCallback? onSessionWarning;

  const SessionExpiryHandler({
    super.key,
    required this.child,
    this.onSessionExpired,
    this.onSessionWarning,
  });

  @override
  State<SessionExpiryHandler> createState() => _SessionExpiryHandlerState();
}

class _SessionExpiryHandlerState extends State<SessionExpiryHandler> {
  late final TokenManager _tokenManager;
  StreamSubscription<TokenExpiryEvent>? _tokenExpirySubscription;
  bool _isWarningShown = false;

  @override
  void initState() {
    super.initState();
    _tokenManager = ServiceLocator.get<TokenManager>();
    _setupTokenExpiryListener();
  }

  @override
  void dispose() {
    _tokenExpirySubscription?.cancel();
    super.dispose();
  }

  /// Richtet den Token-Expiry-Listener ein
  void _setupTokenExpiryListener() {
    _tokenExpirySubscription = _tokenManager.tokenExpiryStream.listen(
      (event) {
        if (!mounted) return;

        switch (event.type) {
          case TokenExpiryEventType.warning:
            _handleSessionWarning(event);
            break;
          case TokenExpiryEventType.logout:
            _handleSessionExpired(event);
            break;
        }
      },
    );
  }

  /// Behandelt Session-Warnungen (Token läuft bald ab)
  void _handleSessionWarning(TokenExpiryEvent event) {
    if (_isWarningShown) return; // Verhindere mehrfache Warnungen
    
    _isWarningShown = true;
    
    // Callback aufrufen falls vorhanden
    widget.onSessionWarning?.call();
    
    // Warnung anzeigen
    _showSessionWarningDialog(event);
  }

  /// Behandelt Session-Ablauf (automatisches Logout)
  void _handleSessionExpired(TokenExpiryEvent event) {
    // Callback aufrufen falls vorhanden
    widget.onSessionExpired?.call();
    
    // Logout-Dialog anzeigen
    _showSessionExpiredDialog(event);
  }

  /// Zeigt Warnung vor Session-Ablauf
  void _showSessionWarningDialog(TokenExpiryEvent event) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.access_time, color: Colors.orange),
              SizedBox(width: 8),
              Text('Session läuft ab'),
            ],
          ),
          content: Text(event.message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _isWarningShown = false; // Erlaube neue Warnungen
              },
              child: const Text('Verstanden'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _isWarningShown = false;
                // TODO: Token-Refresh implementieren falls verfügbar
                // _refreshToken();
              },
              child: const Text('Session verlängern'),
            ),
          ],
        );
      },
    );
  }

  /// Zeigt Dialog für abgelaufene Session
  void _showSessionExpiredDialog(TokenExpiryEvent event) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.logout, color: Colors.red),
              SizedBox(width: 8),
              Text('Session abgelaufen'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(event.message),
              const SizedBox(height: 16),
              const Text(
                'Sie werden zur Anmeldung weitergeleitet.',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _navigateToLogin();
              },
              child: const Text('Zur Anmeldung'),
            ),
          ],
        );
      },
    );
  }

  /// Navigiert zur Login-Seite
  void _navigateToLogin() {
    // TODO: Navigation zur Login-Seite implementieren
    // Navigator.of(context).pushNamedAndRemoveUntil(
    //   '/login',
    //   (route) => false,
    // );
    
    // Fallback: Zeige SnackBar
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

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

/// Mixin für Widgets die Session Expiry Handling benötigen
mixin SessionExpiryMixin<T extends StatefulWidget> on State<T> {
  StreamSubscription<TokenExpiryEvent>? _sessionExpirySubscription;

  /// Richtet Session Expiry Handling ein
  void setupSessionExpiryHandling({
    VoidCallback? onWarning,
    VoidCallback? onExpired,
  }) {
    final tokenManager = ServiceLocator.get<TokenManager>();
    
    _sessionExpirySubscription = tokenManager.tokenExpiryStream.listen(
      (event) {
        if (!mounted) return;

        switch (event.type) {
          case TokenExpiryEventType.warning:
            onWarning?.call();
            _showSessionWarningSnackBar(event.message);
            break;
          case TokenExpiryEventType.logout:
            onExpired?.call();
            _showSessionExpiredSnackBar(event.message);
            break;
        }
      },
    );
  }

  /// Zeigt Session-Warnung als SnackBar
  void _showSessionWarningSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.access_time, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  /// Zeigt Session-Ablauf als SnackBar
  void _showSessionExpiredSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.logout, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 10),
        action: SnackBarAction(
          label: 'Anmelden',
          textColor: Colors.white,
          onPressed: () {
            // TODO: Navigation zur Login-Seite
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  /// Bereinigt Session Expiry Handling
  void disposeSessionExpiryHandling() {
    _sessionExpirySubscription?.cancel();
    _sessionExpirySubscription = null;
  }

  @override
  void dispose() {
    disposeSessionExpiryHandling();
    super.dispose();
  }
}

/// Globaler Session Manager für App-weite Session-Behandlung
class GlobalSessionManager {
  static final GlobalSessionManager _instance = GlobalSessionManager._internal();
  factory GlobalSessionManager() => _instance;
  GlobalSessionManager._internal();

  StreamSubscription<TokenExpiryEvent>? _globalSubscription;
  bool _isInitialized = false;

  /// Initialisiert globales Session Handling
  void initialize(BuildContext context) {
    if (_isInitialized) return;
    
    final tokenManager = ServiceLocator.get<TokenManager>();
    
    _globalSubscription = tokenManager.tokenExpiryStream.listen(
      (event) {
        switch (event.type) {
          case TokenExpiryEventType.warning:
            _handleGlobalWarning(context, event);
            break;
          case TokenExpiryEventType.logout:
            _handleGlobalLogout(context, event);
            break;
        }
      },
    );
    
    _isInitialized = true;
  }

  /// Behandelt globale Session-Warnungen
  void _handleGlobalWarning(BuildContext context, TokenExpiryEvent event) {
    // Zeige Toast-Benachrichtigung
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.access_time, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(event.message)),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  /// Behandelt globales Session-Ablauf
  void _handleGlobalLogout(BuildContext context, TokenExpiryEvent event) {
    // Zeige persistente Benachrichtigung
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.logout, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(event.message)),
          ],
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 10),
        action: SnackBarAction(
          label: 'Anmelden',
          textColor: Colors.white,
          onPressed: () {
            // TODO: Navigation zur Login-Seite
          },
        ),
      ),
    );
  }

  /// Bereinigt globales Session Handling
  void dispose() {
    _globalSubscription?.cancel();
    _globalSubscription = null;
    _isInitialized = false;
  }
}