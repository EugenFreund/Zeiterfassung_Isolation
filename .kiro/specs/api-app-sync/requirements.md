# Requirements Document

## Introduction

Die Zeiterfassung-API wurde erheblich erweitert und modernisiert. Die Flutter-App muss entsprechend angepasst werden, um die neuen API-Endpunkte, verbesserten DTOs und zusätzlichen Features zu nutzen. Dies umfasst neue Admin-Funktionen, erweiterte Authentifizierung, Audit-Logs, Performance-Metriken und verbesserte Zeiterfassungsfeatures.

## Glossary

- **ZeiterfassungApi**: Die C# .NET API für Zeiterfassung mit erweiterten Features
- **Flutter_App**: Die mobile Flutter-Anwendung für Zeiterfassung
- **API_Client**: Service-Klasse für HTTP-Kommunikation mit der API
- **Auth_Service**: Service für Authentifizierung und Benutzerverwaltung
- **Admin_Service**: Service für administrative Funktionen
- **Time_Entry_Service**: Service für Zeiterfassungsoperationen
- **DTO**: Data Transfer Objects für API-Kommunikation
- **JWT_Token**: JSON Web Token für Authentifizierung
- **Audit_Log**: Protokollierung von Benutzeraktivitäten
- **Performance_Metrics**: Leistungsmetriken und Monitoring

## Requirements

### Requirement 1

**User Story:** Als Entwickler möchte ich die Flutter-App mit den neuen API-Endpunkten synchronisieren, damit alle verfügbaren Features genutzt werden können.

#### Acceptance Criteria

1. WHEN die App gestartet wird, THE Flutter_App SHALL die aktuelle API-Version v1.0 verwenden
2. WHEN API-Requests gesendet werden, THE API_Client SHALL die korrekten Endpunkt-URLs mit Versionierung verwenden
3. WHEN neue DTOs empfangen werden, THE Flutter_App SHALL die erweiterten Datenstrukturen korrekt verarbeiten
4. WHEN API-Responses verarbeitet werden, THE Flutter_App SHALL die neuen ApiResponse<T> Wrapper-Struktur handhaben
5. WHEN Fehler auftreten, THE Flutter_App SHALL die standardisierten ErrorResponse DTOs verarbeiten

### Requirement 2

**User Story:** Als Benutzer möchte ich die erweiterten Authentifizierungsfeatures nutzen, damit meine Anmeldung sicherer und benutzerfreundlicher wird.

#### Acceptance Criteria

1. WHEN ich mich anmelde, THE Auth_Service SHALL die neuen LoginResponse-Felder (expiresAt, isAdmin) verarbeiten
2. WHEN die Verifikation durchgeführt wird, THE Auth_Service SHALL den /verify Endpunkt mit VerifyUserRequest verwenden
3. WHEN ein Passwort gesetzt wird, THE Auth_Service SHALL den /set-password Endpunkt mit SetPasswordRequest verwenden
4. WHEN Token validiert werden, THE Auth_Service SHALL den /test Endpunkt für Token-Validierung nutzen
5. WHERE V2 Features verfügbar sind, THE Auth_Service SHALL erweiterte Authentifizierung mit EnhancedLoginRequest unterstützen

### Requirement 3

**User Story:** Als Benutzer möchte ich die verbesserten Zeiterfassungsfeatures nutzen, damit ich präzisere und detailliertere Zeiterfassung durchführen kann.

#### Acceptance Criteria

1. WHEN ich Zeiteinträge erstelle, THE Time_Entry_Service SHALL CreateTimeEntryRequest mit LocationInfoDto verwenden
2. WHEN ich Zeiteinträge abrufe, THE Time_Entry_Service SHALL TimeEntriesResponse mit erweiterten Feldern verarbeiten
3. WHEN ich den letzten Eintrag abrufe, THE Time_Entry_Service SHALL den /last Endpunkt verwenden
4. WHEN ich Statistiken abrufe, THE Time_Entry_Service SHALL den /statistics Endpunkt mit TimeEntryStatistics nutzen
5. WHEN Sequenzen validiert werden, THE Time_Entry_Service SHALL den /validate Endpunkt für Sequenzprüfung verwenden

### Requirement 4

**User Story:** Als Administrator möchte ich die neuen Admin-Features nutzen, damit ich erweiterte Benutzerverwaltung und Überwachung durchführen kann.

#### Acceptance Criteria

1. WHEN ich Benutzer verwalte, THE Admin_Service SHALL die neuen AdminController Endpunkte verwenden
2. WHEN ich Dashboard-Daten abrufe, THE Admin_Service SHALL AdminDashboardResponse mit erweiterten Statistiken verarbeiten
3. WHEN ich Benutzer erstelle, THE Admin_Service SHALL CreateUserRequest/Response mit temporären Passwörtern handhaben
4. WHEN ich Passwörter zurücksetze, THE Admin_Service SHALL ResetPasswordResponse mit neuen temporären Passwörtern verarbeiten
5. WHEN ich Zeiteinträge verwalte, THE Admin_Service SHALL AdminTimeEntriesResponse mit Paginierung unterstützen

### Requirement 5

**User Story:** Als Administrator möchte ich Audit-Logs und Performance-Metriken einsehen, damit ich die Systemnutzung überwachen und Compliance sicherstellen kann.

#### Acceptance Criteria

1. WHEN ich Audit-Logs abrufe, THE Admin_Service SHALL den AuditController für Audit-Log-Abfragen verwenden
2. WHEN ich Performance-Metriken abrufe, THE Admin_Service SHALL den MetricsController für System-Monitoring nutzen
3. WHEN Audit-Statistiken angezeigt werden, THE Flutter_App SHALL AuditStatistics mit Event-Kategorisierung darstellen
4. WHEN Performance-Daten angezeigt werden, THE Flutter_App SHALL MetricsSummary mit System-Metriken visualisieren
5. WHERE Admin-Berechtigung vorhanden ist, THE Flutter_App SHALL Zugriff auf erweiterte Monitoring-Features gewähren

### Requirement 6

**User Story:** Als Entwickler möchte ich die App-Modelle mit den neuen API-DTOs synchronisieren, damit Dateninkonsistenzen vermieden werden.

#### Acceptance Criteria

1. WHEN API-Daten empfangen werden, THE Flutter_App SHALL die neuen DTO-Strukturen in App-Modelle konvertieren
2. WHEN Requests gesendet werden, THE Flutter_App SHALL App-Modelle in die korrekten DTO-Formate konvertieren
3. WHEN neue Felder hinzugefügt werden, THE Flutter_App SHALL erweiterte Modelle mit zusätzlichen Eigenschaften unterstützen
4. WHEN Legacy-DTOs verwendet werden, THE Flutter_App SHALL Rückwärtskompatibilität für bestehende Funktionen gewährleisten
5. WHEN Validierung durchgeführt wird, THE Flutter_App SHALL die API-Validierungsregeln in Client-seitiger Validierung spiegeln

### Requirement 7

**User Story:** Als Benutzer möchte ich eine verbesserte Benutzeroberfläche für die neuen Features, damit ich alle verfügbaren Funktionen intuitiv nutzen kann.

#### Acceptance Criteria

1. WHEN neue Admin-Features verfügbar sind, THE Flutter_App SHALL erweiterte Admin-Screens mit neuen Funktionen anzeigen
2. WHEN erweiterte Zeiterfassungsfeatures genutzt werden, THE Flutter_App SHALL verbesserte UI-Komponenten für Statistiken und Validierung bereitstellen
3. WHEN Audit-Logs angezeigt werden, THE Flutter_App SHALL benutzerfreundliche Darstellung von Audit-Informationen implementieren
4. WHEN Performance-Metriken verfügbar sind, THE Flutter_App SHALL Dashboard-Widgets für System-Monitoring bereitstellen
5. WHEN Fehler auftreten, THE Flutter_App SHALL verbesserte Fehlerbehandlung mit detaillierten ErrorResponse-Informationen anzeigen