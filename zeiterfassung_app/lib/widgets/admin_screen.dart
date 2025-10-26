import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_state_notifier.dart';
import '../services/role_service.dart';
import '../services/admin_service.dart';
import '../models/create_user_request.dart';
import '../models/create_user_request_new.dart';
import '../models/create_user_response.dart';
import '../models/create_user_response_new.dart';
import '../models/admin_dashboard_response.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';
import '../utils/error_handler.dart';
import '../utils/loading_state_manager.dart';
import '../utils/retry_mechanism.dart';
import 'user_management_screen.dart';
import 'create_user_dialog.dart';

/// Admin-Dashboard mit Übersicht über administrative Funktionen
/// 
/// Zeigt Schnellaktionen und Statistiken für Administratoren
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with LoadingStateMixin {
  late final RoleService _roleService;
  late final AdminService _adminService;
  static const String _loadAdminDataOperation = 'load_admin_data';

  @override
  void initState() {
    super.initState();
    _roleService = Provider.of<RoleService>(context, listen: false);
    _adminService = Provider.of<AdminService>(context, listen: false);
    _loadAdminData();
  }

  AdminDashboardResponse? _dashboardData;

  /// Lädt Admin-Daten und Statistiken
  Future<void> _loadAdminData() async {
    await RetryMechanism.executeWithRetry(
      () => executeWithLoading(
        _loadAdminDataOperation,
        () async {
          final dashboardResponse = await _adminService.getDashboardStatistics();
          setState(() {
            _dashboardData = dashboardResponse;
          });
        },
        loadingMessage: 'Lade Admin-Dashboard...',
        onError: (error) {
          if (mounted) {
            AdminErrorHandler.showErrorSnackBar(
              context,
              error,
              showRetry: true,
              onRetry: _loadAdminData,
            );
          }
        },
      ),
      maxRetries: 3,
      onRetry: (attempt, error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Wiederhole Versuch $attempt...'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthStateNotifier>(
      builder: (context, authNotifier, child) {
        final profile = authNotifier.state.profile;
        
        // Sicherheitsprüfung: Nur Admins dürfen diese Seite sehen
        if (!_roleService.canAccessAdminFeatures(profile)) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.security,
                  size: 64,
                  color: Colors.red,
                ),
                SizedBox(height: 16),
                Text(
                  'Keine Berechtigung',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Sie haben keine Berechtigung für diese Seite.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadAdminData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildWelcomeSection(profile?.firstName ?? 'Admin'),
                const SizedBox(height: 24),
                if (_dashboardData != null && _dashboardData!.hasData) ...[
                  _buildDashboardStatistics(_dashboardData!.data!),
                  const SizedBox(height: 24),
                ],
                _buildQuickActions(),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Begrüßungsbereich für den Administrator
  Widget _buildWelcomeSection(String firstName) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(
              Icons.admin_panel_settings,
              size: 48,
              color: Colors.blue,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Willkommen, $firstName!',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Admin-Dashboard',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Dashboard-Statistiken anzeigen
  Widget _buildDashboardStatistics(AdminDashboardData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Übersicht',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'Benutzer gesamt',
                value: data.totalUsers.toString(),
                icon: Icons.people,
                color: Colors.blue,
                subtitle: '${data.activeUsers} aktiv',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                title: 'Zeiteinträge heute',
                value: data.timeEntriesToday.toString(),
                icon: Icons.access_time,
                color: Colors.green,
                subtitle: 'von ${data.totalTimeEntries} gesamt',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'Diese Woche',
                value: data.timeEntriesThisWeek.toString(),
                icon: Icons.calendar_view_week,
                color: Colors.orange,
                subtitle: 'Zeiteinträge',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                title: 'Unverifiziert',
                value: data.unverifiedUsers.toString(),
                icon: Icons.warning,
                color: data.unverifiedUsers > 0 ? Colors.red : Colors.grey,
                subtitle: 'Benutzer',
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Erstellt eine Statistik-Karte
  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String subtitle,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Schnellaktionen für häufige Admin-Aufgaben
  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Schnellaktionen',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Column(
          children: [
            // Erste Zeile: 2 Karten
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    title: 'Benutzer verwalten',
                    subtitle: 'Alle Benutzer anzeigen',
                    icon: Icons.people,
                    color: Colors.blue,
                    onTap: () => _navigateToUserManagement(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionCard(
                    title: 'Neuen Benutzer anlegen',
                    subtitle: 'Benutzer hinzufügen',
                    icon: Icons.person_add,
                    color: Colors.green,
                    onTap: () => _showCreateUserDialog(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Zweite Zeile: 2 Karten
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    title: 'Passwort zurücksetzen',
                    subtitle: 'Benutzerpasswort ändern',
                    icon: Icons.lock_reset,
                    color: Colors.orange,
                    onTap: () => _showPasswordResetDialog(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionCard(
                    title: 'Systemeinstellungen',
                    subtitle: 'Konfiguration anpassen',
                    icon: Icons.settings,
                    color: Colors.purple,
                    onTap: () => _navigateToSettings(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Erstellt eine Aktions-Karte
  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 120, // Feste Höhe für konsistentes Layout
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 24,
                color: color,
              ),
              const SizedBox(height: 4),
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 2),
              Flexible(
                child: Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }



  /// Navigation zur Benutzerverwaltung
  void _navigateToUserManagement() {
    try {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const UserManagementScreen(),
        ),
      );
    } catch (error) {
      AdminErrorHandler.showErrorSnackBar(
        context,
        error,
        showRetry: false,
      );
    }
  }

  /// Zeigt Dialog für Passwort-Reset
  void _showPasswordResetDialog() {
    // TODO: Dialog implementieren - wird in UserManagementScreen verfügbar sein
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.info, color: Colors.white),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Passwort-Reset ist in der Benutzerverwaltung verfügbar',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.blue,
      ),
    );
  }

  /// Zeigt Dialog für Benutzer-Erstellung
  void _showCreateUserDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return CreateUserDialog(onCreateUser: _performUserCreationWrapper);
      },
    );
  }

  /// Wrapper-Funktion für die Kompatibilität mit dem Dialog
  Future<CreateUserResponse> _performUserCreationWrapper(
    CreateUserRequest oldRequest,
  ) async {
    // Konvertiere alten Request zu neuem Request
    final newRequest = CreateUserRequestNew(
      vorname: oldRequest.vorname,
      nachname: oldRequest.nachname,
      email: '${oldRequest.vorname.toLowerCase()}.${oldRequest.nachname.toLowerCase()}@example.com', // Temporäre Email
      rolle: oldRequest.rolle,
    );

    try {
      final newResponse = await _performUserCreation(newRequest);
      
      // Konvertiere neue Response zu alter Response
      return CreateUserResponse(
        success: newResponse.success,
        userId: newResponse.userId,
        temporaryPassword: newResponse.temporaryPassword,
        errorMessage: newResponse.errorMessage,
      );
    } catch (e) {
      return CreateUserResponse(
        success: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Führt die Benutzer-Erstellung durch
  Future<CreateUserResponseNew> _performUserCreation(
    CreateUserRequestNew request,
  ) async {
    try {
      final authNotifier = Provider.of<AuthStateNotifier>(
        context,
        listen: false,
      );
      final currentUser = authNotifier.state.profile;

      if (currentUser == null) {
        throw AuthException(
          AuthErrorType.invalidCredentials,
          'Benutzer nicht angemeldet',
        );
      }

      // Führe Benutzer-Erstellung durch mit Retry-Mechanismus
      final response = await RetryMechanism.executeWithRetry(
        () => _adminService.createUser(
          firstName: request.vorname,
          lastName: request.nachname,
          email: request.email,
          role: request.rolle,
        ),
        maxRetries: 2,
      );

      if (mounted && response.success) {
        // Zeige Erfolgsmeldung
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Benutzer ${request.vorname} ${request.nachname} erfolgreich angelegt',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      return response;
    } catch (error) {
      if (mounted) {
        AdminErrorHandler.showErrorDialog(
          context,
          error,
          title: 'Benutzer-Erstellung fehlgeschlagen',
          showRetry: false,
        );
      }
      return CreateUserResponseNew.error(
        errorMessage: 'Fehler bei der Benutzer-Erstellung: $error',
      );
    }
  }



  /// Navigation zu Systemeinstellungen
  void _navigateToSettings() {
    // TODO: Navigation implementieren
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.construction, color: Colors.white),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Systemeinstellungen werden in einer späteren Version implementiert',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange,
      ),
    );
  }
}