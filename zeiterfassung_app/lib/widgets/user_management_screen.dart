import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/admin_user.dart';
import '../models/update_user_request.dart';
import 'package:logger/logger.dart';
import '../config/service_locator.dart';

import '../providers/auth_state_notifier.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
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
  late final AuthService _authService;
  final TextEditingController _searchController = TextEditingController();
  late final AdminService _adminService;
  final Logger _logger = ServiceLocator.get<Logger>();

  List<AdminUser> _allUsers = [];
  List<AdminUser> _filteredUsers = [];
  String _selectedRoleFilter = 'Alle';
  String _selectedStatusFilter = 'Alle';
  bool? _isAdmin; // Cache für Admin-Status

  static const String _loadUsersOperation = 'load_users';

  @override
  void initState() {
    super.initState();
    _adminService = Provider.of<AdminService>(context, listen: false);
    _authService = Provider.of<AuthService>(context, listen: false);
    _initializeScreen();
    _searchController.addListener(_onSearchChanged);
  }

  /// Initialisiert den Screen mit Admin-Check und Benutzerdaten
  Future<void> _initializeScreen() async {
    // Admin-Status nur einmal beim Start prüfen
    final isAdmin = await _authService.isCurrentUserAdmin();
    if (mounted) {
      setState(() {
        _isAdmin = isAdmin;
      });

      // Nur wenn Admin, dann Benutzer laden
      if (isAdmin) {
        _loadUsers();
      }
    }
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

          // Lade echte Daten vom AdminService
          final userResponses = await _adminService.getAllUsers();

          // Konvertiere AdminUserResponse zu AdminUser
          final users = userResponses
              .map(
                (response) => AdminUser(
                  id: response.id,
                  firstName: response.firstName,
                  lastName: response.lastName,
                  role: response.role,
                  isActivated: response.isActivated,
                  lastLogin: response.lastLogin,
                ),
              )
              .toList();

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
        // Zeige Loading während Admin-Check
        if (_isAdmin == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Benutzerverwaltung')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        // Sicherheitsprüfung: Nur Admins dürfen diese Seite sehen
        if (_isAdmin != true) {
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
            color: Colors.black.withValues(alpha: 0.1),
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
                  initialValue: _selectedRoleFilter,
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
                  initialValue: _selectedStatusFilter,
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
            '${user.firstName.isNotEmpty ? user.firstName[0] : '?'}${user.lastName.isNotEmpty ? user.lastName[0] : '?'}',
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
          itemBuilder: (BuildContext context) {
            final authNotifier = Provider.of<AuthStateNotifier>(
              context,
              listen: false,
            );
            final currentUserId = authNotifier.state.profile?.userId;
            final isOwnAccount = currentUserId == user.id;

            return [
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
              PopupMenuItem<String>(
                value: 'delete',
                enabled: !isOwnAccount,
                child: Tooltip(
                  message: isOwnAccount
                      ? 'Sie können sich nicht selbst löschen'
                      : '',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete,
                        size: 20,
                        color: isOwnAccount ? Colors.grey : Colors.red,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Löschen',
                        style: TextStyle(
                          color: isOwnAccount ? Colors.grey : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ];
          },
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
    } else {
      return '${lastLogin.day}.${lastLogin.month}.${lastLogin.year}';
    }
  }

  /// Hilfsmethode zum Aktualisieren eines Benutzers im lokalen State
  void _updateLocalUser(AdminUser updatedUser) {
    setState(() {
      final index = _allUsers.indexWhere((u) => u.id == updatedUser.id);
      if (index != -1) {
        _allUsers[index] = updatedUser;
        _applyFilters();
      }
    });
  }

  /// Hilfsmethode zum Entfernen eines Benutzers aus dem lokalen State
  void _removeLocalUser(String userId) {
    setState(() {
      _allUsers.removeWhere((u) => u.id == userId);
      _applyFilters();
    });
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
      case 'delete':
        _showDeleteConfirmationDialog(user);
        break;
    }
  }

  /// Zeigt Dialog für Passwort-Reset
  void _showPasswordResetDialog(AdminUser user) {
    _logger.d(
      'DEBUG: _showPasswordResetDialog called for user: ${user.fullName}',
    );
    try {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          _logger.d('DEBUG: Building PasswordResetDialog');
          return PasswordResetDialog(
            users: [user], // Nur den ausgewählten Benutzer anzeigen
            onResetPassword: _performPasswordReset,
          );
        },
      );
      _logger.d('DEBUG: showDialog completed');
    } catch (e, stackTrace) {
      _logger.e(
        'DEBUG: Error in _showPasswordResetDialog',
        error: e,
        stackTrace: stackTrace,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Fehler beim Öffnen des Dialogs: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Führt das Passwort-Reset für einen Benutzer durch
  Future<String> _performPasswordReset(AdminUser user) async {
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

      // Führe Passwort-Reset durch mit Retry-Mechanismus
      final response = await RetryMechanism.executeWithRetry(
        () => _adminService.resetUserPassword(user.id),
        maxRetries: 2,
      );

      final temporaryPassword = response.temporaryPassword ?? '';

      // Aktualisiere Benutzerliste
      if (mounted) {
        // Bei Passwort-Reset laden wir zur Sicherheit neu,
        // da sich ggf. Audit-Daten ändern könnten,
        // aber wir könnten es auch lassen, wenn nur das Passwort betroffen ist.
        // Für jetzt lassen wir es beim Alten oder optimieren es auch weg.
        // _loadUsers();
      }

      return temporaryPassword;
    } catch (error) {
      if (mounted) {
        AdminErrorHandler.showErrorDialog(
          context,
          error,
          title: 'Passwort-Reset fehlgeschlagen',
          showRetry: false,
        );
      }
      return '';
    }
  }

  /// Aktiviert/Deaktiviert einen Benutzer
  Future<void> _toggleUserActivation(AdminUser user) async {
    try {
      final request = UpdateUserRequest(isActivated: !user.isActivated);

      await RetryMechanism.executeWithRetry(
        () => _adminService.updateUser(user.id, request),
        maxRetries: 2,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  '${user.fullName} wurde ${!user.isActivated ? 'aktiviert' : 'deaktiviert'}',
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Aktualisiere Benutzer lokal statt neu zu laden
        _updateLocalUser(user.copyWith(isActivated: !user.isActivated));
      }
    } catch (error) {
      if (mounted) {
        AdminErrorHandler.showErrorDialog(
          context,
          error,
          title: 'Benutzer-Update fehlgeschlagen',
          showRetry: false,
        );
      }
    }
  }

  /// Zeigt Dialog zum Bearbeiten eines Benutzers
  void _showEditUserDialog(AdminUser user) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return _EditUserDialog(user: user, onUpdateUser: _performUserUpdate);
      },
    );
  }

  /// Führt die Benutzer-Aktualisierung durch
  Future<void> _performUserUpdate(
    AdminUser user,
    UpdateUserRequest request,
  ) async {
    try {
      await RetryMechanism.executeWithRetry(
        () => _adminService.updateUser(user.id, request),
        maxRetries: 2,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text('${user.fullName} wurde erfolgreich aktualisiert'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Aktualisiere Benutzer lokal basierend auf dem Request
        // Da AdminUser immutable ist, nutzen wir copyWith
        final updatedUser = user.copyWith(
          firstName: request.firstName,
          lastName: request.lastName,
          role: request.role,
          isActivated: request.isActivated,
        );
        _updateLocalUser(updatedUser);
      }
    } catch (error) {
      if (mounted) {
        AdminErrorHandler.showErrorDialog(
          context,
          error,
          title: 'Benutzer-Update fehlgeschlagen',
          showRetry: false,
        );
      }
    }
  }

  /// Zeigt Bestätigungsdialog für Benutzer-Löschung
  void _showDeleteConfirmationDialog(AdminUser user) {
    showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.warning, color: Colors.red),
              const SizedBox(width: 8),
              const Text('Benutzer löschen'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Möchten Sie den Benutzer "${user.fullName}" wirklich löschen?',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Der Benutzer wird deaktiviert und kann sich nicht mehr anmelden. Die Daten bleiben für Audit-Zwecke erhalten.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Abbrechen'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Löschen'),
            ),
          ],
        );
      },
    ).then((confirmed) {
      if (confirmed == true) {
        _handleDeleteUser(user);
      }
    });
  }

  /// Führt die Benutzer-Löschung durch
  Future<void> _handleDeleteUser(AdminUser user) async {
    try {
      await RetryMechanism.executeWithRetry(
        () => _adminService.deleteUser(user.id),
        maxRetries: 2,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text('${user.fullName} wurde erfolgreich gelöscht'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Entferne Benutzer lokal
        _removeLocalUser(user.id);
      }
    } catch (error) {
      if (mounted) {
        AdminErrorHandler.showErrorDialog(
          context,
          error,
          title: 'Benutzer-Löschung fehlgeschlagen',
          showRetry: true,
          onRetry: () => _handleDeleteUser(user),
        );
      }
    }
  }
}

/// Dialog für die Bearbeitung von Benutzerdaten
class _EditUserDialog extends StatefulWidget {
  final AdminUser user;
  final Future<void> Function(AdminUser user, UpdateUserRequest request)
  onUpdateUser;

  const _EditUserDialog({required this.user, required this.onUpdateUser});

  @override
  State<_EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends State<_EditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _vornameController;
  late final TextEditingController _nachnameController;
  late final TextEditingController _emailController;

  late String _selectedRole;
  late bool _isActivated;
  bool _isLoading = false;
  String? _errorMessage;

  final List<String> _availableRoles = ['user', 'admin'];

  @override
  void initState() {
    super.initState();
    _vornameController = TextEditingController(text: widget.user.firstName);
    _nachnameController = TextEditingController(text: widget.user.lastName);
    _emailController = TextEditingController(
      text:
          '${widget.user.firstName.toLowerCase()}.${widget.user.lastName.toLowerCase()}@example.com',
    );
    _selectedRole = widget.user.role;
    _isActivated = widget.user.isActivated;
  }

  @override
  void dispose() {
    _vornameController.dispose();
    _nachnameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.edit, color: Colors.blue),
          const SizedBox(width: 8),
          Text('${widget.user.fullName} bearbeiten'),
        ],
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.85,
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error, color: Colors.red.shade700, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              TextFormField(
                controller: _vornameController,
                decoration: const InputDecoration(
                  labelText: 'Vorname',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                enabled: !_isLoading,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vorname ist erforderlich';
                  }
                  return null;
                },
                onChanged: (_) => _clearError(),
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _nachnameController,
                decoration: const InputDecoration(
                  labelText: 'Nachname',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                enabled: !_isLoading,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nachname ist erforderlich';
                  }
                  return null;
                },
                onChanged: (_) => _clearError(),
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'E-Mail',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                enabled: !_isLoading,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'E-Mail ist erforderlich';
                  }
                  final emailRegex = RegExp(
                    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                  );
                  if (!emailRegex.hasMatch(value.trim())) {
                    return 'Ungültige E-Mail-Adresse';
                  }
                  return null;
                },
                onChanged: (_) => _clearError(),
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Rolle',
                  prefixIcon: Icon(Icons.admin_panel_settings),
                  border: OutlineInputBorder(),
                ),
                items: _availableRoles.map((String role) {
                  return DropdownMenuItem<String>(
                    value: role,
                    child: Row(
                      children: [
                        Icon(
                          role == 'admin'
                              ? Icons.admin_panel_settings
                              : Icons.person,
                          size: 20,
                          color: role == 'admin' ? Colors.blue : Colors.green,
                        ),
                        const SizedBox(width: 8),
                        Text(role == 'admin' ? 'Administrator' : 'Benutzer'),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: _isLoading
                    ? null
                    : (String? newValue) {
                        setState(() {
                          _selectedRole = newValue ?? 'user';
                        });
                        _clearError();
                      },
              ),

              const SizedBox(height: 16),

              SwitchListTile(
                title: const Text('Benutzer aktiviert'),
                subtitle: Text(
                  _isActivated
                      ? 'Benutzer kann sich anmelden'
                      : 'Benutzer ist deaktiviert',
                ),
                value: _isActivated,
                onChanged: _isLoading
                    ? null
                    : (bool value) {
                        setState(() {
                          _isActivated = value;
                        });
                        _clearError();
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
          onPressed: _isLoading ? null : _handleUpdateUser,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Speichern'),
        ),
      ],
    );
  }

  void _clearError() {
    if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }
  }

  Future<void> _handleUpdateUser() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final request = UpdateUserRequest(
        firstName: _vornameController.text.trim() != widget.user.firstName
            ? _vornameController.text.trim()
            : null,
        lastName: _nachnameController.text.trim() != widget.user.lastName
            ? _nachnameController.text.trim()
            : null,
        email: _emailController.text.trim(),
        role: _selectedRole != widget.user.role ? _selectedRole : null,
        isActivated: _isActivated != widget.user.isActivated
            ? _isActivated
            : null,
      );

      if (!request.hasUpdates()) {
        setState(() {
          _errorMessage = 'Keine Änderungen vorgenommen';
          _isLoading = false;
        });
        return;
      }

      await widget.onUpdateUser(widget.user, request);

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Fehler bei der Aktualisierung: $e';
          _isLoading = false;
        });
      }
    }
  }
}
