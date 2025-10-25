import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/work_status.dart';
import '../models/action_type.dart';
import '../providers/app_state_notifier.dart';
import '../providers/auth_state_notifier.dart';
import '../services/role_service.dart';
import '../utils/error_handler.dart';
import '../utils/error_message_mapper.dart';
import 'action_button.dart';
import 'time_overview_screen.dart';
import 'admin_screen.dart';
import 'error_display_widget.dart';
import 'session_expiry_handler.dart';
import 'debug_screen.dart';
import '../config/environment_config.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with TickerProviderStateMixin, SessionExpiryMixin {
  TabController? _tabController;
  late final RoleService _roleService;
  bool _isAdmin = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    // TabController wird in didChangeDependencies initialisiert
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _roleService = Provider.of<RoleService>(context, listen: false);
      _checkUserRoleAndInitializeTabs();
      
      // Starte Session-Überwachung für zusätzliche Sicherheit
      setupSessionExpiryHandling(
        onWarning: () {
          // Optional: Zusätzliche Warnung für MainScreen
        },
        onExpired: () {
          // Session abgelaufen - Benutzer zur Anmeldung weiterleiten
          context.read<AuthStateNotifier>().logout();
        },
      );
      
      _isInitialized = true;
    }
  }

  /// Prüft die Benutzerrolle und initialisiert den TabController entsprechend
  void _checkUserRoleAndInitializeTabs() {
    final authState = context.read<AuthStateNotifier>().state;
    final wasAdmin = _isAdmin;
    _isAdmin = _roleService.canAccessAdminFeatures(authState.profile);
    
    // TabController nur neu erstellen wenn sich die Admin-Berechtigung geändert hat
    if (_tabController == null || wasAdmin != _isAdmin) {
      _tabController?.dispose();
      var tabCount = _isAdmin ? 3 : 2;
      // Debug-Tab in Development-Umgebung hinzufügen
      if (EnvironmentConfig.current.isDevelopment) {
        tabCount++;
      }
      _tabController = TabController(length: tabCount, vsync: this);
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  /// Erstellt die Tab-Liste basierend auf der Benutzerrolle
  List<Tab> _buildTabs() {
    final tabs = <Tab>[];
    
    // Admin-Tab als erstes (nur für Administratoren)
    if (_isAdmin) {
      tabs.add(const Tab(
        icon: Icon(Icons.admin_panel_settings),
        text: 'Admin',
      ));
    }
    
    // Standard-Tabs
    tabs.addAll([
      const Tab(
        icon: Icon(Icons.access_time),
        text: 'Stempeln',
      ),
      const Tab(
        icon: Icon(Icons.list),
        text: 'Übersicht',
      ),
    ]);
    
    // Debug-Tab in Development-Umgebung
    if (EnvironmentConfig.current.isDevelopment) {
      tabs.add(const Tab(
        icon: Icon(Icons.bug_report),
        text: 'Debug',
      ));
    }
    
    return tabs;
  }

  /// Erstellt die TabView-Liste basierend auf der Benutzerrolle
  List<Widget> _buildTabViews() {
    final views = <Widget>[];
    
    // Admin-Screen als erstes (nur für Administratoren)
    if (_isAdmin) {
      views.add(const AdminScreen());
    }
    
    // Standard-Views
    views.addAll([
      _buildTimeTrackingTab(),
      const TimeOverviewScreen(),
    ]);
    
    // Debug-Screen in Development-Umgebung
    if (EnvironmentConfig.current.isDevelopment) {
      views.add(const DebugScreen());
    }
    
    return views;
  }

  @override
  Widget build(BuildContext context) {
    // Sicherstellen, dass TabController initialisiert ist
    if (_tabController == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Consumer<AuthStateNotifier>(
      builder: (context, authNotifier, child) {
        // Prüfe ob sich die Rolle geändert hat und TabController aktualisiert werden muss
        final currentIsAdmin = _roleService.canAccessAdminFeatures(authNotifier.state.profile);
        if (currentIsAdmin != _isAdmin) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            setState(() {
              _checkUserRoleAndInitializeTabs();
            });
          });
        }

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
              controller: _tabController!,
              tabs: _buildTabs(),
            ),
          ),
          body: TabBarView(
            controller: _tabController!,
            children: _buildTabViews(),
          ),
        );
      },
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
              // Zeige Fehler mit verbesserter Darstellung
              if (state.error != null) ...[
                ErrorDisplayWidget(
                  error: state.error!,
                  displayType: ErrorDisplayType.banner,
                  onRetry: () => notifier.clearError(),
                  onDismiss: () => notifier.clearError(),
                  showDismissButton: true,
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

  /// Behandelt Aktionen mit verbesserter Fehlerbehandlung
  Future<void> _handleActionWithErrorHandling(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      
      // Prüfe ob es sich um einen 401-Fehler handelt
      if (ErrorMessageMapper.requiresLogout(error)) {
        AdminErrorHandler.handle401Response(context);
        // Zusätzlich: Logout durchführen
        context.read<AuthStateNotifier>().logout();
      } else {
        // Zeige anderen Fehler als SnackBar
        context.showErrorSnackBar(error);
      }
    }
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
          title: ActionType.start.displayName,
          size: ButtonSize.large,
          onPressed: () => _handleActionWithErrorHandling(
            context, 
            () => notifier.recordAction(ActionType.start),
          ),
        );

      case WorkStatus.working:
        return Column(
          children: [
            ActionButton(
              title: ActionType.end.displayName,
              size: ButtonSize.medium,
              onPressed: () => _handleActionWithErrorHandling(
                context,
                () => notifier.recordAction(ActionType.end),
              ),
            ),
            const SizedBox(height: 16),
            ActionButton(
              title: ActionType.pauseStart.displayName,
              size: ButtonSize.medium,
              onPressed: () => _handleActionWithErrorHandling(
                context,
                () => notifier.recordAction(ActionType.pauseStart),
              ),
            ),
          ],
        );

      case WorkStatus.onBreak:
        return Column(
          children: [
            ActionButton(
              title: ActionType.end.displayName,
              size: ButtonSize.medium,
              onPressed: () => _handleActionWithErrorHandling(
                context,
                () => notifier.recordAction(ActionType.end),
              ),
            ),
            const SizedBox(height: 16),
            ActionButton(
              title: ActionType.pauseEnd.displayName,
              size: ButtonSize.medium,
              onPressed: () => _handleActionWithErrorHandling(
                context,
                () => notifier.recordAction(ActionType.pauseEnd),
              ),
            ),
          ],
        );
    }
  }
}
