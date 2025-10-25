import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_state_notifier.dart';
import '../services/auth_service.dart';
import '../models/set_password_request.dart';
import '../utils/password_validator.dart';
import '../utils/error_handler.dart';
import '../utils/loading_state_manager.dart';

/// Bildschirm zum Setzen eines neuen Passworts
///
/// Zeigt Eingabefelder für Passwort und Bestätigung mit
/// Echtzeit-Validierung und Stärke-Indikator
class PasswordSetupScreen extends StatefulWidget {
  const PasswordSetupScreen({super.key});

  @override
  State<PasswordSetupScreen> createState() => _PasswordSetupScreenState();
}

class _PasswordSetupScreenState extends State<PasswordSetupScreen>
    with LoadingStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isFormValid = false;
  ValidationResult? _validationResult;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  // Loading-Operation-ID
  static const String _setupPasswordOperation = 'setup_password';

  @override
  void initState() {
    super.initState();
    _newPasswordController.addListener(_validateForm);
    _confirmPasswordController.addListener(_validateForm);
  }

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _validateForm() {
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    // Validiere Passwort
    final result = PasswordValidator.validate(newPassword);
    final passwordsMatch =
        newPassword == confirmPassword && confirmPassword.isNotEmpty;
    final isValid = result.isValid && passwordsMatch;

    setState(() {
      _validationResult = result;
      _isFormValid = isValid;
    });
  }

  /// Passwort-Setup mit JWT-basierter ASP.NET API
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    await executeWithLoading(
      _setupPasswordOperation,
      () async {
        setState(() {
          _errorMessage = null;
        });

        final authService = context.read<AuthService>();
        final authNotifier = context.read<AuthStateNotifier>();
        final state = authNotifier.state;

        // Benutzer-ID aus dem aktuellen Auth-State holen
        final userId = state.pendingUserId;
        if (userId == null || userId.isEmpty) {
          throw Exception(
            'Benutzer-ID nicht verfügbar. Bitte melden Sie sich erneut an.',
          );
        }

        // Passwort-Setup über ASP.NET API
        final setPasswordRequest = SetPasswordRequest(
          userId: userId,
          newPassword: _newPasswordController.text,
          confirmPassword: _confirmPasswordController.text,
        );

        final setPasswordResponse = await authService.setPassword(
          setPasswordRequest.userId,
          setPasswordRequest.newPassword,
          setPasswordRequest.confirmPassword,
        );

        if (setPasswordResponse.isSuccessful) {
          // Nach erfolgreichem Passwort-Setup über AuthStateNotifier weiterleiten
          await authNotifier.setupPassword(_newPasswordController.text);
        } else {
          throw Exception(setPasswordResponse.displayMessage);
        }
      },
      loadingMessage: 'Passwort wird eingerichtet...',
      onError: (error) {
        setState(() {
          _errorMessage = _mapPasswordSetupError(error.toString());
        });
      },
    );
  }

  /// Mappt Passwort-Setup-Fehler zu benutzerfreundlichen Nachrichten
  String _mapPasswordSetupError(String error) {
    if (error.contains('400') || error.contains('validation')) {
      return 'Das Passwort erfüllt nicht die Sicherheitsanforderungen. Bitte wählen Sie ein stärkeres Passwort.';
    } else if (error.contains('401') || error.contains('Unauthorized')) {
      return 'Ihre Sitzung ist abgelaufen. Bitte melden Sie sich erneut an.';
    } else if (error.contains('404') || error.contains('Not Found')) {
      return 'Benutzer nicht gefunden. Bitte melden Sie sich erneut an.';
    } else if (error.contains('500') || error.contains('Server Error')) {
      return 'Ein Server-Fehler ist aufgetreten. Bitte versuchen Sie es später erneut.';
    } else if (error.contains('Network') || error.contains('Connection')) {
      return 'Netzwerkfehler. Bitte überprüfen Sie Ihre Internetverbindung.';
    } else if (error.contains('Passwort') &&
        error.contains('stimmen nicht überein')) {
      return 'Die Passwörter stimmen nicht überein. Bitte überprüfen Sie Ihre Eingaben.';
    }
    return error;
  }

  Color _getStrengthColor() {
    if (_validationResult == null || !_validationResult!.isValid) {
      return Colors.red;
    }

    switch (_validationResult!.strength) {
      case PasswordStrength.weak:
        return Colors.orange;
      case PasswordStrength.medium:
        return Colors.yellow[700]!;
      case PasswordStrength.strong:
        return Colors.green;
    }
  }

  String _getStrengthText() {
    if (_validationResult == null || !_validationResult!.isValid) {
      return 'Schwach';
    }

    switch (_validationResult!.strength) {
      case PasswordStrength.weak:
        return 'Schwach';
      case PasswordStrength.medium:
        return 'Mittel';
      case PasswordStrength.strong:
        return 'Stark';
    }
  }

  double _getStrengthValue() {
    if (_validationResult == null || !_validationResult!.isValid) {
      return 0.33;
    }

    switch (_validationResult!.strength) {
      case PasswordStrength.weak:
        return 0.33;
      case PasswordStrength.medium:
        return 0.66;
      case PasswordStrength.strong:
        return 1.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Passwort einrichten'),
        automaticallyImplyLeading: false, // Verhindert Zurück-Navigation
      ),
      body: SafeArea(
        child: Consumer<AuthStateNotifier>(
          builder: (context, authNotifier, _) {
            final state = authNotifier.state;
            final isAuthLoading = state.isLoading;
            final isSettingPassword = isLoading(_setupPasswordOperation);
            final isAnyLoading = isAuthLoading || isSettingPassword;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Begrüßung mit verbesserter Darstellung
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.security,
                            size: 48,
                            color: Colors.blue[700],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Hallo ${state.pendingFirstName ?? ""}!',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue[800],
                                ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Bitte wählen Sie ein sicheres Passwort für Ihren Account',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Colors.blue[700]),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Passwort-Anforderungen
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: Colors.grey[600],
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Passwort-Anforderungen:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[700],
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '• Mindestens 8 Zeichen\n'
                            '• Groß- und Kleinbuchstaben\n'
                            '• Mindestens eine Zahl\n'
                            '• Mindestens ein Sonderzeichen',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Neues Passwort
                    TextFormField(
                      controller: _newPasswordController,
                      decoration: InputDecoration(
                        labelText: 'Neues Passwort',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureNewPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureNewPassword = !_obscureNewPassword;
                            });
                          },
                        ),
                      ),
                      obscureText: _obscureNewPassword,
                      textInputAction: TextInputAction.next,
                      enabled: !isAnyLoading,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Bitte geben Sie ein Passwort ein';
                        }
                        final result = PasswordValidator.validate(value);
                        if (!result.isValid) {
                          return result.errors.first;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Passwortstärke-Indikator mit verbesserter Darstellung
                    if (_newPasswordController.text.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _getStrengthColor().withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _getStrengthColor().withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value: _getStrengthValue(),
                                    backgroundColor: Colors.grey[300],
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      _getStrengthColor(),
                                    ),
                                    minHeight: 8,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  _getStrengthText(),
                                  style: TextStyle(
                                    color: _getStrengthColor(),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              PasswordValidator.getStrengthFeedback(
                                _newPasswordController.text,
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: _getStrengthColor(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Passwort bestätigen
                    TextFormField(
                      controller: _confirmPasswordController,
                      decoration: InputDecoration(
                        labelText: 'Passwort bestätigen',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                            });
                          },
                        ),
                      ),
                      obscureText: _obscureConfirmPassword,
                      textInputAction: TextInputAction.done,
                      enabled: !isAnyLoading,
                      onFieldSubmitted: (_) {
                        if (_isFormValid && !isAnyLoading) {
                          _submit();
                        }
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Bitte bestätigen Sie Ihr Passwort';
                        }
                        if (value != _newPasswordController.text) {
                          return 'Die Passwörter stimmen nicht überein';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Erweiterte Fehlermeldung
                    if (_errorMessage != null || state.error != null) ...[
                      AdminErrorHandler.buildErrorWidget(
                        _errorMessage ?? state.error!,
                        onRetry: () {
                          setState(() {
                            _errorMessage = null;
                          });
                          clearError(_setupPasswordOperation);
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Loading-Indikator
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
                                isSettingPassword
                                    ? 'Passwort wird eingerichtet...'
                                    : 'Lädt...',
                                style: TextStyle(color: Colors.blue[700]),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Submit Button mit verbessertem Design
                    ElevatedButton(
                      onPressed: (_isFormValid && !isAnyLoading)
                          ? _submit
                          : null,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!isAnyLoading) ...[
                            const Icon(Icons.security),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            'Passwort einrichten',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Sicherheitshinweis
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.shield,
                            color: Colors.green[700],
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Ihr Passwort wird sicher verschlüsselt gespeichert.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.green[700],
                              ),
                            ),
                          ),
                        ],
                      ),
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
