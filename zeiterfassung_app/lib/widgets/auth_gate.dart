import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_state_notifier.dart';
import '../models/auth_state.dart';
import 'loading_screen.dart';
import 'smart_login_screen.dart';
import 'password_setup_screen.dart';
import 'main_screen.dart';
import 'session_expiry_handler.dart';

/// AuthGate: Routing-Logik basierend auf Auth-Status
///
/// Entscheidet welcher Screen angezeigt wird basierend auf dem aktuellen AuthStep
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthStateNotifier>(
      builder: (context, authNotifier, _) {
        final state = authNotifier.state;

        switch (state.currentStep) {
          case AuthStep.checkingProfile:
            return const LoadingScreen();

          case AuthStep.welcome:
          case AuthStep.verifying:
            return const SmartLoginScreen();

          case AuthStep.passwordSetup:
            return const PasswordSetupScreen();

          case AuthStep.authenticated:
            return const SessionExpiryHandler(
              child: MainScreen(),
            );
        }
      },
    );
  }
}
