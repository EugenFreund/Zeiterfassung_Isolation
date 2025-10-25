import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_state_notifier.dart';
import '../models/login_request.dart';
import '../models/verify_user_request.dart';
import '../services/auth_service.dart';
import '../utils/error_handler.dart';
import '../utils/loading_state_manager.dart';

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

class _SmartLoginScreenState extends State<SmartLoginScreen>
    with LoadingStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _passwordController = TextEditingController();

  // Login-Zustand
  LoginStep _currentStep = LoginStep.enterNames;
  String? _errorMessage;
  String? _infoMessage;
  bool _needsInitialSetup = false;

  // Loading-Operation-IDs
  static const String _checkUserOperation = 'check_user';
  static const String _authenticateOperation = 'authenticate';

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Reagiert auf Änderungen im AuthState und behandelt JWT-basierte Responses
  void _handleAuthStateChange(AuthStateNotifier authNotifier) {
    final state = authNotifier.state;

    // Behandle JWT-basierte Authentifizierung
    if (state.error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _errorMessage = _mapAuthErrorToUserMessage(state.error!);
          });
          clearAllLoadingStates();
        }
      });
    }
  }

  /// Mappt AuthException zu benutzerfreundlicher Nachricht
  String _mapAuthErrorToUserMessage(String error) {
    if (error.contains('401') || error.contains('Unauthorized')) {
      return 'Anmeldedaten sind ungültig. Bitte überprüfen Sie Ihre Eingaben.';
    } else if (error.contains('403') || error.contains('Forbidden')) {
      return 'Sie haben keine Berechtigung für diese Aktion.';
    } else if (error.contains('404') || error.contains('Not Found')) {
      return 'Benutzer wurde nicht gefunden. Bitte überprüfen Sie Ihre Eingaben.';
    } else if (error.contains('500') || error.contains('Server Error')) {
      return 'Ein Server-Fehler ist aufgetreten. Bitte versuchen Sie es später erneut.';
    } else if (error.contains('Network') || error.contains('Connection')) {
      return 'Netzwerkfehler. Bitte überprüfen Sie Ihre Internetverbindung.';
    } else if (error.contains('Timeout')) {
      return 'Die Anfrage ist abgelaufen. Bitte versuchen Sie es erneut.';
    }
    return error;
  }

  /// Schritt 1: Überprüfe ob Benutzer existiert (vereinfacht für JWT-basierte API)
  Future<void> _checkUser() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    await executeWithLoading(
      _checkUserOperation,
      () async {
        setState(() {
          _errorMessage = null;
        });

        // Für JWT-basierte API gehen wir direkt zum Passwort-Schritt
        // Die Benutzer-Validierung erfolgt beim tatsächlichen Login
        setState(() {
          _needsInitialSetup = false; // Standardmäßig regulärer Login
          _currentStep = LoginStep.enterPassword;
          _infoMessage = 'Bitte geben Sie Ihr Passwort ein';
        });
      },
      loadingMessage: 'Überprüfe Benutzer...',
      onError: (error) {
        setState(() {
          _errorMessage = _mapAuthErrorToUserMessage(error.toString());
        });
      },
    );
  }

  /// Schritt 2: JWT-basierte Authentifizierung
  Future<void> _authenticate() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    await executeWithLoading(
      _authenticateOperation,
      () async {
        setState(() {
          _errorMessage = null;
        });

        final authService = context.read<AuthService>();
        final authNotifier = context.read<AuthStateNotifier>();

        try {
          if (_needsInitialSetup) {
            // Initial-Setup mit temporärem Passwort über /api/v1/auth/verify
            final verifyRequest = VerifyUserRequest(
              firstName: _firstNameController.text.trim(),
              lastName: _lastNameController.text.trim(),
              initialPassword: _passwordController.text,
            );

            final verifyResponse = await authService.verifyUser(
              verifyRequest.firstName,
              verifyRequest.lastName,
              verifyRequest.initialPassword,
            );

            if (verifyResponse.isSuccessful) {
              // Nach erfolgreicher Verifizierung zum Passwort-Setup weiterleiten
              await authNotifier.verifyUser(
                _firstNameController.text.trim(),
                _lastNameController.text.trim(),
                _passwordController.text,
              );
            }
          } else {
            // Regulärer JWT-basierter Login über /api/v1/auth/login
            final loginRequest = LoginRequest(
              firstName: _firstNameController.text.trim(),
              lastName: _lastNameController.text.trim(),
              password: _passwordController.text,
            );

            final loginResponse = await authService.loginUser(
              loginRequest.firstName,
              loginRequest.lastName,
              loginRequest.password,
            );

            if (loginResponse.success) {
              // JWT-Token wurde bereits im AuthService gespeichert
              // AuthStateNotifier über erfolgreichen Login informieren
              await authNotifier.loginUser(
                _firstNameController.text.trim(),
                _lastNameController.text.trim(),
                _passwordController.text,
              );
            }
          }
        } catch (e) {
          // Prüfe ob es sich um einen Verifizierungsfehler handelt
          if (e.toString().contains('temporäres Passwort') ||
              e.toString().contains('Initial-Passwort') ||
              e.toString().contains('verify')) {
            setState(() {
              _needsInitialSetup = true;
              _infoMessage =
                  'Bitte verwenden Sie Ihr temporäres Passwort für die Erstanmeldung';
            });
          }
          rethrow;
        }
      },
      loadingMessage: _needsInitialSetup
          ? 'Verifiziere Benutzer...'
          : 'Melde an...',
      onError: (error) {
        setState(() {
          _errorMessage = _mapAuthErrorToUserMessage(error.toString());
        });
      },
    );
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
            final isCheckingUser = isLoading(_checkUserOperation);
            final isAuthenticating = isLoading(_authenticateOperation);
            final isAnyLoading =
                isAuthLoading || isCheckingUser || isAuthenticating;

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
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _currentStep == LoginStep.enterNames
                          ? 'Bitte geben Sie Ihre Daten ein'
                          : _infoMessage ?? '',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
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
                      enabled:
                          !isAnyLoading && _currentStep == LoginStep.enterNames,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Bitte geben Sie Ihren Vornamen ein';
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
                      enabled:
                          !isAnyLoading && _currentStep == LoginStep.enterNames,
                      onFieldSubmitted: (_) {
                        if (_currentStep == LoginStep.enterNames &&
                            !isAnyLoading) {
                          _checkUser();
                        }
                      },
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Bitte geben Sie Ihren Nachnamen ein';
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
                          labelText: _needsInitialSetup
                              ? 'Temporäres Passwort'
                              : 'Passwort',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.lock),
                          helperText: _needsInitialSetup
                              ? 'Das temporäre Passwort erhalten Sie von Ihrem Administrator'
                              : 'Geben Sie Ihr Passwort ein',
                          suffixIcon: _needsInitialSetup
                              ? IconButton(
                                  icon: const Icon(Icons.help_outline),
                                  onPressed: () =>
                                      _showInitialPasswordHelp(context),
                                )
                              : null,
                        ),
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        enabled: !isAnyLoading,
                        onFieldSubmitted: (_) {
                          if (!isAnyLoading) {
                            _authenticate();
                          }
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return _needsInitialSetup
                                ? 'Bitte geben Sie Ihr temporäres Passwort ein'
                                : 'Bitte geben Sie Ihr Passwort ein';
                          }
                          if (value.length < 3) {
                            return 'Das Passwort ist zu kurz';
                          }
                          return null;
                        },
                      ),

                      // Umschalten zwischen Initial-Setup und regulärem Login
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton(
                            onPressed: isAnyLoading
                                ? null
                                : () {
                                    setState(() {
                                      _needsInitialSetup = !_needsInitialSetup;
                                      _passwordController.clear();
                                      _errorMessage = null;
                                      _infoMessage = _needsInitialSetup
                                          ? 'Verwenden Sie Ihr temporäres Passwort für die Erstanmeldung'
                                          : 'Verwenden Sie Ihr reguläres Passwort';
                                    });
                                  },
                            child: Text(
                              _needsInitialSetup
                                  ? 'Ich habe bereits ein Passwort'
                                  : 'Ich habe ein temporäres Passwort',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Erweiterte Fehlermeldung mit besserer Darstellung
                    if (_errorMessage != null || state.error != null) ...[
                      AdminErrorHandler.buildErrorWidget(
                        _errorMessage ?? state.error!,
                        onRetry: () {
                          setState(() {
                            _errorMessage = null;
                          });
                          clearAllLoadingStates();
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Loading-Indikator mit spezifischen Nachrichten
                    if (isAnyLoading) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue[300]!),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                isCheckingUser
                                    ? 'Überprüfe Benutzer...'
                                    : isAuthenticating
                                    ? (_needsInitialSetup
                                          ? 'Verifiziere mit temporärem Passwort...'
                                          : 'Melde an...')
                                    : 'Lädt...',
                                style: TextStyle(color: Colors.blue[700]),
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
                        // Zurück-Button (nur bei Passwort-Eingabe)
                        if (_currentStep == LoginStep.enterPassword) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: !isAnyLoading ? _goBack : null,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                              ),
                              child: const Text('Zurück'),
                            ),
                          ),
                          const SizedBox(width: 16),
                        ],

                        // Haupt-Button
                        Expanded(
                          flex: _currentStep == LoginStep.enterPassword ? 2 : 1,
                          child: ElevatedButton(
                            onPressed: !isAnyLoading
                                ? (_currentStep == LoginStep.enterNames
                                      ? _checkUser
                                      : _authenticate)
                                : null,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            child: Text(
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

  /// Zeigt Hilfe für Initial-Passwort
  void _showInitialPasswordHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.help, color: Colors.blue),
            SizedBox(width: 8),
            Text('Temporäres Passwort'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Das temporäre Passwort erhalten Sie von Ihrem Administrator oder Vorgesetzten.',
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 12),
            Text(
              'Nach der ersten Anmeldung werden Sie aufgefordert, ein neues, sicheres Passwort zu erstellen.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Verstanden'),
          ),
        ],
      ),
    );
  }
}

enum LoginStep { enterNames, enterPassword }
