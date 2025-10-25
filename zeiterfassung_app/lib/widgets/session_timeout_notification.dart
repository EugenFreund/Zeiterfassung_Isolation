import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/token_manager.dart';

/// Widget für Session-Timeout-Benachrichtigungen
/// 
/// Zeigt eine persistente Benachrichtigung wenn die Session bald abläuft
class SessionTimeoutNotification extends StatefulWidget {
  final Widget child;
  final Duration warningThreshold;
  final Duration updateInterval;

  const SessionTimeoutNotification({
    super.key,
    required this.child,
    this.warningThreshold = const Duration(minutes: 5),
    this.updateInterval = const Duration(seconds: 30),
  });

  @override
  State<SessionTimeoutNotification> createState() => _SessionTimeoutNotificationState();
}

class _SessionTimeoutNotificationState extends State<SessionTimeoutNotification> {
  Timer? _updateTimer;
  Duration? _timeUntilExpiry;
  bool _showNotification = false;

  @override
  void initState() {
    super.initState();
    _startTimeoutMonitoring();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  void _startTimeoutMonitoring() {
    _updateTimer = Timer.periodic(widget.updateInterval, (_) {
      _updateTimeUntilExpiry();
    });
    
    // Sofortige erste Aktualisierung
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateTimeUntilExpiry();
    });
  }

  Future<void> _updateTimeUntilExpiry() async {
    if (!mounted) return;

    try {
      final tokenManager = context.read<TokenManager>();
      final userClaims = await tokenManager.getUserClaims();
      
      if (userClaims != null && userClaims.expiry != null) {
        final timeUntilExpiry = userClaims.expiry!.difference(DateTime.now());
        
        setState(() {
          _timeUntilExpiry = timeUntilExpiry;
          _showNotification = timeUntilExpiry <= widget.warningThreshold && 
                             timeUntilExpiry.isNegative == false;
        });
      } else {
        setState(() {
          _timeUntilExpiry = null;
          _showNotification = false;
        });
      }
    } catch (e) {
      setState(() {
        _timeUntilExpiry = null;
        _showNotification = false;
      });
    }
  }

  Future<void> _handleExtendSession() async {
    try {
      // Hier könnte eine Token-Refresh-Logik implementiert werden
      // Für jetzt zeigen wir nur eine Bestätigung
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Session-Verlängerung wird geprüft...'),
            backgroundColor: Colors.blue,
          ),
        );
      }
      
      // Aktualisiere die Anzeige
      await _updateTimeUntilExpiry();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Session konnte nicht verlängert werden.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _handleDismissNotification() {
    setState(() {
      _showNotification = false;
    });
    
    // Zeige Notification nach 2 Minuten wieder an
    Timer(const Duration(minutes: 2), () {
      if (mounted && _timeUntilExpiry != null && 
          _timeUntilExpiry! <= widget.warningThreshold) {
        setState(() {
          _showNotification = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Session-Timeout-Benachrichtigung
        if (_showNotification && _timeUntilExpiry != null)
          SessionTimeoutBanner(
            timeUntilExpiry: _timeUntilExpiry!,
            onExtendSession: _handleExtendSession,
            onDismiss: _handleDismissNotification,
          ),
        
        // Haupt-Content
        Expanded(child: widget.child),
      ],
    );
  }
}

/// Banner für Session-Timeout-Warnung
class SessionTimeoutBanner extends StatelessWidget {
  final Duration timeUntilExpiry;
  final VoidCallback onExtendSession;
  final VoidCallback onDismiss;

  const SessionTimeoutBanner({
    super.key,
    required this.timeUntilExpiry,
    required this.onExtendSession,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final minutes = timeUntilExpiry.inMinutes;
    final seconds = timeUntilExpiry.inSeconds % 60;
    
    Color backgroundColor;
    Color textColor;
    IconData icon;
    
    if (timeUntilExpiry.inMinutes <= 1) {
      backgroundColor = Colors.red[100]!;
      textColor = Colors.red[800]!;
      icon = Icons.warning;
    } else if (timeUntilExpiry.inMinutes <= 3) {
      backgroundColor = Colors.orange[100]!;
      textColor = Colors.orange[800]!;
      icon = Icons.access_time;
    } else {
      backgroundColor = Colors.yellow[100]!;
      textColor = Colors.yellow[800]!;
      icon = Icons.info;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          bottom: BorderSide(
            color: textColor.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Sitzung läuft ab',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: textColor,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Noch ${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')} Minuten',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onExtendSession,
            style: TextButton.styleFrom(
              foregroundColor: textColor,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text(
              'Verlängern',
              style: TextStyle(fontSize: 12),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close),
            color: textColor,
            iconSize: 18,
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(
              minWidth: 32,
              minHeight: 32,
            ),
          ),
        ],
      ),
    );
  }
}

/// Floating Action Button für Session-Status
class SessionStatusFab extends StatefulWidget {
  final Duration? timeUntilExpiry;
  final VoidCallback? onPressed;

  const SessionStatusFab({
    super.key,
    this.timeUntilExpiry,
    this.onPressed,
  });

  @override
  State<SessionStatusFab> createState() => _SessionStatusFabState();
}

class _SessionStatusFabState extends State<SessionStatusFab> 
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void didUpdateWidget(SessionStatusFab oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Starte Pulsieren wenn Session bald abläuft
    if (widget.timeUntilExpiry != null && 
        widget.timeUntilExpiry!.inMinutes <= 2) {
      _animationController.repeat(reverse: true);
    } else {
      _animationController.stop();
      _animationController.reset();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.timeUntilExpiry == null || 
        widget.timeUntilExpiry!.inMinutes > 5) {
      return const SizedBox.shrink();
    }

    final minutes = widget.timeUntilExpiry!.inMinutes;
    Color backgroundColor;
    
    if (minutes <= 1) {
      backgroundColor = Colors.red;
    } else if (minutes <= 3) {
      backgroundColor = Colors.orange;
    } else {
      backgroundColor = Colors.yellow[700]!;
    }

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _pulseAnimation.value,
          child: FloatingActionButton.small(
            onPressed: widget.onPressed,
            backgroundColor: backgroundColor,
            foregroundColor: Colors.white,
            child: Text(
              '$minutes',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Mixin für Session-Timeout-Benachrichtigungen
mixin SessionTimeoutMixin<T extends StatefulWidget> on State<T> {
  Timer? _timeoutTimer;
  Duration? _currentTimeUntilExpiry;

  /// Startet Session-Timeout-Überwachung
  void startTimeoutNotifications({
    Duration warningThreshold = const Duration(minutes: 5),
    Duration checkInterval = const Duration(seconds: 30),
  }) {
    _timeoutTimer = Timer.periodic(checkInterval, (_) {
      _checkSessionTimeout(warningThreshold);
    });
  }

  /// Stoppt Session-Timeout-Überwachung
  void stopTimeoutNotifications() {
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
  }

  /// Überprüft Session-Timeout
  Future<void> _checkSessionTimeout(Duration warningThreshold) async {
    if (!mounted) return;

    try {
      final tokenManager = context.read<TokenManager>();
      final userClaims = await tokenManager.getUserClaims();
      
      if (userClaims != null && userClaims.expiry != null) {
        final timeUntilExpiry = userClaims.expiry!.difference(DateTime.now());
        
        setState(() {
          _currentTimeUntilExpiry = timeUntilExpiry;
        });
        
        // Zeige Warnung wenn nötig
        if (timeUntilExpiry <= warningThreshold && timeUntilExpiry.isNegative == false) {
          onSessionTimeoutWarning(timeUntilExpiry);
        }
      }
    } catch (e) {
      // Fehler ignorieren oder behandeln
    }
  }

  /// Callback für Session-Timeout-Warnung (kann überschrieben werden)
  void onSessionTimeoutWarning(Duration timeUntilExpiry) {
    // Standard-Implementation: SnackBar anzeigen
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sitzung läuft in ${timeUntilExpiry.inMinutes} Minuten ab',
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  /// Gibt die aktuelle Zeit bis zum Ablauf zurück
  Duration? get timeUntilExpiry => _currentTimeUntilExpiry;

  @override
  void dispose() {
    stopTimeoutNotifications();
    super.dispose();
  }
}