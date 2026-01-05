import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_state_notifier.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';

import '../models/admin_dashboard_response.dart';
import '../models/api_exception.dart';
import '../models/auth_exception.dart';

import '../utils/error_handler.dart';
import '../utils/loading_state_manager.dart';
import '../utils/retry_mechanism.dart';
import 'user_management_screen.dart';


/// Admin-Dashboard mit Übersicht über administrative Funktionen
///
/// Zeigt Schnellaktionen und Statistiken für Administratoren
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with LoadingStateMixin {
  late final AuthService _authService;
  late final AdminService _adminService;
  static const String _loadAdminDataOperation = 'load_admin_data';

  @override
  void initState() {
    super.initState();
    _authService = Provider.of<AuthService>(context, listen: false);
    _adminService = Provider.of<AdminService>(context, listen: false);
    _initializeAdminScreen();
  }

  AdminDashboardResponse? _dashboardData;
  bool? _isAdmin;
  String? _userName;

  /// Initialisiert den Admin-Screen mit allen notwendigen Daten
  Future<void> _initializeAdminScreen() async {
    await executeWithLoading(
      _loadAdminDataOperation,
      () async {
        // Alle Daten parallel laden um doppelte API-Calls zu vermeiden
        final results = await Future.wait([
          _authService.isCurrentUserAdmin(),
          _getCurrentUserName(),
          _adminService.getDashboardStatistics(),
        ]);

        if (mounted) {
          setState(() {
            _isAdmin = results[0] as bool;
            _userName = results[1] as String;
            _dashboardData = results[2] as AdminDashboardResponse;
          });
        }
      },
      loadingMessage: 'Lade Admin-Dashboard...',
      onError: (error) {
        if (mounted) {
          AdminErrorHandler.showErrorSnackBar(
            context,
            error,
            showRetry: true,
            onRetry: _initializeAdminScreen,
          );
        }
      },
    );
  }

  /// Lädt nur die Dashboard-Daten neu (für Pull-to-Refresh)
  Future<void> _loadAdminData() async {
    await RetryMechanism.executeWithRetry(
      () => executeWithLoading(
        _loadAdminDataOperation,
        () async {
          final dashboardResponse = await _adminService
              .getDashboardStatistics();
          setState(() {
            _dashboardData = dashboardResponse;
          });
        },
        loadingMessage: 'Aktualisiere Dashboard...',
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
        // Zeige Loading während Initialisierung
        if (_isAdmin == null || _userName == null) {
          return const Center(child: CircularProgressIndicator());
        }

        // Sicherheitsprüfung: Nur Admins dürfen diese Seite sehen
        if (_isAdmin != true) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.security, size: 64, color: Colors.red),
                SizedBox(height: 16),
                Text(
                  'Keine Berechtigung',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                _buildWelcomeSection(_userName!),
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

  /// Holt den Namen des aktuellen Benutzers
  Future<String> _getCurrentUserName() async {
    try {
      final userClaims = await _authService.getCurrentUserProfile();
      return userClaims?.fullName.split(' ').first ?? 'Admin';
    } catch (e) {
      return 'Admin';
    }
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
                    style: TextStyle(fontSize: 14, color: Colors.grey),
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
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                value: data.todayTimeEntries.toString(),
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
                value: '0', // Nicht von API bereitgestellt
                icon: Icons.calendar_view_week,
                color: Colors.orange,
                subtitle: 'Zeiteinträge',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                title: 'Passwort-Reset',
                value: data.usersNeedingPasswordReset.toString(),
                icon: Icons.warning,
                color: data.usersNeedingPasswordReset > 0 ? Colors.red : Colors.grey,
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
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                    title: 'Benutzer hinzufügen',
                    subtitle: 'Neuen Benutzer erstellen',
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
              Icon(icon, size: 24, color: color),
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
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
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
        MaterialPageRoute(builder: (context) => const UserManagementScreen()),
      );
    } catch (error) {
      AdminErrorHandler.showErrorSnackBar(context, error, showRetry: false);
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
    showDialog(
      context: context,
      builder: (BuildContext context) => _CreateUserDialog(
        onUserCreated: () {
          // Dashboard-Daten neu laden nach Benutzer-Erstellung
          _loadAdminData();
        },
      ),
    );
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

/// Dialog für die Erstellung neuer Benutzer
class _CreateUserDialog extends StatefulWidget {
  final VoidCallback onUserCreated;

  const _CreateUserDialog({required this.onUserCreated});

  @override
  State<_CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<_CreateUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  String _selectedRole = 'user';
  bool _isActivated = true;
  bool _isLoading = false;

  late final AdminService _adminService;

  @override
  void initState() {
    super.initState();
    _adminService = Provider.of<AdminService>(context, listen: false);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _createUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await _adminService.createUser(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        email: _emailController.text.trim(),
        role: _selectedRole,
        isActivated: _isActivated,
      );

      if (mounted) {
        if (response.isSuccessful) {
          // Erfolg anzeigen
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Benutzer erfolgreich erstellt!'),
                        if (response.temporaryPassword != null)
                          Text(
                            'Temporäres Passwort: ${response.temporaryPassword}',
                            style: const TextStyle(fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 5),
            ),
          );

          // Dialog schließen und Callback aufrufen
          Navigator.of(context).pop();
          widget.onUserCreated();
        } else {
          // Fehler anzeigen
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(response.errorMessage ?? 'Unbekannter Fehler'),
                  ),
                ],
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        // Extrahiere benutzerfreundliche Nachricht
        String errorMessage;
        if (e is ApiException) {
          errorMessage = e.userFriendlyMessage;
        } else if (e is AuthException) {
          errorMessage = e.message;
        } else {
          errorMessage = 'Ein unerwarteter Fehler ist aufgetreten';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text(errorMessage)),
              ],
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.person_add, color: Colors.blue),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Neuen Benutzer erstellen',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _firstNameController,
                decoration: const InputDecoration(
                  labelText: 'Vorname',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vorname ist erforderlich';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _lastNameController,
                decoration: const InputDecoration(
                  labelText: 'Nachname',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nachname ist erforderlich';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'E-Mail',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'E-Mail ist erforderlich';
                  }
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                    return 'Ungültige E-Mail-Adresse';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Rolle',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.security),
                ),
                items: const [
                  DropdownMenuItem(value: 'user', child: Text('Benutzer')),
                  DropdownMenuItem(value: 'admin', child: Text('Administrator')),
                ],
                onChanged: (value) {
                  setState(() => _selectedRole = value!);
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Benutzer aktiviert'),
                subtitle: const Text('Benutzer kann sich sofort anmelden'),
                value: _isActivated,
                onChanged: (value) {
                  setState(() => _isActivated = value);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _createUser,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Erstellen'),
        ),
      ],
    );
  }
}
