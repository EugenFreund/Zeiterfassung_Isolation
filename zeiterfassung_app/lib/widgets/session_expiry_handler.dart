import 'package:flutter/material.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import '../services/token_manager.dart';
import '../config/service_locator.dart';
import '../providers/auth_state_notifier.dart';

/// Widget für Session Expiry Handling
/// Überwacht Token-Expiry-Events und zeigt Dialog bei abgelaufener Session
class SessionExpiryHandler extends StatefulWidget {
  final Widget child;

  const SessionExpiryHandler({super.key, required this.child});

  @override
  State<SessionExpiryHandler> createState() => _SessionExpiryHandlerState();
}

class _SessionExpiryHandlerState extends State<SessionExpiryHandler> {
  late final TokenManager _tokenManager;
  StreamSubscription<TokenExpiryEvent>? _tokenExpirySubscription;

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
    _tokenExpirySubscription = _tokenManager.tokenExpiryStream.listen((event) {
      if (!mounted) return;

      if (event.type == TokenExpiryEventType.logout) {
        _handleSessionExpired(event);
      }
    });
  }

  /// Behandelt Session-Ablauf (automatisches Logout)
  void _handleSessionExpired(TokenExpiryEvent event) {
    // Logout im AuthStateNotifier triggern - AuthGate leitet automatisch zum Login weiter
    context.read<AuthStateNotifier>().logout();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
