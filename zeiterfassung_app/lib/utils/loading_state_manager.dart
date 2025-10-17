import 'package:flutter/material.dart';

/// Manager für Loading-States in Admin-Operationen
/// 
/// Bietet einheitliche Loading-Anzeigen und State-Management
/// für alle Admin-Funktionen
class LoadingStateManager extends ChangeNotifier {
  final Map<String, bool> _loadingStates = {};
  final Map<String, String> _loadingMessages = {};
  final Map<String, dynamic> _errors = {};

  /// Prüft ob eine Operation lädt
  bool isLoading(String operationId) {
    return _loadingStates[operationId] ?? false;
  }

  /// Prüft ob irgendeine Operation lädt
  bool get hasAnyLoading {
    return _loadingStates.values.any((loading) => loading);
  }

  /// Gibt die Loading-Nachricht für eine Operation zurück
  String? getLoadingMessage(String operationId) {
    return _loadingMessages[operationId];
  }

  /// Gibt den Fehler für eine Operation zurück
  dynamic getError(String operationId) {
    return _errors[operationId];
  }

  /// Prüft ob eine Operation einen Fehler hat
  bool hasError(String operationId) {
    return _errors.containsKey(operationId);
  }

  /// Startet eine Loading-Operation
  void startLoading(String operationId, {String? message}) {
    _loadingStates[operationId] = true;
    if (message != null) {
      _loadingMessages[operationId] = message;
    }
    _errors.remove(operationId);
    notifyListeners();
  }

  /// Beendet eine Loading-Operation erfolgreich
  void stopLoading(String operationId) {
    _loadingStates[operationId] = false;
    _loadingMessages.remove(operationId);
    _errors.remove(operationId);
    notifyListeners();
  }

  /// Beendet eine Loading-Operation mit Fehler
  void stopLoadingWithError(String operationId, dynamic error) {
    _loadingStates[operationId] = false;
    _loadingMessages.remove(operationId);
    _errors[operationId] = error;
    notifyListeners();
  }

  /// Löscht alle States
  void clearAll() {
    _loadingStates.clear();
    _loadingMessages.clear();
    _errors.clear();
    notifyListeners();
  }

  /// Löscht den State für eine spezifische Operation
  void clearOperation(String operationId) {
    _loadingStates.remove(operationId);
    _loadingMessages.remove(operationId);
    _errors.remove(operationId);
    notifyListeners();
  }

  /// Führt eine Operation mit automatischem State-Management aus
  Future<T?> executeOperation<T>(
    String operationId,
    Future<T> Function() operation, {
    String? loadingMessage,
    void Function(T result)? onSuccess,
    void Function(dynamic error)? onError,
  }) async {
    try {
      startLoading(operationId, message: loadingMessage);
      final result = await operation();
      stopLoading(operationId);
      onSuccess?.call(result);
      return result;
    } catch (error) {
      stopLoadingWithError(operationId, error);
      onError?.call(error);
      return null;
    }
  }
}

/// Widget für einheitliche Loading-Anzeigen
class LoadingStateWidget extends StatelessWidget {
  final LoadingStateManager manager;
  final String operationId;
  final Widget Function() builder;
  final Widget Function(dynamic error)? errorBuilder;
  final Widget Function(String message)? loadingBuilder;
  final VoidCallback? onRetry;

  const LoadingStateWidget({
    super.key,
    required this.manager,
    required this.operationId,
    required this.builder,
    this.errorBuilder,
    this.loadingBuilder,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: manager,
      builder: (context, child) {
        if (manager.isLoading(operationId)) {
          final message = manager.getLoadingMessage(operationId) ?? 'Lädt...';
          return loadingBuilder?.call(message) ?? _buildDefaultLoading(message);
        }

        if (manager.hasError(operationId)) {
          final error = manager.getError(operationId);
          return errorBuilder?.call(error) ?? _buildDefaultError(error);
        }

        return builder();
      },
    );
  }

  Widget _buildDefaultLoading(String message) {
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
        ],
      ),
    );
  }

  Widget _buildDefaultError(dynamic error) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error,
            color: Colors.red.shade700,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            error.toString(),
            style: TextStyle(
              color: Colors.red.shade700,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                manager.clearOperation(operationId);
                onRetry!();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Erneut versuchen'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Mixin für Widgets die Loading-States verwenden
mixin LoadingStateMixin<T extends StatefulWidget> on State<T> {
  late final LoadingStateManager _loadingManager;

  LoadingStateManager get loadingManager => _loadingManager;

  @override
  void initState() {
    super.initState();
    _loadingManager = LoadingStateManager();
  }

  @override
  void dispose() {
    _loadingManager.dispose();
    super.dispose();
  }

  /// Führt eine Operation mit Loading-State aus
  Future<R?> executeWithLoading<R>(
    String operationId,
    Future<R> Function() operation, {
    String? loadingMessage,
    void Function(R result)? onSuccess,
    void Function(dynamic error)? onError,
  }) {
    return _loadingManager.executeOperation(
      operationId,
      operation,
      loadingMessage: loadingMessage,
      onSuccess: onSuccess,
      onError: onError,
    );
  }

  /// Erstellt ein Loading-State-Widget
  Widget buildLoadingStateWidget(
    String operationId,
    Widget Function() builder, {
    Widget Function(dynamic error)? errorBuilder,
    Widget Function(String message)? loadingBuilder,
    VoidCallback? onRetry,
  }) {
    return LoadingStateWidget(
      manager: _loadingManager,
      operationId: operationId,
      builder: builder,
      errorBuilder: errorBuilder,
      loadingBuilder: loadingBuilder,
      onRetry: onRetry,
    );
  }
}

/// Spezielle Loading-Widgets für verschiedene Anwendungsfälle
class AdminLoadingWidgets {
  /// Loading-Widget für Benutzerliste
  static Widget userListLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Lade Benutzer...',
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  /// Loading-Widget für Passwort-Reset
  static Widget passwordResetLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Setze Passwort zurück...',
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  /// Loading-Widget für Benutzer-Erstellung
  static Widget userCreationLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Erstelle Benutzer...',
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  /// Loading-Widget für Admin-Dashboard
  static Widget dashboardLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Lade Dashboard...',
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  /// Skeleton-Loading für Benutzerliste
  static Widget userListSkeleton() {
    return ListView.builder(
      itemCount: 5,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                shape: BoxShape.circle,
              ),
            ),
            title: Container(
              height: 16,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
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
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: 12,
                  width: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
            trailing: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Shimmer-Effekt für Loading-Animationen
  static Widget shimmerContainer({
    required double width,
    required double height,
    BorderRadius? borderRadius,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: borderRadius ?? BorderRadius.circular(4),
      ),
    );
  }
}