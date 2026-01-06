# Requirements Document

## Introduction

Diese Spezifikation beschreibt die Soft-Delete Funktion für Benutzer im Zeiterfassungssystem. Benutzer können in der UI "gelöscht" werden, wobei die Daten in der Datenbank erhalten bleiben (IsDeleted-Flag), aber in der UI ausgeblendet werden. Dies ermöglicht die Datenintegrität für historische Zeiterfassungseinträge.

## Glossary

- **User**: Ein Benutzer des Zeiterfassungssystems mit Profildaten und Zeiteinträgen
- **Soft_Delete**: Logisches Löschen durch Setzen eines IsDeleted-Flags, ohne physisches Entfernen der Daten
- **Admin**: Administrator mit Berechtigung zur Benutzerverwaltung
- **TimeEntry**: Zeiterfassungseintrag eines Benutzers
- **API**: Backend REST-Schnittstelle (ASP.NET Core)
- **Flutter_App**: Mobile/Web Frontend-Anwendung

## Requirements

### Requirement 1: Datenbank-Erweiterung für Soft-Delete

**User Story:** Als Systemarchitekt möchte ich, dass Benutzerdaten bei Löschung erhalten bleiben, damit historische Zeiterfassungsdaten ihre Referenzintegrität behalten.

#### Acceptance Criteria

1. THE User_Model SHALL contain an IsDeleted boolean property with default value false
2. THE User_Model SHALL contain a DeletedAt nullable DateTime property
3. THE User_Model SHALL contain a DeletedBy nullable string property to track which admin performed the deletion

### Requirement 2: API-Endpoint für Benutzer-Löschung

**User Story:** Als Administrator möchte ich einen Benutzer über die API löschen können, damit ich Benutzer aus dem aktiven System entfernen kann.

#### Acceptance Criteria

1. WHEN an admin sends a DELETE request to /api/v1/admin/users/{id}, THE API SHALL set the IsDeleted flag to true
2. WHEN a user is soft-deleted, THE API SHALL record the DeletedAt timestamp and DeletedBy admin ID
3. IF the user is already deleted, THEN THE API SHALL return a 400 Bad Request with appropriate message
4. IF the user does not exist, THEN THE API SHALL return a 404 Not Found
5. IF the admin tries to delete themselves, THEN THE API SHALL return a 400 Bad Request

### Requirement 3: Filterung gelöschter Benutzer in API-Abfragen

**User Story:** Als Administrator möchte ich nur aktive Benutzer in der Standardansicht sehen, damit gelöschte Benutzer nicht mehr angezeigt werden.

#### Acceptance Criteria

1. WHEN the GetAllUsers endpoint is called, THE API SHALL exclude users where IsDeleted is true by default
2. THE API SHALL provide an optional includeDeleted query parameter to include deleted users
3. WHEN a deleted user is included in results, THE API SHALL indicate the deleted status in the response

### Requirement 4: Flutter UI - Löschen-Button und Bestätigung

**User Story:** Als Administrator möchte ich einen Löschen-Button in der Benutzerverwaltung sehen, damit ich Benutzer aus dem System entfernen kann.

#### Acceptance Criteria

1. WHEN viewing the user management screen, THE Flutter_App SHALL display a "Löschen" option in the user action menu
2. WHEN the admin clicks "Löschen", THE Flutter_App SHALL show a confirmation dialog with the user's name
3. WHEN the admin confirms deletion, THE Flutter_App SHALL call the delete API endpoint
4. WHEN deletion is successful, THE Flutter_App SHALL remove the user from the displayed list and show a success message
5. IF deletion fails, THEN THE Flutter_App SHALL display an error message with retry option

### Requirement 5: Schutz vor Löschung des eigenen Accounts

**User Story:** Als System möchte ich verhindern, dass Administratoren sich selbst löschen, damit immer mindestens ein Admin-Zugang existiert.

#### Acceptance Criteria

1. WHEN an admin attempts to delete their own account, THE Flutter_App SHALL disable the delete option
2. THE Flutter_App SHALL display a tooltip explaining why self-deletion is not allowed

### Requirement 6: Audit-Logging für Löschvorgänge

**User Story:** Als Systemadministrator möchte ich nachvollziehen können, wer wann welchen Benutzer gelöscht hat, damit Löschvorgänge dokumentiert sind.

#### Acceptance Criteria

1. WHEN a user is soft-deleted, THE API SHALL create an audit log entry with operation type "UserDeleted"
2. THE audit log entry SHALL contain the deleted user ID, admin ID, admin name, and timestamp
