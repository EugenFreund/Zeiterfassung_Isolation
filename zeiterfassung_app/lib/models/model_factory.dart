import 'json_parsing_exception.dart';
import 'api_response.dart';
import 'login_response.dart';
import 'verify_user_response.dart';
import 'set_password_response.dart';
import 'time_entry_response_new.dart';
import 'time_entries_response.dart';
import 'admin_user_response.dart';
import 'create_user_response_new.dart';
import 'reset_password_response_new.dart';
import 'admin_dashboard_response.dart';

/// Factory-Klasse für sichere Model-Erstellung mit Fehlerbehandlung
/// 
/// Bietet statische Methoden zur sicheren Erstellung von Models aus JSON
class ModelFactory {
  
  /// Erstellt LoginResponse mit Fehlerbehandlung
  static LoginResponse createLoginResponse(Map<String, dynamic> json) {
    try {
      _validateRequiredFields(json, ['token', 'userId']);
      return LoginResponse.fromJson(json);
    } on ArgumentError catch (e) {
      throw JsonParsingException.missingField(e.message ?? 'Unbekanntes Feld', 'String');
    } catch (e) {
      throw JsonParsingException.general('Fehler beim Erstellen der LoginResponse', 
          jsonData: json.toString(), originalError: e);
    }
  }

  /// Erstellt VerifyUserResponse mit Fehlerbehandlung
  static VerifyUserResponse createVerifyUserResponse(Map<String, dynamic> json) {
    try {
      return VerifyUserResponse.fromJson(json);
    } catch (e) {
      throw JsonParsingException.general('Fehler beim Erstellen der VerifyUserResponse', 
          jsonData: json.toString(), originalError: e);
    }
  }

  /// Erstellt SetPasswordResponse mit Fehlerbehandlung
  static SetPasswordResponse createSetPasswordResponse(Map<String, dynamic> json) {
    try {
      return SetPasswordResponse.fromJson(json);
    } catch (e) {
      throw JsonParsingException.general('Fehler beim Erstellen der SetPasswordResponse', 
          jsonData: json.toString(), originalError: e);
    }
  }

  /// Erstellt TimeEntryResponseNew mit Fehlerbehandlung
  static TimeEntryResponseNew createTimeEntryResponse(Map<String, dynamic> json) {
    try {
      _validateRequiredFields(json, ['id', 'entryType', 'timestamp']);
      return TimeEntryResponseNew.fromJson(json);
    } on ArgumentError catch (e) {
      throw JsonParsingException.missingField(e.message ?? 'Unbekanntes Feld', 'String');
    } catch (e) {
      throw JsonParsingException.general('Fehler beim Erstellen der TimeEntryResponse', 
          jsonData: json.toString(), originalError: e);
    }
  }

  /// Erstellt TimeEntriesResponse mit Fehlerbehandlung
  static TimeEntriesResponse createTimeEntriesResponse(Map<String, dynamic> json) {
    try {
      return TimeEntriesResponse.fromJson(json);
    } catch (e) {
      throw JsonParsingException.general('Fehler beim Erstellen der TimeEntriesResponse', 
          jsonData: json.toString(), originalError: e);
    }
  }

  /// Erstellt AdminUserResponse mit Fehlerbehandlung
  static AdminUserResponse createAdminUserResponse(Map<String, dynamic> json) {
    try {
      _validateRequiredFields(json, ['id', 'vorname', 'nachname']);
      return AdminUserResponse.fromJson(json);
    } on ArgumentError catch (e) {
      throw JsonParsingException.missingField(e.message ?? 'Unbekanntes Feld', 'String');
    } catch (e) {
      throw JsonParsingException.general('Fehler beim Erstellen der AdminUserResponse', 
          jsonData: json.toString(), originalError: e);
    }
  }

  /// Erstellt CreateUserResponseNew mit Fehlerbehandlung
  static CreateUserResponseNew createCreateUserResponse(Map<String, dynamic> json) {
    try {
      return CreateUserResponseNew.fromJson(json);
    } catch (e) {
      throw JsonParsingException.general('Fehler beim Erstellen der CreateUserResponse', 
          jsonData: json.toString(), originalError: e);
    }
  }

  /// Erstellt ResetPasswordResponseNew mit Fehlerbehandlung
  static ResetPasswordResponseNew createResetPasswordResponse(Map<String, dynamic> json) {
    try {
      return ResetPasswordResponseNew.fromJson(json);
    } catch (e) {
      throw JsonParsingException.general('Fehler beim Erstellen der ResetPasswordResponse', 
          jsonData: json.toString(), originalError: e);
    }
  }

  /// Erstellt AdminDashboardResponse mit Fehlerbehandlung
  static AdminDashboardResponse createAdminDashboardResponse(Map<String, dynamic> json) {
    try {
      return AdminDashboardResponse.fromJson(json);
    } catch (e) {
      throw JsonParsingException.general('Fehler beim Erstellen der AdminDashboardResponse', 
          jsonData: json.toString(), originalError: e);
    }
  }

  /// Erstellt generische ApiResponse mit Fehlerbehandlung
  static ApiResponse<T> createApiResponse<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>)? fromJsonT,
  ) {
    try {
      return ApiResponse<T>.fromJson(json, fromJsonT);
    } catch (e) {
      throw JsonParsingException.general('Fehler beim Erstellen der ApiResponse', 
          jsonData: json.toString(), originalError: e);
    }
  }

  /// Erstellt eine Liste von Models mit Fehlerbehandlung
  static List<T> createModelList<T>(
    List<dynamic> jsonList,
    T Function(Map<String, dynamic>) factory,
  ) {
    final results = <T>[];
    final errors = <String>[];

    for (int i = 0; i < jsonList.length; i++) {
      try {
        final item = jsonList[i];
        if (item is Map<String, dynamic>) {
          results.add(factory(item));
        } else {
          errors.add('Element $i ist kein gültiges JSON-Objekt');
        }
      } catch (e) {
        errors.add('Fehler bei Element $i: $e');
      }
    }

    if (errors.isNotEmpty && results.isEmpty) {
      throw JsonParsingException.general('Alle Elemente der Liste konnten nicht geparst werden: ${errors.join(', ')}');
    }

    return results;
  }

  /// Validiert dass erforderliche Felder vorhanden sind
  static void _validateRequiredFields(Map<String, dynamic> json, List<String> requiredFields) {
    for (final field in requiredFields) {
      if (!json.containsKey(field) || json[field] == null || json[field].toString().isEmpty) {
        throw ArgumentError(field);
      }
    }
  }

  /// Sichere String-Extraktion aus JSON
  static String safeString(Map<String, dynamic> json, String key, {String defaultValue = ''}) {
    try {
      return json[key]?.toString() ?? defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  /// Sichere Integer-Extraktion aus JSON
  static int safeInt(Map<String, dynamic> json, String key, {int defaultValue = 0}) {
    try {
      final value = json[key];
      if (value is int) return value;
      if (value is String) return int.tryParse(value) ?? defaultValue;
      if (value is double) return value.toInt();
      return defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  /// Sichere Boolean-Extraktion aus JSON
  static bool safeBool(Map<String, dynamic> json, String key, {bool defaultValue = false}) {
    try {
      final value = json[key];
      if (value is bool) return value;
      if (value is String) return value.toLowerCase() == 'true';
      if (value is int) return value != 0;
      return defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  /// Sichere DateTime-Extraktion aus JSON
  static DateTime? safeDateTime(Map<String, dynamic> json, String key) {
    try {
      final value = json[key];
      if (value is String && value.isNotEmpty) {
        return DateTime.parse(value);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Sichere Double-Extraktion aus JSON
  static double safeDouble(Map<String, dynamic> json, String key, {double defaultValue = 0.0}) {
    try {
      final value = json[key];
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? defaultValue;
      return defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }
}