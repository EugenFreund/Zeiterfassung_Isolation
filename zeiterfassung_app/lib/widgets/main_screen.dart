import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/work_status.dart';
import '../models/action_type.dart';
import '../providers/app_state_notifier.dart';
import 'action_button.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zeiterfassung'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Consumer<AppStateNotifier>(
        builder: (context, notifier, child) {
          final state = notifier.state;

          if (state.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Zeige Fehler falls vorhanden
                if (state.error != null) ...[
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error, color: Colors.red),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            state.error!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Zeige ausstehende Einträge
                if (state.pendingEntries.isNotEmpty) ...[
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_off, color: Colors.orange),
                        const SizedBox(width: 8),
                        Text(
                          '${state.pendingEntries.length} Einträge warten auf Synchronisation',
                          style: const TextStyle(color: Colors.orange),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Buttons basierend auf WorkStatus
                _buildButtons(context, state.workStatus, notifier),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildButtons(
    BuildContext context,
    WorkStatus workStatus,
    AppStateNotifier notifier,
  ) {
    switch (workStatus) {
      case WorkStatus.notStarted:
        return ActionButton(
          title: 'Kommen',
          size: ButtonSize.large,
          onPressed: () => notifier.recordAction(ActionType.kommen),
        );

      case WorkStatus.working:
        return Column(
          children: [
            ActionButton(
              title: 'Gehen',
              size: ButtonSize.medium,
              onPressed: () => notifier.recordAction(ActionType.gehen),
            ),
            const SizedBox(height: 16),
            ActionButton(
              title: 'Pause starten',
              size: ButtonSize.medium,
              onPressed: () => notifier.recordAction(ActionType.pauseStart),
            ),
          ],
        );

      case WorkStatus.onBreak:
        return Column(
          children: [
            ActionButton(
              title: 'Gehen',
              size: ButtonSize.medium,
              onPressed: () => notifier.recordAction(ActionType.gehen),
            ),
            const SizedBox(height: 16),
            ActionButton(
              title: 'Pause beenden',
              size: ButtonSize.medium,
              onPressed: () => notifier.recordAction(ActionType.pauseEnde),
            ),
          ],
        );
    }
  }
}
