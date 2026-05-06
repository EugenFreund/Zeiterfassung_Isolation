import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_state_notifier.dart';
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
  final _firstNameFocusNode = FocusNode();
  final _lastNameFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  // Login-Zustand
  String? _errorMessage;

  // Loading-Operation-IDs
  static const String _authenticateOperation = 'authenticate';

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _passwordController.dispose();
    _firstNameFocusNode.dispose();
    _lastNameFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  /// Reagiert auf Änderungen im AuthState und behandelt JWT-basierte Responses
  void _handleAuthStateChange(AuthStateNotifier authNotifier) {
    final state = authNotifier.state;

    // Behandle JWT-basierte Authentifizierung
    if (state.error != null) {
      final error = state.error!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _errorMessage = _mapAuthErrorToUserMessage(error);
            _passwordController.clear(); // Passwort bei Fehler einmalig leeren
          });
          clearAllLoadingStates();
          // Fokus zurück auf das Passwortfeld setzen
          _passwordFocusNode.requestFocus();
          // Fehler im Provider löschen, damit er nicht bei jedem Rebuild erneut triggert
          authNotifier.clearError();
        }
      });
    }
  }

  /// Mappt AuthException zu benutzerfreundlicher Nachricht
  String _mapAuthErrorToUserMessage(String error) {
    // Wenn es sich um einen 401 (Unauthorized) oder 400 (Bad Request) handelt,
    // zeigen wir eine einheitliche Meldung für falsche Passwörter/Daten.
    if (error.contains('401') ||
        error.contains('400') ||
        error.contains('Unauthorized') ||
        error.contains('Bad Request')) {
      return 'Benutzername oder Passwort ist nicht korrekt.';
    } else if (error.contains('403') ||
        error.contains('Forbidden') ||
        error.contains('deaktiviert')) {
      return 'Dieses Benutzerkonto ist deaktiviert. Bitte kontaktieren Sie Ihren Administrator.';
    } else if (error.contains('404') || error.contains('Not Found')) {
      return 'Benutzer wurde nicht gefunden. Bitte überprüfen Sie Ihre Eingaben.';
    } else if (error.contains('Network') || error.contains('Connection')) {
      return 'Netzwerkfehler. Bitte überprüfen Sie Ihre Internetverbindung.';
    } else if (error.contains('Server Error')) {
      return 'Server-Fehler. Bitte versuchen Sie es später erneut.';
    }
    return error;
  }

  /// JWT-basierte Authentifizierung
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

        final authNotifier = context.read<AuthStateNotifier>();

        try {
          await authNotifier.loginUser(
            _firstNameController.text.trim(),
            _lastNameController.text.trim(),
            _passwordController.text,
          );
        } catch (e) {
          rethrow;
        }
      },
      loadingMessage: 'Melde an...',
      onError: (error) {
        setState(() {
          _errorMessage = _mapAuthErrorToUserMessage(error.toString());
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<AuthStateNotifier>(
          builder: (context, authNotifier, _) {
            final state = authNotifier.state;
            final isAuthLoading = state.isLoading;
            final isAuthenticating = isLoading(_authenticateOperation);
            final isAnyLoading = isAuthLoading || isAuthenticating;

            // Handle auth state changes
            _handleAuthStateChange(authNotifier);

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Titel
                      Text(
                        'Anmeldung',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Bitte geben Sie Ihre Daten ein',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),

                      // Vorname
                      TextFormField(
                        controller: _firstNameController,
                        focusNode: _firstNameFocusNode,
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'Vorname',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                        keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        enabled: !isAnyLoading,
                        onChanged: (_) {
                          if (_errorMessage != null) {
                            setState(() => _errorMessage = null);
                          }
                        },
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Bitte geben Sie Ihren Vornamen ein';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Nachname
                      TextFormField(
                        controller: _lastNameController,
                        focusNode: _lastNameFocusNode,
                        decoration: const InputDecoration(
                          labelText: 'Nachname',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        enabled: !isAnyLoading,
                        onChanged: (_) {
                          if (_errorMessage != null) {
                            setState(() => _errorMessage = null);
                          }
                        },
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Bitte geben Sie Ihren Nachnamen ein';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Passwort-Feld
                      TextFormField(
                        controller: _passwordController,
                        focusNode: _passwordFocusNode,
                        decoration: const InputDecoration(
                          labelText: 'Passwort',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.lock),
                        ),
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        enabled: !isAnyLoading,
                        onChanged: (_) {
                          if (_errorMessage != null) {
                            setState(() => _errorMessage = null);
                          }
                        },
                        onFieldSubmitted: (_) {
                          if (!isAnyLoading) {
                            _authenticate();
                          }
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Bitte geben Sie Ihr Passwort ein';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 24),

                      // Fehlermeldung
                      if (_errorMessage != null || state.error != null) ...[
                        AdminErrorHandler.buildErrorWidget(
                          _errorMessage ?? state.error!,
                          showIcon: false,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Loading-Indikator
                      if (isAnyLoading) ...[
                        const Center(child: CircularProgressIndicator()),
                        const SizedBox(height: 16),
                      ],

                      // Anmelden Button
                      ElevatedButton(
                        onPressed: !isAnyLoading ? _authenticate : null,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Anmelden',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
