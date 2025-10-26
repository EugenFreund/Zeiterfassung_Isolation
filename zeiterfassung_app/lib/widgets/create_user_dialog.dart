import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/create_user_request.dart';
import '../models/create_user_response.dart';

/// Dialog für die Erstellung neuer Benutzer
/// 
/// Zeigt ein Formular mit Vorname, Nachname und Rolle
/// Validiert Eingaben und ruft Callback bei Erstellung auf
class CreateUserDialog extends StatefulWidget {
  /// Callback-Funktion die bei Benutzer-Erstellung aufgerufen wird
  final Future<CreateUserResponse> Function(CreateUserRequest request) onCreateUser;

  const CreateUserDialog({
    super.key,
    required this.onCreateUser,
  });

  @override
  State<CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<CreateUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  
  String _selectedRole = 'user';
  bool _isLoading = false;
  String? _errorMessage;

  final List<String> _availableRoles = ['user', 'admin'];

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.person_add, color: Colors.blue),
          SizedBox(width: 8),
          Text('Neuen Benutzer anlegen'),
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
              
              // Vorname Feld
              TextFormField(
                controller: _firstNameController,
                decoration: const InputDecoration(
                  labelText: 'Vorname *',
                  hintText: 'Geben Sie den Vornamen ein',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                enabled: !_isLoading,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vorname ist erforderlich';
                  }
                  if (value.trim().length < 2) {
                    return 'Vorname muss mindestens 2 Zeichen lang sein';
                  }
                  if (value.trim().length > 50) {
                    return 'Vorname darf maximal 50 Zeichen lang sein';
                  }
                  return null;
                },
                onChanged: (_) => _clearError(),
              ),
              
              const SizedBox(height: 16),
              
              // Nachname Feld
              TextFormField(
                controller: _lastNameController,
                decoration: const InputDecoration(
                  labelText: 'Nachname *',
                  hintText: 'Geben Sie den Nachnamen ein',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                enabled: !_isLoading,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nachname ist erforderlich';
                  }
                  if (value.trim().length < 2) {
                    return 'Nachname muss mindestens 2 Zeichen lang sein';
                  }
                  if (value.trim().length > 50) {
                    return 'Nachname darf maximal 50 Zeichen lang sein';
                  }
                  return null;
                },
                onChanged: (_) => _clearError(),
              ),
              
              const SizedBox(height: 16),
              
              // Rolle Dropdown
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Rolle *',
                  prefixIcon: Icon(Icons.admin_panel_settings),
                  border: OutlineInputBorder(),
                ),
                items: _availableRoles.map((String role) {
                  return DropdownMenuItem<String>(
                    value: role,
                    child: Row(
                      children: [
                        Icon(
                          role == 'admin' ? Icons.admin_panel_settings : Icons.person,
                          size: 20,
                          color: role == 'admin' ? Colors.blue : Colors.green,
                        ),
                        const SizedBox(width: 8),
                        Text(_getRoleDisplayName(role)),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: _isLoading ? null : (String? newValue) {
                  setState(() {
                    _selectedRole = newValue ?? 'user';
                  });
                  _clearError();
                },
                validator: (value) {
                  if (value == null || !_availableRoles.contains(value)) {
                    return 'Bitte wählen Sie eine gültige Rolle';
                  }
                  return null;
                },
              ),
              
              const SizedBox(height: 8),
              
              // Hinweistext
              Text(
                '* Pflichtfelder',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              
              if (_selectedRole == 'admin') ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning, color: Colors.orange.shade700, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Admin-Benutzer haben erweiterte Berechtigungen',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        // Abbrechen Button
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        
        // Anlegen Button
        ElevatedButton(
          onPressed: _isLoading ? null : _handleCreateUser,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Anlegen'),
        ),
      ],
    );
  }

  /// Gibt den Anzeigenamen für eine Rolle zurück
  String _getRoleDisplayName(String role) {
    switch (role) {
      case 'admin':
        return 'Administrator';
      case 'user':
        return 'Benutzer';
      default:
        return role;
    }
  }

  /// Löscht die aktuelle Fehlermeldung
  void _clearError() {
    if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }
  }

  /// Behandelt die Benutzer-Erstellung
  Future<void> _handleCreateUser() async {
    // Validiere Formular
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Erstelle Request-Objekt
      // TODO: AdminId sollte vom aktuellen Benutzer kommen
      final request = CreateUserRequest(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        role: _selectedRole,
        adminId: 'current-admin-id', // Placeholder
      );

      // Rufe Callback-Funktion auf
      final response = await widget.onCreateUser(request);

      if (mounted) {
        if (response.success && response.isValidSuccess()) {
          // Erfolg - zeige Bestätigungsdialog mit Anmeldedaten
          _showSuccessDialog(response);
        } else {
          // Fehler von der API
          setState(() {
            _errorMessage = response.getErrorMessage();
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Fehler bei der Benutzer-Erstellung: $e';
          _isLoading = false;
        });
      }
    }
  }

  /// Zeigt Erfolgsdialog mit Anmeldedaten
  void _showSuccessDialog(CreateUserResponse response) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text('Benutzer erfolgreich angelegt'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Der Benutzer ${_firstNameController.text.trim()} ${_lastNameController.text.trim()} wurde erfolgreich angelegt.',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Anmeldedaten:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.person, size: 16),
                        const SizedBox(width: 8),
                        const Text('Benutzer-ID: '),
                        Expanded(
                          child: SelectableText(
                            response.userId ?? '',
                            style: const TextStyle(fontFamily: 'monospace'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.lock, size: 16),
                        const SizedBox(width: 8),
                        const Text('Temporäres Passwort: '),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: SelectableText(
                              response.temporaryPassword ?? '',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info, color: Colors.orange.shade700, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Der Benutzer muss sich beim ersten Login mit diesen Daten anmelden und ein neues Passwort setzen.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                // Kopiere temporäres Passwort in Zwischenablage
                if (response.temporaryPassword != null) {
                  await Clipboard.setData(ClipboardData(text: response.temporaryPassword!));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Temporäres Passwort in Zwischenablage kopiert'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                }
              },
              child: const Text('Passwort kopieren'),
            ),
            ElevatedButton(
              onPressed: () {
                // Schließe beide Dialoge
                Navigator.of(context).pop(); // Erfolgsdialog
                Navigator.of(context).pop(); // CreateUserDialog
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}