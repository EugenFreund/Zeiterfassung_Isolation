import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/work_status.dart';
import '../models/action_type.dart';
import '../providers/app_state_notifier.dart';
import '../providers/auth_state_notifier.dart';
import 'action_button.dart';
import 'time_overview_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zeiterfassung'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'logout') {
                _showLogoutDialog(context);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 8),
                    Text('Abmelden'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.access_time),
              text: 'Stempeln',
            ),
            Tab(
              icon: Icon(Icons.list),
              text: 'Übersicht',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTimeTrackingTab(),
          const TimeOverviewScreen(),
        ],
      ),
    );
  }

  Widget _buildTimeTrackingTab() {
    return Consumer<AppStateNotifier>(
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
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Abmelden'),
          content: const Text('Möchten Sie sich wirklich abmelden?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Abbrechen'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.read<AuthStateNotifier>().logout();
              },
              child: const Text('Abmelden'),
            ),
          ],
        );
      },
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
