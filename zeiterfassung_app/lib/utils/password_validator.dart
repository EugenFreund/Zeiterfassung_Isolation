/// Enum für Passwortstärke
enum PasswordStrength { weak, medium, strong }

/// Ergebnis der Passwort-Validierung
class ValidationResult {
  final bool isValid;
  final List<String> errors;
  final PasswordStrength strength;

  ValidationResult({
    required this.isValid,
    required this.errors,
    required this.strength,
  });

  /// Erstellt ein erfolgreiches Validierungsergebnis
  factory ValidationResult.success(PasswordStrength strength) {
    return ValidationResult(isValid: true, errors: [], strength: strength);
  }

  /// Erstellt ein fehlgeschlagenes Validierungsergebnis
  factory ValidationResult.failure(List<String> errors) {
    return ValidationResult(
      isValid: false,
      errors: errors,
      strength: PasswordStrength.weak,
    );
  }
}

/// Utility-Klasse für Passwort-Validierung
///
/// Validiert Passwortstärke nach folgenden Kriterien:
/// - Mindestens 8 Zeichen
/// - Groß- und Kleinbuchstaben
/// - Mindestens eine Zahl
class PasswordValidator {
  /// Validiert ein Passwort und gibt das Ergebnis zurück
  static ValidationResult validate(String password) {
    final errors = <String>[];

    if (!hasMinLength(password)) {
      errors.add('Das Passwort muss mindestens 8 Zeichen lang sein');
    }

    if (!hasMixedCase(password)) {
      errors.add('Das Passwort muss Groß- und Kleinbuchstaben enthalten');
    }

    if (!hasNumbers(password)) {
      errors.add('Das Passwort muss mindestens eine Zahl enthalten');
    }

    if (!hasSpecialCharacters(password)) {
      errors.add('Das Passwort muss mindestens ein Sonderzeichen enthalten');
    }

    if (errors.isNotEmpty) {
      return ValidationResult.failure(errors);
    }

    // Berechne Passwortstärke
    final strength = _calculateStrength(password);
    return ValidationResult.success(strength);
  }

  /// Prüft ob das Passwort mindestens 8 Zeichen lang ist
  static bool hasMinLength(String password) {
    return password.length >= 8;
  }

  /// Prüft ob das Passwort Groß- und Kleinbuchstaben enthält
  static bool hasMixedCase(String password) {
    final hasUpperCase = password.contains(RegExp(r'[A-Z]'));
    final hasLowerCase = password.contains(RegExp(r'[a-z]'));
    return hasUpperCase && hasLowerCase;
  }

  /// Prüft ob das Passwort mindestens eine Zahl enthält
  static bool hasNumbers(String password) {
    return password.contains(RegExp(r'[0-9]'));
  }

  /// Prüft ob das Passwort Sonderzeichen enthält
  static bool hasSpecialCharacters(String password) {
    return password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
  }

  /// Gibt Feedback zur Passwortstärke zurück
  static String getStrengthFeedback(String password) {
    final result = validate(password);

    if (!result.isValid) {
      return result.errors.join('\n');
    }

    switch (result.strength) {
      case PasswordStrength.weak:
        return 'Schwaches Passwort. Füge Sonderzeichen hinzu für mehr Sicherheit.';
      case PasswordStrength.medium:
        return 'Mittleres Passwort. Gut, aber könnte stärker sein.';
      case PasswordStrength.strong:
        return 'Starkes Passwort!';
    }
  }

  /// Berechnet die Passwortstärke basierend auf verschiedenen Kriterien
  static PasswordStrength _calculateStrength(String password) {
    int score = 0;

    // Länge
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (password.length >= 16) score++;

    // Zeichenvielfalt
    if (hasMixedCase(password)) score++;
    if (hasNumbers(password)) score++;
    if (hasSpecialCharacters(password)) score++;

    // Bewertung
    if (score >= 5) {
      return PasswordStrength.strong;
    } else if (score >= 3) {
      return PasswordStrength.medium;
    } else {
      return PasswordStrength.weak;
    }
  }
}
