import 'package:flutter/material.dart';

/// Mixin für Loading State Management
/// Bietet einheitliche Loading-Zustände für Widgets
mixin LoadingStateMixin<T extends StatefulWidget> on State<T> {
  final Map<String, bool> _loadingStates = {};
  final Map<String, dynamic> _errors = {};

  /// Prüft ob eine Operation gerade lädt
  bool isLoading(String operation) => _loadingStates[operation] ?? false;

  /// Prüft ob eine Operation einen Fehler hat
  bool hasError(String operation) => _errors.containsKey(operation);

  /// Gibt den Fehler für eine Operation zurück
  dynamic getError(String operation) => _errors[operation];

  /// Setzt den Loading-Status für eine Operation
  void setLoading(String operation, bool loading) {
    if (mounted) {
      setState(() {
        _loadingStates[operation] = loading;
        if (loading) {
          _errors.remove(operation); // Fehler löschen beim Start einer neuen Operation
        }
      });
    }
  }

  /// Setzt einen Fehler für eine Operation
  void setError(String operation, dynamic error) {
    if (mounted) {
      setState(() {
        _loadingStates[operation] = false;
        _errors[operation] = error;
      });
    }
  }

  /// Löscht den Fehler für eine Operation
  void clearError(String operation) {
    if (mounted) {
      setState(() {
        _errors.remove(operation);
      });
    }
  }

  /// Führt eine Operation mit automatischem Loading State Management aus
  Future<R> executeWithLoading<R>(
    String operation,
    Future<R> Function() task, {
    String? loadingMessage,
    void Function(R result)? onSuccess,
    void Function(dynamic error)? onError,
  }) async {
    try {
      setLoading(operation, true);
      final result = await task();
      
      if (mounted) {
        setState(() {
          _loadingStates[operation] = false;
        });
      }
      
      onSuccess?.call(result);
      return result;
    } catch (error) {
      setError(operation, error);
      onError?.call(error);
      rethrow;
    }
  }

  /// Erstellt ein Widget basierend auf dem Loading State
  Widget buildLoadingStateWidget(
    String operation,
    Widget Function() builder, {
    Widget Function(String? message)? loadingBuilder,
    Widget Function(dynamic error)? errorBuilder,
    VoidCallback? onRetry,
  }) {
    if (isLoading(operation)) {
      return loadingBuilder?.call(null) ?? 
             const Center(child: CircularProgressIndicator());
    }
    
    if (hasError(operation)) {
      final error = getError(operation);
      return errorBuilder?.call(error) ?? 
             Center(
               child: Column(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                   const Icon(Icons.error, size: 48, color: Colors.red),
                   const SizedBox(height: 16),
                   Text(
                     'Fehler: ${error.toString()}',
                     textAlign: TextAlign.center,
                   ),
                   if (onRetry != null) ...[
                     const SizedBox(height: 16),
                     ElevatedButton(
                       onPressed: onRetry,
                       child: const Text('Wiederholen'),
                     ),
                   ],
                 ],
               ),
             );
    }
    
    return builder();
  }

  /// Löscht alle Loading States (z.B. beim dispose)
  void clearAllLoadingStates() {
    _loadingStates.clear();
    _errors.clear();
  }

  @override
  void dispose() {
    clearAllLoadingStates();
    super.dispose();
  }
}

/// Globaler Loading State Manager für App-weite Loading-Zustände
class GlobalLoadingManager extends ChangeNotifier {
  static final GlobalLoadingManager _instance = GlobalLoadingManager._internal();
  factory GlobalLoadingManager() => _instance;
  GlobalLoadingManager._internal();

  final Map<String, bool> _globalLoadingStates = {};
  final Map<String, dynamic> _globalErrors = {};

  /// Prüft ob eine globale Operation gerade lädt
  bool isGlobalLoading(String operation) => _globalLoadingStates[operation] ?? false;

  /// Prüft ob eine globale Operation einen Fehler hat
  bool hasGlobalError(String operation) => _globalErrors.containsKey(operation);

  /// Gibt den globalen Fehler für eine Operation zurück
  dynamic getGlobalError(String operation) => _globalErrors[operation];

  /// Setzt den globalen Loading-Status
  void setGlobalLoading(String operation, bool loading) {
    _globalLoadingStates[operation] = loading;
    if (loading) {
      _globalErrors.remove(operation);
    }
    notifyListeners();
  }

  /// Setzt einen globalen Fehler
  void setGlobalError(String operation, dynamic error) {
    _globalLoadingStates[operation] = false;
    _globalErrors[operation] = error;
    notifyListeners();
  }

  /// Löscht einen globalen Fehler
  void clearGlobalError(String operation) {
    _globalErrors.remove(operation);
    notifyListeners();
  }

  /// Führt eine globale Operation mit Loading State aus
  Future<R> executeGlobalOperation<R>(
    String operation,
    Future<R> Function() task, {
    void Function(R result)? onSuccess,
    void Function(dynamic error)? onError,
  }) async {
    try {
      setGlobalLoading(operation, true);
      final result = await task();
      
      _globalLoadingStates[operation] = false;
      notifyListeners();
      
      onSuccess?.call(result);
      return result;
    } catch (error) {
      setGlobalError(operation, error);
      onError?.call(error);
      rethrow;
    }
  }
}

/// Widget für globale Loading-Overlays
class GlobalLoadingOverlay extends StatelessWidget {
  final Widget child;
  final String? operation;
  final String? loadingMessage;

  const GlobalLoadingOverlay({
    super.key,
    required this.child,
    this.operation,
    this.loadingMessage,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: GlobalLoadingManager(),
      builder: (context, _) {
        final isLoading = operation != null 
            ? GlobalLoadingManager().isGlobalLoading(operation!)
            : false;

        return Stack(
          children: [
            child,
            if (isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: Center(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          if (loadingMessage != null) ...[
                            const SizedBox(height: 16),
                            Text(
                              loadingMessage!,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Utility-Klasse für Loading-Widgets
class LoadingWidgets {
  /// Standard Loading Indicator
  static Widget standardLoading({String? message}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(message),
          ],
        ],
      ),
    );
  }

  /// Kleine Loading Indicator für Buttons
  static Widget buttonLoading({Color? color}) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(
          color ?? Colors.white,
        ),
      ),
    );
  }

  /// Loading Indicator für Listen
  static Widget listLoading({String? message}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            if (message != null) ...[
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Shimmer-ähnlicher Loading-Effekt
  static Widget shimmerLoading({
    double? width,
    double? height,
    BorderRadius? borderRadius,
  }) {
    return Container(
      width: width,
      height: height ?? 16,
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.3),
        borderRadius: borderRadius ?? BorderRadius.circular(4),
      ),
    );
  }
}