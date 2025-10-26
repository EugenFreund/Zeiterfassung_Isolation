import 'dart:math' as math;
import 'login_response.dart';
import 'verify_user_request.dart';
import 'set_password_request.dart';
import 'create_time_entry_request.dart';
import 'time_entry_response_new.dart';
import 'admin_user_response.dart';
import 'create_user_request_new.dart';
import 'location_info.dart';

/// Extensions für Model-Klassen um zusätzliche Funktionalität hinzuzufügen
/// 
/// Fügt Debugging, Validierung und Utility-Methoden hinzu

extension LoginResponseExtensions on LoginResponse {
  /// Gibt eine Debug-freundliche Darstellung zurück (ohne Token)
  String toDebugString() {
    return 'LoginResponse(success: $success, userId: $userId, fullName: $fullName, role: $role, isAdmin: $isAdmin, expiresAt: $expiresAt, tokenValid: $isTokenValid)';
  }

  /// Erstellt eine Kopie ohne sensible Daten für Logging
  Map<String, dynamic> toSafeJson() {
    return {
      'success': success,
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'role': role,
      'isAdmin': isAdmin,
      'expiresAt': expiresAt.toIso8601String(),
      'message': message,
      'tokenLength': token.length,
      'tokenValid': isTokenValid,
    };
  }
}

extension VerifyUserRequestExtensions on VerifyUserRequest {
  /// Gibt eine Debug-freundliche Darstellung zurück (ohne Passwort)
  String toDebugString() {
    return 'VerifyUserRequest(firstName: $firstName, lastName: $lastName, hasPassword: ${initialPassword.isNotEmpty})';
  }

  /// Erstellt eine Kopie ohne sensible Daten für Logging
  Map<String, dynamic> toSafeJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'hasPassword': initialPassword.isNotEmpty,
      'passwordLength': initialPassword.length,
    };
  }
}

extension SetPasswordRequestExtensions on SetPasswordRequest {
  /// Gibt eine Debug-freundliche Darstellung zurück (ohne Passwörter)
  String toDebugString() {
    return 'SetPasswordRequest(userId: $userId, hasNewPassword: ${newPassword.isNotEmpty}, passwordsMatch: ${newPassword == confirmPassword})';
  }

  /// Erstellt eine Kopie ohne sensible Daten für Logging
  Map<String, dynamic> toSafeJson() {
    return {
      'userId': userId,
      'hasNewPassword': newPassword.isNotEmpty,
      'hasConfirmPassword': confirmPassword.isNotEmpty,
      'passwordsMatch': newPassword == confirmPassword,
      'newPasswordLength': newPassword.length,
    };
  }
}

extension CreateTimeEntryRequestExtensions on CreateTimeEntryRequest {
  /// Gibt eine Debug-freundliche Darstellung zurück
  String toDebugString() {
    return 'CreateTimeEntryRequest(entryType: $entryType, timestamp: $timestamp, hasNotes: ${notes?.isNotEmpty ?? false}, hasLocation: ${locationInfo != null}, deviceInfo: $deviceInfo)';
  }

  /// Prüft ob der Request für den aktuellen Tag ist
  bool get isForToday {
    final today = DateTime.now();
    return timestamp.year == today.year &&
           timestamp.month == today.month &&
           timestamp.day == today.day;
  }

  /// Prüft ob der Request in der Vergangenheit liegt
  bool get isInPast {
    return timestamp.isBefore(DateTime.now());
  }

  /// Prüft ob GPS-Daten vorhanden und gültig sind
  bool get hasValidLocation {
    return locationInfo != null && locationInfo!.isValid;
  }
}

extension TimeEntryResponseNewExtensions on TimeEntryResponseNew {
  /// Gibt eine Debug-freundliche Darstellung zurück
  String toDebugString() {
    return 'TimeEntryResponseNew(id: $id, entryType: $entryType, formattedTime: $formattedTime, formattedDate: $formattedDate, hasLocation: $hasLocation, hasNotes: ${notes?.isNotEmpty ?? false})';
  }

  /// Prüft ob der Eintrag heute erstellt wurde
  bool get isCreatedToday {
    final today = DateTime.now();
    return createdAt.year == today.year &&
           createdAt.month == today.month &&
           createdAt.day == today.day;
  }

  /// Prüft ob der Eintrag kürzlich erstellt wurde (innerhalb der letzten Stunde)
  bool get isRecentlyCreated {
    final oneHourAgo = DateTime.now().subtract(const Duration(hours: 1));
    return createdAt.isAfter(oneHourAgo);
  }

  /// Berechnet die Zeitdifferenz zwischen Timestamp und Erstellung
  Duration get timeDifferenceToCreation {
    return createdAt.difference(timestamp);
  }
}

extension AdminUserResponseExtensions on AdminUserResponse {
  /// Gibt eine Debug-freundliche Darstellung zurück
  String toDebugString() {
    return 'AdminUserResponse(id: $id, fullName: $fullName, email: $email, role: $role, status: $statusDisplayName, totalTimeEntries: $totalTimeEntries, isRecentlyActive: $isRecentlyActive)';
  }

  /// Prüft ob der Benutzer Aufmerksamkeit benötigt (nicht verifiziert oder inaktiv)
  bool get needsAttention {
    return !isVerified || !isActivated || !isRecentlyActive;
  }

  /// Gibt eine Prioritätsstufe für Admin-Aktionen zurück
  int get priorityLevel {
    if (!isActivated) return 3; // Höchste Priorität
    if (!isVerified) return 2;  // Mittlere Priorität
    if (!isRecentlyActive) return 1; // Niedrige Priorität
    return 0; // Keine Priorität
  }

  /// Gibt eine Beschreibung des Benutzerstatus zurück
  String get statusDescription {
    if (!isActivated) return 'Benutzer ist deaktiviert';
    if (!isVerified) return 'Benutzer ist nicht verifiziert';
    if (!isRecentlyActive) return 'Benutzer war lange nicht aktiv';
    if (!hasRecentTimeEntries) return 'Keine aktuellen Zeiteinträge';
    return 'Benutzer ist aktiv';
  }
}

extension CreateUserRequestNewExtensions on CreateUserRequestNew {
  /// Gibt eine Debug-freundliche Darstellung zurück
  String toDebugString() {
    return 'CreateUserRequestNew(fullName: $fullName, email: $email, role: $role, isActivated: $isActivated, isAdminRole: $isAdminRole)';
  }

  /// Vollständiger Name des Benutzers
  String get fullName => '$firstName $lastName';

  /// Prüft ob der Benutzer ein Administrator ist
  bool get isAdminRole => role.toLowerCase() == 'admin';

  /// Prüft ob alle Pflichtfelder ausgefüllt sind
  bool get hasAllRequiredFields {
    return firstName.trim().isNotEmpty &&
           lastName.trim().isNotEmpty &&
           email.trim().isNotEmpty &&
           role.trim().isNotEmpty;
  }

  /// Gibt eine Zusammenfassung für Bestätigungsdialoge zurück
  String get summary {
    return 'Neuer $roleDisplayName: $fullName ($email)';
  }

  /// Gibt die Rolle in benutzerfreundlicher Form zurück
  String get roleDisplayName {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'Administrator';
      case 'user':
        return 'Benutzer';
      default:
        return role;
    }
  }
}

extension LocationInfoExtensions on LocationInfo {
  /// Gibt eine Debug-freundliche Darstellung zurück
  String toDebugString() {
    return 'LocationInfo(lat: $latitude, lon: $longitude, accuracy: $accuracy, isValid: $isValid, hasGoodAccuracy: $hasGoodAccuracy)';
  }

  /// Berechnet die Entfernung zu einem anderen Punkt (in Metern)
  double distanceTo(LocationInfo other) {
    const double earthRadius = 6371000; // Erdradius in Metern
    
    final double lat1Rad = latitude * (3.14159265359 / 180);
    final double lat2Rad = other.latitude * (3.14159265359 / 180);
    final double deltaLatRad = (other.latitude - latitude) * (3.14159265359 / 180);
    final double deltaLonRad = (other.longitude - longitude) * (3.14159265359 / 180);
    
    final double a = math.sin(deltaLatRad / 2) * math.sin(deltaLatRad / 2) +
        math.cos(lat1Rad) * math.cos(lat2Rad) *
        math.sin(deltaLonRad / 2) * math.sin(deltaLonRad / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    
    return earthRadius * c;
  }

  /// Prüft ob sich der Punkt in einem bestimmten Radius befindet
  bool isWithinRadius(LocationInfo center, double radiusInMeters) {
    return distanceTo(center) <= radiusInMeters;
  }

  /// Gibt eine benutzerfreundliche Genauigkeitsbeschreibung zurück
  String get accuracyDescription {
    if (accuracy == null) return 'Unbekannt';
    if (accuracy! < 5) return 'Sehr genau';
    if (accuracy! < 10) return 'Genau';
    if (accuracy! < 20) return 'Mäßig genau';
    return 'Ungenau';
  }
}