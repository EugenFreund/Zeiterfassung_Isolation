import '../models/auth_error_type.dart';
import '../models/auth_exception.dart';

/// Mapper für benutzerfreundliche Fehlermeldungen
class ErrorMessageMapper {
  /// Gibt eine benutzerfreundliche Fehlermeldung zurück
  static String getUserMessage(AuthException error) {
    switch (error.type) {
      case AuthErrorType.networkError:
        return 'Keine Internetverbindung. Bitte prüfe deine Netzwerkeinstellungen.';

      case AuthErrorType.serverError:
        return 'Ein Server-Fehler ist aufgetreten. Bitte versuche es später erneut.';

      case AuthErrorType.invalidCredentials:
        return 'Die eingegebenen Daten sind nicht korrekt. Bitte überprüfe deine Eingaben.';

      case AuthErrorType.userNotFound:
        return 'Benutzer nicht gefunden. Bitte wende dich an deinen Administrator.';

      case AuthErrorType.userAlreadyExists:
        return 'Ein Benutzer mit diesen Daten existiert bereits. Bitte verwende andere Angaben.';

      case AuthErrorType.weakPassword:
        return 'Das Passwort ist zu schwach. Es muss mindestens 8 Zeichen lang sein und Groß-/Kleinbuchstaben sowie Zahlen enthalten.';

      case AuthErrorType.passwordMismatch:
        return 'Die Passwörter stimmen nicht überein.';

      case AuthErrorType.insufficientPermissions:
        return 'Du hast nicht die erforderlichen Berechtigungen für diese Aktion.';

      case AuthErrorType.validationError:
        return 'Die eingegebenen Daten sind ungültig. Bitte überprüfe deine Eingaben.';

      case AuthErrorType.timeoutError:
        return 'Die Anfrage ist abgelaufen. Bitte versuche es erneut.';

      case AuthErrorType.unknown:
      case AuthErrorType.unknownError:
        return 'Ein Fehler ist aufgetreten. Bitte versuche es erneut.';
    }
  }

  /// Gibt eine technische Fehlermeldung für Logging zurück
  static String getTechnicalMessage(AuthException error) {
    return '${error.type}: ${error.message}${error.originalError != null ? ' (${error.originalError})' : ''}';
  }
}
