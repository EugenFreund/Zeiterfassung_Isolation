# Implementation Plan: User Soft-Delete

## Overview

Implementierung der Soft-Delete Funktion für Benutzer. Die Implementierung erfolgt in drei Phasen: Backend (API), Database Migration, und Frontend (Flutter).

## Tasks

- [x] 1. User Model erweitern
  - [x] 1.1 Soft-Delete Properties zum User Model hinzufügen
    - Füge `IsDeleted`, `DeletedAt`, `DeletedBy` Properties zu `zeiterfassung_api/Models/User.cs` hinzu
    - _Requirements: 1.1, 1.2, 1.3_

- [x] 2. Database Migration erstellen
  - [x] 2.1 EF Core Migration für Soft-Delete Spalten erstellen
    - Erstelle Migration mit `dotnet ef migrations add AddUserSoftDelete`
    - Füge Index auf `IsDeleted` hinzu
    - _Requirements: 1.1, 1.2, 1.3_

- [x] 3. UserService erweitern
  - [x] 3.1 SoftDeleteUserAsync Methode implementieren
    - Implementiere Soft-Delete Logik in `zeiterfassung_api/Services/Implementations/UserService.cs`
    - Validiere: User existiert, nicht bereits gelöscht, keine Selbst-Löschung
    - Setze `IsDeleted=true`, `DeletedAt`, `DeletedBy`
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5_
  - [x] 3.2 GetAllUsersAsync mit includeDeleted Parameter erweitern
    - Erweitere bestehende Methode um optionalen `includeDeleted` Parameter
    - Filtere gelöschte User standardmäßig aus
    - _Requirements: 3.1, 3.2_
  - [x] 3.3 IUserService Interface aktualisieren
    - Aktualisiere Interface in `zeiterfassung_api/Interfaces/Services/IUserService.cs`
    - _Requirements: 2.1, 3.1_

- [x] 4. AdminController erweitern
  - [x] 4.1 DELETE Endpoint für User implementieren
    - Implementiere `[HttpDelete("users/{id}")]` in `zeiterfassung_api/Controllers/AdminController.cs`
    - Validiere Admin-Berechtigung und Selbst-Löschung
    - Erstelle Audit-Log Eintrag
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5, 6.1, 6.2_
  - [x] 4.2 GetAllUsers Endpoint mit includeDeleted Query-Parameter erweitern
    - Füge optionalen `includeDeleted` Query-Parameter hinzu
    - _Requirements: 3.1, 3.2_

- [x] 5. DTOs erweitern
  - [x] 5.1 AdminUserResponse um Soft-Delete Felder erweitern
    - Füge `IsDeleted`, `DeletedAt`, `DeletedBy` zu `zeiterfassung_api/DTOs/AdminDTOs.cs` hinzu
    - _Requirements: 3.3_
  - [x] 5.2 AutoMapper Profil aktualisieren
    - Aktualisiere `zeiterfassung_api/Profiles/MappingProfile.cs` für neue Felder
    - _Requirements: 3.3_

- [x] 6. Checkpoint - Backend Tests
  - Stelle sicher, dass alle Backend-Änderungen kompilieren
  - Führe bestehende Tests aus
  - _Requirements: Alle Backend Requirements_

- [x] 7. Flutter Models erweitern
  - [x] 7.1 AdminUser Model um Soft-Delete Felder erweitern
    - Füge `isDeleted`, `deletedAt`, `deletedBy` zu `zeiterfassung_app/lib/models/admin_user.dart` hinzu
    - _Requirements: 3.3_
  - [x] 7.2 AdminUserResponse Model aktualisieren
    - Aktualisiere `zeiterfassung_app/lib/models/admin_user_response.dart` für JSON-Parsing
    - _Requirements: 3.3_

- [x] 8. Flutter AdminService erweitern
  - [x] 8.1 deleteUser Methode implementieren
    - Implementiere DELETE API-Call in `zeiterfassung_app/lib/services/admin_service.dart`
    - Implementiere Fehlerbehandlung
    - _Requirements: 4.3, 4.5_
  - [x] 8.2 ApiEndpoints um Delete-Endpoint erweitern
    - Füge `adminDeleteUser` Endpoint zu `zeiterfassung_app/lib/config/api_config.dart` hinzu
    - _Requirements: 4.3_

- [x] 9. Flutter UI implementieren
  - [x] 9.1 Löschen-Option zum User-Menü hinzufügen
    - Erweitere PopupMenuButton in `zeiterfassung_app/lib/widgets/user_management_screen.dart`
    - Deaktiviere Option für eigenen Account mit Tooltip
    - _Requirements: 4.1, 5.1, 5.2_
  - [x] 9.2 Bestätigungsdialog implementieren
    - Erstelle Bestätigungsdialog mit Benutzername
    - _Requirements: 4.2_
  - [x] 9.3 Delete-Handler implementieren
    - Implementiere `_handleDeleteUser` Methode
    - Rufe AdminService.deleteUser auf
    - Aktualisiere Benutzerliste bei Erfolg
    - Zeige Erfolgs-/Fehlermeldung
    - _Requirements: 4.3, 4.4, 4.5_

- [ ] 10. Checkpoint - Integration Test
  - Teste vollständigen Flow: UI → API → DB → Response → UI Update
  - Teste Fehlerszenarien
  - _Requirements: Alle Requirements_

- [ ] 11. Property-Based Tests (Backend)
  - [ ] 11.1 Property Test: Soft-Delete setzt alle Felder korrekt
    - **Property 1: Soft-Delete setzt alle erforderlichen Felder korrekt**
    - **Validates: Requirements 1.1, 1.2, 1.3, 2.1, 2.2**
  - [ ] 11.2 Property Test: Filterung gelöschter User
    - **Property 2: Filterung gelöschter User funktioniert korrekt**
    - **Validates: Requirements 3.1, 3.2, 3.3**
  - [ ] 11.3 Property Test: Audit-Logging vollständig
    - **Property 3: Audit-Logging für Soft-Delete ist vollständig**
    - **Validates: Requirements 6.1, 6.2**

- [ ] 12. Unit Tests (Backend)
  - [ ] 12.1 UserService Tests für SoftDeleteUserAsync
    - Teste Erfolgsfall, User nicht gefunden, bereits gelöscht, Selbst-Löschung
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5_
  - [ ] 12.2 AdminController Integration Tests für DeleteUser
    - Teste HTTP-Responses für alle Szenarien
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5_

- [ ] 13. Final Checkpoint
  - Stelle sicher, dass alle Tests bestehen
  - Verifiziere vollständige Funktionalität
  - _Requirements: Alle Requirements_

## Notes

- Alle Tasks sind erforderlich (keine optionalen Tasks)
- Die Implementierung verwendet das bestehende Audit-Logging System
- Database Migration muss vor dem Deployment ausgeführt werden
- Property-Based Tests verwenden FsCheck für C#
