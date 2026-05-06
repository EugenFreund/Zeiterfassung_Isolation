import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_state_notifier.dart';
import '../utils/password_validator.dart';
import '../utils/error_handler.dart';
import '../utils/loading_state_manager.dart';

/// Bildschirm zum Setzen eines neuen Passworts
///
/// Zeigt Eingabefelder für Passwort und Bestätigung mit
/// Echtzeit-Validierung über eine Checkliste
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
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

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
      _isFormValid = isValid;
      // Fehler löschen sobald der User tippt
      if (_errorMessage != null) {
        _errorMessage = null;
      }
    });
  }

  /// Passwort-Setup delegiert an AuthStateNotifier
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final authNotifier = context.read<AuthStateNotifier>();

    setState(() {
      _errorMessage = null;
    });

    try {
      await authNotifier.setupPassword(_newPasswordController.text);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = _mapPasswordSetupError(e.toString());
        });
      }
    }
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

  Widget _buildRequirementItem(String text, bool isMet) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle : Icons.cancel,
            color: isMet ? Colors.green : Colors.grey[400],
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: isMet ? Colors.green[700] : Colors.grey[600],
              decoration: isMet ? TextDecoration.lineThrough : null,
            ),
          ),
        ],
      ),
    );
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
            final isAnyLoading = state.isLoading;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),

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
                          const SizedBox(height: 12),
                          _buildRequirementItem(
                            'Mindestens 8 Zeichen',
                            PasswordValidator.hasMinLength(
                              _newPasswordController.text,
                            ),
                          ),
                          _buildRequirementItem(
                            'Groß- und Kleinbuchstaben',
                            PasswordValidator.hasMixedCase(
                              _newPasswordController.text,
                            ),
                          ),
                          _buildRequirementItem(
                            'Mindestens eine Zahl',
                            PasswordValidator.hasNumbers(
                              _newPasswordController.text,
                            ),
                          ),
                          _buildRequirementItem(
                            'Mindestens ein Sonderzeichen',
                            PasswordValidator.hasSpecialCharacters(
                              _newPasswordController.text,
                            ),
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
                        showIcon: false,
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Loading-Indikator
                    if (isAnyLoading) ...[
                      const Center(child: CircularProgressIndicator()),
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
