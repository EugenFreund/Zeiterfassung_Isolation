import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_state_notifier.dart';
import '../models/user_check_request.dart';
import '../services/auth_service.dart';

/// Intelligenter Login-Bildschirm
/// 
/// Führt den Benutzer durch einen dreistufigen Login-Prozess:
/// 1. Eingabe von Vor- und Nachname
/// 2. Überprüfung ob Benutzer existiert und aktiviert ist
/// 3. Entsprechende Eingabe (Initial-Passwort oder reguläres Passwort)
class SmartLoginScreen extends StatefulWidget {
  const SmartLoginScreen({super.key});

  @override
  State<SmartLoginScreen> createState() => _SmartLoginScreenState();
}

class _SmartLoginScreenState extends State<SmartLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _passwordController = TextEditingController();

  // Login-Zustand
  LoginStep _currentStep = LoginStep.enterNames;
  bool _isLoading = false;
  String? _errorMessage;
  String? _infoMessage;
  bool _needsInitialSetup = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Reagiert auf Änderungen im AuthState und setzt Loading-State zurück bei Fehlern
  void _handleAuthStateChange(AuthStateNotifier authNotifier) {
    final state = authNotifier.state;
    
    // Wenn ein Fehler aufgetreten ist und wir noch im Loading-State sind
    if (state.error != null && _isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      });
    }
  }

  /// Schritt 1: Überprüfe ob Benutzer existiert
  Future<void> _checkUser() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authService = context.read<AuthService>();
      final request = UserCheckRequest(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
      );

      final response = await authService.checkUser(request);

      if (!response.success) {
        setState(() {
          _errorMessage = response.message;
          _isLoading = false;
        });
        return;
      }

      if (!response.userExists) {
        setState(() {
          _errorMessage = response.message;
          _isLoading = false;
        });
        return;
      }

      // Benutzer existiert - prüfe Aktivierungsstatus
      if (response.needsInitialSetup == true) {
        setState(() {
          _needsInitialSetup = true;
          _currentStep = LoginStep.enterPassword;
          _infoMessage = response.message;
          _isLoading = false;
        });
      } else if (response.needsLogin == true) {
        setState(() {
          _needsInitialSetup = false;
          _currentStep = LoginStep.enterPassword;
          _infoMessage = response.message;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  /// Schritt 2: Login oder Initial-Setup
  Future<void> _authenticate() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authNotifier = context.read<AuthStateNotifier>();

      if (_needsInitialSetup) {
        // Initial-Setup mit Initial-Passwort
        await authNotifier.verifyUser(
          _firstNameController.text.trim(),
          _lastNameController.text.trim(),
          _passwordController.text,
        );
      } else {
        // Regulärer Login mit normalem Passwort
        await authNotifier.loginUser(
          _firstNameController.text.trim(),
          _lastNameController.text.trim(),
          _passwordController.text,
        );
      }
      
      // Erfolg - Loading-State wird durch AuthStateNotifier verwaltet
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  /// Zurück zum ersten Schritt
  void _goBack() {
    setState(() {
      _currentStep = LoginStep.enterNames;
      _passwordController.clear();
      _errorMessage = null;
      _infoMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<AuthStateNotifier>(
          builder: (context, authNotifier, _) {
            final state = authNotifier.state;
            final isAuthLoading = state.isLoading;
            
            // Handle auth state changes
            _handleAuthStateChange(authNotifier);

            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Titel
                    Text(
                      _currentStep == LoginStep.enterNames 
                          ? 'Willkommen' 
                          : _needsInitialSetup 
                              ? 'Erstanmeldung' 
                              : 'Anmeldung',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _currentStep == LoginStep.enterNames
                          ? 'Bitte gib deine Daten ein'
                          : _infoMessage ?? '',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 48),

                    // Vorname (immer sichtbar)
                    TextFormField(
                      controller: _firstNameController,
                      decoration: const InputDecoration(
                        labelText: 'Vorname',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person),
                      ),
                      textInputAction: TextInputAction.next,
                      enabled: !_isLoading && !isAuthLoading && _currentStep == LoginStep.enterNames,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Bitte gib deinen Vornamen ein';
                        }
                        if (value.trim().length < 2) {
                          return 'Der Vorname muss mindestens 2 Zeichen lang sein';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Nachname (immer sichtbar)
                    TextFormField(
                      controller: _lastNameController,
                      decoration: const InputDecoration(
                        labelText: 'Nachname',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      textInputAction: _currentStep == LoginStep.enterNames 
                          ? TextInputAction.done 
                          : TextInputAction.next,
                      enabled: !_isLoading && !isAuthLoading && _currentStep == LoginStep.enterNames,
                      onFieldSubmitted: (_) {
                        if (_currentStep == LoginStep.enterNames && !_isLoading) {
                          _checkUser();
                        }
                      },
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Bitte gib deinen Nachnamen ein';
                        }
                        if (value.trim().length < 2) {
                          return 'Der Nachname muss mindestens 2 Zeichen lang sein';
                        }
                        return null;
                      },
                    ),

                    // Passwort-Feld (nur im zweiten Schritt)
                    if (_currentStep == LoginStep.enterPassword) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        decoration: InputDecoration(
                          labelText: _needsInitialSetup ? 'Initial-Passwort' : 'Passwort',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.lock),
                          helperText: _needsInitialSetup 
                              ? 'Das Initial-Passwort erhalten Sie von Ihrem Vorgesetzten'
                              : null,
                        ),
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        enabled: !_isLoading && !isAuthLoading,
                        onFieldSubmitted: (_) {
                          if (!_isLoading && !isAuthLoading) {
                            _authenticate();
                          }
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return _needsInitialSetup 
                                ? 'Bitte gib dein Initial-Passwort ein'
                                : 'Bitte gib dein Passwort ein';
                          }
                          return null;
                        },
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Fehlermeldung
                    if (_errorMessage != null || state.error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red[300]!),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red[700]),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _errorMessage ?? state.error!,
                                style: TextStyle(color: Colors.red[700]),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Buttons
                    Row(
                      children: [
                        // Zurück-Button (nur bei regulärem Login, nicht bei Initial-Setup)
                        if (_currentStep == LoginStep.enterPassword && !_needsInitialSetup) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: (!_isLoading && !isAuthLoading) ? _goBack : null,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              child: const Text('Zurück'),
                            ),
                          ),
                          const SizedBox(width: 16),
                        ],

                        // Haupt-Button
                        Expanded(
                          flex: (_currentStep == LoginStep.enterPassword && !_needsInitialSetup) ? 2 : 1,
                          child: ElevatedButton(
                            onPressed: (!_isLoading && !isAuthLoading) 
                                ? (_currentStep == LoginStep.enterNames ? _checkUser : _authenticate)
                                : null,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            child: (_isLoading || isAuthLoading)
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : Text(
                                    _currentStep == LoginStep.enterNames 
                                        ? 'Weiter' 
                                        : _needsInitialSetup 
                                            ? 'Verifizieren' 
                                            : 'Anmelden',
                                    style: const TextStyle(fontSize: 16),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

enum LoginStep {
  enterNames,
  enterPassword,
}