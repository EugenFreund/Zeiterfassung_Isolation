import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/admin_user.dart';

import '../providers/auth_state_notifier.dart';
import '../services/role_service.dart';
import '../services/admin_service.dart';
import '../models/auth_exception.dart';
import '../models/auth_error_type.dart';
import '../utils/error_handler.dart';
import '../utils/loading_state_manager.dart';
import '../utils/retry_mechanism.dart';
import 'password_reset_dialog.dart';


/// Screen für die Verwaltung aller Benutzer
///
/// Zeigt eine Liste aller Benutzer mit Rollen-Badges und Aktionen
/// Ermöglicht Suchen, Filtern und Verwalten von Benutzern
class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen>
    with LoadingStateMixin {
  late final RoleService _roleService;
  final TextEditingController _searchController = TextEditingController();
  late final AdminService _adminService;

  List<AdminUser> _allUsers = [];
  List<AdminUser> _filteredUsers = [];
  String _selectedRoleFilter = 'Alle';
  String _selectedStatusFilter = 'Alle';

  static const String _loadUsersOperation = 'load_users';

  @override
  void initState() {
    super.initState();
    _adminService = Provider.of<AdminService>(context, listen: false);
    _roleService = Provider.of<RoleService>(context, listen: false);
    _loadUsers();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  /// Lädt alle Benutzer vom Backend
  Future<void> _loadUsers() async {
    await RetryMechanism.executeWithRetry(
      () => executeWithLoading(
        _loadUsersOperation,
        () async {
          // Hole aktuelle Admin-ID
          final authNotifier = Provider.of<AuthStateNotifier>(context, listen: false);
          final currentUser = authNotifier.state.profile;
          
          if (currentUser == null) {
            throw AuthException(
              AuthErrorType.invalidCredentials,
              'Benutzer nicht angemeldet',
            );
          }

          // Lade echte Daten vom AdminService mit Admin-ID
          final users = await _adminService.getAllUsers(currentUser.userId);

          setState(() {
            _allUsers = users;
            _filteredUsers = users;
          });
        },
        loadingMessage: 'Lade Benutzer...',
        onSuccess: (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Benutzer erfolgreich geladen'),
                  ],
                ),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
        onError: (error) {
          if (mounted) {
            AdminErrorHandler.showErrorSnackBar(
              context,
              error,
              showRetry: true,
              onRetry: _loadUsers,
            );
          }
        },
      ),
      maxRetries: 3,
      onRetry: (attempt, error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Wiederhole Ladevorgang... Versuch $attempt'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
    );
  }

  /// Wird aufgerufen wenn sich der Suchtext ändert
  void _onSearchChanged() {
    _applyFilters();
  }

  /// Wendet alle Filter auf die Benutzerliste an
  void _applyFilters() {
    setState(() {
      _filteredUsers = _allUsers.where((user) {
        // Suchfilter
        final searchTerm = _searchController.text.toLowerCase();
        final matchesSearch =
            searchTerm.isEmpty ||
            user.fullName.toLowerCase().contains(searchTerm) ||
            user.id.toLowerCase().contains(searchTerm);

        // Rollenfilter
        final matchesRole =
            _selectedRoleFilter == 'Alle' ||
            (_selectedRoleFilter == 'Admin' && user.isAdmin) ||
            (_selectedRoleFilter == 'Benutzer' && user.isUser);

        // Statusfilter
        final matchesStatus =
            _selectedStatusFilter == 'Alle' ||
            (_selectedStatusFilter == 'Aktiviert' && user.isActivated) ||
            (_selectedStatusFilter == 'Deaktiviert' && !user.isActivated);

        return matchesSearch && matchesRole && matchesStatus;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthStateNotifier>(
      builder: (context, authNotifier, child) {
        final profile = authNotifier.state.profile;

        // Sicherheitsprüfung: Nur Admins dürfen diese Seite sehen
        if (!_roleService.canAccessAdminFeatures(profile)) {
          return Scaffold(
            appBar: AppBar(title: const Text('Benutzerverwaltung')),
            body: const Center(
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
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Benutzerverwaltung'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadUsers,
                tooltip: 'Aktualisieren',
              ),
            ],
          ),
          body: Column(
            children: [
              _buildSearchAndFilters(),
              Expanded(child: _buildUserList()),
            ],
          ),
        );
      },
    );
  }

  /// Erstellt die Such- und Filterleiste
  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Suchfeld
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Benutzer suchen...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Filter-Dropdowns
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedRoleFilter,
                  decoration: const InputDecoration(
                    labelText: 'Rolle',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['Alle', 'Admin', 'Benutzer'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedRoleFilter = newValue ?? 'Alle';
                    });
                    _applyFilters();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedStatusFilter,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['Alle', 'Aktiviert', 'Deaktiviert'].map((
                    String value,
                  ) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedStatusFilter = newValue ?? 'Alle';
                    });
                    _applyFilters();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Erstellt die Benutzerliste
  Widget _buildUserList() {
    return buildLoadingStateWidget(
      _loadUsersOperation,
      () => _buildUserListContent(),
      loadingBuilder: (message) => AdminLoadingWidgets.userListSkeleton(),
      errorBuilder: (error) => Center(
        child: AdminErrorHandler.buildErrorWidget(
          error,
          onRetry: _loadUsers,
          customMessage: 'Fehler beim Laden der Benutzer',
        ),
      ),
      onRetry: _loadUsers,
    );
  }

  /// Erstellt den Inhalt der Benutzerliste
  Widget _buildUserListContent() {
    if (_filteredUsers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              _allUsers.isEmpty
                  ? 'Keine Benutzer gefunden'
                  : 'Keine Benutzer entsprechen den Filterkriterien',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            if (_allUsers.isNotEmpty) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _selectedRoleFilter = 'Alle';
                    _selectedStatusFilter = 'Alle';
                  });
                  _applyFilters();
                },
                child: const Text('Filter zurücksetzen'),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadUsers,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _filteredUsers.length,
        itemBuilder: (context, index) {
          final user = _filteredUsers[index];
          return _buildUserCard(user);
        },
      ),
    );
  }

  /// Erstellt eine Benutzer-Karte
  Widget _buildUserCard(AdminUser user) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: user.isAdmin ? Colors.blue : Colors.green,
          child: Text(
            '${user.vorname[0]}${user.nachname[0]}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                user.fullName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            _buildRoleBadge(user),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  user.isActivated ? Icons.check_circle : Icons.cancel,
                  size: 16,
                  color: user.isActivated ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 4),
                Text(
                  user.statusDisplayName,
                  style: TextStyle(
                    color: user.isActivated ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (user.lastLogin != null) ...[
              Row(
                children: [
                  const Icon(Icons.access_time, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    'Letzter Login: ${_formatLastLogin(user.lastLogin!)}',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ] else ...[
              const Row(
                children: [
                  Icon(Icons.access_time, size: 16, color: Colors.grey),
                  SizedBox(width: 4),
                  Text(
                    'Noch nie angemeldet',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ],
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (String action) => _handleUserAction(action, user),
          itemBuilder: (BuildContext context) => [
            const PopupMenuItem<String>(
              value: 'reset_password',
              child: Row(
                children: [
                  Icon(Icons.lock_reset, size: 20),
                  SizedBox(width: 8),
                  Text('Passwort zurücksetzen'),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: user.isActivated ? 'deactivate' : 'activate',
              child: Row(
                children: [
                  Icon(
                    user.isActivated ? Icons.block : Icons.check_circle,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(user.isActivated ? 'Deaktivieren' : 'Aktivieren'),
                ],
              ),
            ),
            const PopupMenuItem<String>(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, size: 20),
                  SizedBox(width: 8),
                  Text('Bearbeiten'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Erstellt ein Rollen-Badge
  Widget _buildRoleBadge(AdminUser user) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: user.isAdmin ? Colors.blue : Colors.green,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        user.roleDisplayName,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  /// Formatiert das letzte Login-Datum
  String _formatLastLogin(DateTime lastLogin) {
    final now = DateTime.now();
    final difference = now.difference(lastLogin);

    if (difference.inMinutes < 60) {
      return 'vor ${difference.inMinutes} Min.';
    } else if (difference.inHours < 24) {
      return 'vor ${difference.inHours} Std.';
    } else if (difference.inDays < 7) {
      return 'vor ${difference.inDays} Tag(en)';
    } else {
      return '${lastLogin.day}.${lastLogin.month}.${lastLogin.year}';
    }
  }

  /// Behandelt Benutzer-Aktionen
  void _handleUserAction(String action, AdminUser user) {
    switch (action) {
      case 'reset_password':
        _showPasswordResetDialog(user);
        break;
      case 'activate':
      case 'deactivate':
        _toggleUserActivation(user);
        break;
      case 'edit':
        _showEditUserDialog(user);
        break;
    }
  }

  /// Zeigt Dialog für Passwort-Reset
  void _showPasswordResetDialog(AdminUser user) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return PasswordResetDialog(
          users: [user], // Nur den ausgewählten Benutzer anzeigen
          onResetPassword: _performPasswordReset,
        );
      },
    );
  }

  /// Führt das Passwort-Reset für einen Benutzer durch
  Future<String> _performPasswordReset(AdminUser user) async {
    return await AdminErrorHandler.safeAsyncOperation(
          () async {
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

            // Führe Passwort-Reset durch mit Retry-Mechanismus
            final temporaryPassword = await RetryMechanism.executeWithRetry(
              () =>
                  _adminService.resetUserPassword(user.id, currentUser.userId),
              maxRetries: 2,
            );

            // Zeige Erfolgsmeldung
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        'Passwort für ${user.fullName} erfolgreich zurückgesetzt',
                      ),
                    ],
                  ),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 3),
                ),
              );

              // Aktualisiere Benutzerliste
              _loadUsers();
            }

            return temporaryPassword;
          },
          context: context,
          loadingMessage: 'Setze Passwort zurück...',
          showLoadingDialog: true,
          successMessage: 'Passwort erfolgreich zurückgesetzt',
          onError: (error) {
            AdminErrorHandler.showErrorDialog(
              context,
              error,
              title: 'Passwort-Reset fehlgeschlagen',
              showRetry: false,
            );
          },
        ) ??
        '';
  }

  /// Aktiviert/Deaktiviert einen Benutzer
  void _toggleUserActivation(AdminUser user) {
    // TODO: Implementierung in späterem Task
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${user.isActivated ? 'Deaktivierung' : 'Aktivierung'} von ${user.fullName} wird implementiert',
        ),
      ),
    );
  }

  /// Zeigt Dialog zum Bearbeiten eines Benutzers
  void _showEditUserDialog(AdminUser user) {
    // TODO: Implementierung in späterem Task
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Bearbeitung von ${user.fullName} wird implementiert'),
      ),
    );
  }


}
