# Requirements Document

## Introduction

Diese Spezifikation beschreibt die Migration von n8n-Workflows zu einer vollständigen ASP.NET Core Web API als Backend-Lösung für das Zeiterfassung-System. Die bestehende ASP.NET API ist bereits implementiert und soll die n8n-Workflows vollständig ersetzen. Die Migration fokussiert sich auf die Anpassung der Flutter-App an moderne REST-API-Standards und JWT-Authentifizierung, ohne die veralteten n8n-Workflow-Strukturen zu übernehmen.

## Requirements

### Requirement 1

**User Story:** Als Flutter-App möchte ich moderne REST-API-Endpoints verwenden, damit ich mit standardisierten HTTP-Methoden und JWT-Authentifizierung arbeiten kann

#### Acceptance Criteria

1. WHEN die Flutter-App sich authentifiziert THEN SHALL sie POST /api/v1/auth/login verwenden und JWT-Token erhalten
2. WHEN die Flutter-App Zeiterfassungseinträge erstellt THEN SHALL sie POST /api/v1/timeentries mit Authorization-Header verwenden
3. WHEN die Flutter-App Admin-Funktionen nutzt THEN SHALL sie REST-Endpoints wie GET /api/v1/admin/users verwenden
4. WHEN API-Calls gemacht werden THEN SHALL die Flutter-App JWT-Token im Authorization: Bearer Header senden

### Requirement 2

**User Story:** Als Flutter-App möchte ich moderne JSON-Response-Formate verwenden, damit ich strukturierte Daten mit konsistenter Fehlerbehandlung erhalte

#### Acceptance Criteria

1. WHEN die ASP.NET API Responses sendet THEN SHALL sie einheitliche ApiResponse<T> Wrapper verwenden
2. WHEN Erfolgsresponses gesendet werden THEN SHALL sie { "success": true, "data": {...}, "message": "..." } Format haben
3. WHEN Fehler auftreten THEN SHALL sie { "success": false, "message": "...", "errorMessage": "..." } Format haben
4. WHEN Validierungsfehler auftreten THEN SHALL sie HTTP 400 mit detaillierten Fehlermeldungen zurückgeben

### Requirement 3

**User Story:** Als Flutter-App möchte ich JWT-basierte Authentifizierung verwenden, damit ich sicher und stateless mit der ASP.NET API kommunizieren kann

#### Acceptance Criteria

1. WHEN ein Benutzer sich anmeldet THEN SHALL die ASP.NET API ein JWT-Token mit Benutzerinformationen und Rolle zurückgeben
2. WHEN die Flutter-App API-Calls macht THEN SHALL sie das JWT-Token im Authorization: Bearer Header senden
3. WHEN das JWT-Token abläuft THEN SHALL die Flutter-App HTTP 401 erhalten und automatisch zur Anmeldung weiterleiten
4. WHEN die Flutter-App das Token speichert THEN SHALL sie es sicher im Flutter Secure Storage ablegen

### Requirement 4

**User Story:** Als Flutter-App möchte ich moderne HTTP-Client-Patterns verwenden, damit ich effizient mit der REST-API kommunizieren kann

#### Acceptance Criteria

1. WHEN die Flutter-App HTTP-Requests macht THEN SHALL sie Dio oder http Package mit Interceptors verwenden
2. WHEN API-Calls gemacht werden THEN SHALL automatisch JWT-Token und Content-Type Headers hinzugefügt werden
3. WHEN Netzwerkfehler auftreten THEN SHALL die App Retry-Logic und Timeout-Handling implementieren
4. WHEN Responses verarbeitet werden THEN SHALL die App typisierte Dart-Models verwenden

### Requirement 5

**User Story:** Als Entwickler möchte ich die Flutter-App-Services refactoren, damit sie direkt mit REST-Endpoints arbeiten statt mit n8n-Webhooks

#### Acceptance Criteria

1. WHEN AuthService implementiert wird THEN SHALL es login(), setPassword(), verifyUser() Methoden mit REST-Calls haben
2. WHEN TimeEntryService implementiert wird THEN SHALL es createEntry(), getEntries(), getStatistics() mit REST-Calls haben
3. WHEN AdminService implementiert wird THEN SHALL es getUsers(), createUser(), resetPassword() mit REST-Calls haben
4. WHEN Services Fehler behandeln THEN SHALL sie HTTP-Status-Codes in typisierte Exceptions umwandeln

### Requirement 6

**User Story:** Als Flutter-App möchte ich typisierte Dart-Models verwenden, damit ich type-safe mit der ASP.NET API arbeiten kann

#### Acceptance Criteria

1. WHEN API-Responses verarbeitet werden THEN SHALL die Flutter-App Dart-Models mit fromJson/toJson verwenden
2. WHEN User-Daten verarbeitet werden THEN SHALL Models wie UserProfile, AdminUserResponse verwendet werden
3. WHEN TimeEntry-Daten verarbeitet werden THEN SHALL Models wie TimeEntryResponse, CreateTimeEntryRequest verwendet werden
4. WHEN Fehler auftreten THEN SHALL typisierte Exception-Classes wie AuthException, ValidationException verwendet werden

### Requirement 7

**User Story:** Als Administrator möchte ich die Deployment-Konfiguration aktualisieren, damit nur noch die ASP.NET API deployed wird

#### Acceptance Criteria

1. WHEN das System deployed wird THEN SHALL nur die ASP.NET API, PostgreSQL-Datenbank und Nginx laufen
2. WHEN Docker-Container gestartet werden THEN SHALL n8n-Container entfernt und ASP.NET API-Container hinzugefügt werden
3. WHEN Nginx-Konfiguration geladen wird THEN SHALL sie Requests an die ASP.NET API weiterleiten
4. WHEN Environment-Variablen gesetzt werden THEN SHALL sie ASP.NET API-URLs statt n8n-Webhook-URLs enthalten

### Requirement 8

**User Story:** Als Entwickler möchte ich die Flutter-App-Konfiguration aktualisieren, damit sie die neuen API-Endpoints verwendet

#### Acceptance Criteria

1. WHEN die Flutter-App startet THEN SHALL sie ASP.NET API Base-URLs aus der Konfiguration laden
2. WHEN API-Endpoints definiert werden THEN SHALL sie REST-konforme URLs wie /api/v1/auth/login verwenden
3. WHEN Environment-spezifische Konfiguration geladen wird THEN SHALL sie Development/Production API-URLs unterscheiden
4. WHEN die App deployed wird THEN SHALL sie automatisch die korrekten API-Endpoints für die Umgebung verwenden