# Design Document: User Soft-Delete

## Overview

Diese Spezifikation beschreibt die technische Implementierung der Soft-Delete Funktion für Benutzer im Zeiterfassungssystem. Anstatt Benutzer physisch aus der Datenbank zu löschen, werden sie durch ein `IsDeleted`-Flag als gelöscht markiert. Dies erhält die Datenintegrität für historische Zeiterfassungseinträge.

## Architecture

```mermaid
sequenceDiagram
    participant UI as Flutter App
    participant API as ASP.NET API
    participant Service as UserService
    participant DB as PostgreSQL
    participant Audit as AuditService

    UI->>API: DELETE /api/v1/admin/users/{id}
    API->>Service: SoftDeleteUserAsync(userId, adminId)
    Service->>DB: Check user exists & not deleted
    alt User not found
        Service-->>API: 404 Not Found
    else User already deleted
        Service-->>API: 400 Bad Request
    else Self-deletion attempt
        Service-->>API: 400 Bad Request
    else Success
        Service->>DB: Update IsDeleted, DeletedAt, DeletedBy
        Service->>Audit: LogUserDeleted
        Service-->>API: 200 OK
    end
    API-->>UI: Response
    UI->>UI: Remove user from list / Show error
```

## Components and Interfaces

### 1. User Model Extension (C#)

```csharp
// zeiterfassung_api/Models/User.cs - Erweiterung
public class User
{
    // Bestehende Properties...
    
    // Soft-Delete Properties
    public bool IsDeleted { get; set; } = false;
    public DateTime? DeletedAt { get; set; }
    public string? DeletedBy { get; set; }
}
```

### 2. IUserService Interface Extension

```csharp
// zeiterfassung_api/Interfaces/Services/IUserService.cs - Erweiterung
public interface IUserService
{
    // Bestehende Methoden...
    
    /// <summary>
    /// Soft-Delete eines Benutzers
    /// </summary>
    /// <param name="userId">ID des zu löschenden Benutzers</param>
    /// <param name="adminId">ID des ausführenden Admins</param>
    /// <returns>True wenn erfolgreich</returns>
    Task<bool> SoftDeleteUserAsync(string userId, string adminId);
    
    /// <summary>
    /// Ruft alle Benutzer ab mit Option für gelöschte
    /// </summary>
    /// <param name="includeDeleted">Gelöschte Benutzer einschließen</param>
    Task<IEnumerable<User>> GetAllUsersAsync(bool includeDeleted = false);
}
```

### 3. AdminController Extension

```csharp
// DELETE /api/v1/admin/users/{id}
[HttpDelete("users/{id}")]
public async Task<IActionResult> DeleteUser(string id)
{
    // Validierung: Selbst-Löschung verhindern
    // Soft-Delete durchführen
    // Audit-Log erstellen
    // Response zurückgeben
}
```

### 4. AdminUserResponse DTO Extension

```csharp
// zeiterfassung_api/DTOs/AdminDTOs.cs - Erweiterung
public class AdminUserResponse
{
    // Bestehende Properties...
    
    [JsonPropertyName("isDeleted")]
    public bool IsDeleted { get; set; }
    
    [JsonPropertyName("deletedAt")]
    public DateTime? DeletedAt { get; set; }
    
    [JsonPropertyName("deletedBy")]
    public string? DeletedBy { get; set; }
}
```

### 5. Flutter AdminService Extension

```dart
// zeiterfassung_app/lib/services/admin_service.dart - Erweiterung

/// Löscht einen Benutzer (Soft-Delete)
/// Implementiert DELETE /api/v1/admin/users/{id}
Future<void> deleteUser(String userId) async {
  // API-Call durchführen
  // Fehlerbehandlung
}
```

### 6. Flutter AdminUser Model Extension

```dart
// zeiterfassung_app/lib/models/admin_user.dart - Erweiterung
class AdminUser {
  // Bestehende Properties...
  
  final bool isDeleted;
  final DateTime? deletedAt;
  final String? deletedBy;
}
```

## Data Models

### Database Migration

```sql
-- Migration: Add Soft-Delete columns to Users table
ALTER TABLE "Users" ADD COLUMN "IsDeleted" BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE "Users" ADD COLUMN "DeletedAt" TIMESTAMP WITH TIME ZONE NULL;
ALTER TABLE "Users" ADD COLUMN "DeletedBy" VARCHAR(255) NULL;

-- Index für Performance bei Filterung
CREATE INDEX "IX_Users_IsDeleted" ON "Users" ("IsDeleted");
```

### Entity Framework Configuration

```csharp
// ZeiterfassungDbContext.cs - OnModelCreating
modelBuilder.Entity<User>(entity =>
{
    // Bestehende Konfiguration...
    
    entity.Property(e => e.IsDeleted)
        .HasDefaultValue(false);
    
    entity.HasIndex(e => e.IsDeleted);
});
```

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Soft-Delete setzt alle erforderlichen Felder korrekt

*For any* User, wenn SoftDeleteUserAsync aufgerufen wird, dann soll IsDeleted=true, DeletedAt einen Timestamp haben, und DeletedBy die Admin-ID enthalten.

**Validates: Requirements 1.1, 1.2, 1.3, 2.1, 2.2**

### Property 2: Filterung gelöschter User funktioniert korrekt

*For any* Menge von Usern (gelöscht und nicht-gelöscht), wenn GetAllUsersAsync ohne includeDeleted aufgerufen wird, dann sollen nur User mit IsDeleted=false zurückgegeben werden. Mit includeDeleted=true sollen alle User zurückgegeben werden.

**Validates: Requirements 3.1, 3.2, 3.3**

### Property 3: Audit-Logging für Soft-Delete ist vollständig

*For any* Soft-Delete Operation soll ein Audit-Log-Eintrag mit Operation "UserDeleted", der gelöschten User-ID, Admin-ID, Admin-Name und Timestamp erstellt werden.

**Validates: Requirements 6.1, 6.2**

## Error Handling

### API Error Responses

| Szenario | HTTP Status | Message |
|----------|-------------|---------|
| User nicht gefunden | 404 | "Benutzer nicht gefunden" |
| User bereits gelöscht | 400 | "Benutzer wurde bereits gelöscht" |
| Selbst-Löschung | 400 | "Sie können sich nicht selbst löschen" |
| Nicht autorisiert | 401 | "Nicht autorisiert" |
| Keine Admin-Rechte | 403 | "Keine Berechtigung für diese Aktion" |
| Server-Fehler | 500 | "Ein interner Fehler ist aufgetreten" |

### Flutter Error Handling

```dart
try {
  await _adminService.deleteUser(userId);
  // Erfolg
} on AuthException catch (e) {
  // Spezifische Fehlerbehandlung basierend auf e.type
} catch (e) {
  // Allgemeine Fehlerbehandlung
}
```

## Testing Strategy

### Unit Tests (C#)

- UserService.SoftDeleteUserAsync - Erfolgsfall
- UserService.SoftDeleteUserAsync - User nicht gefunden
- UserService.SoftDeleteUserAsync - User bereits gelöscht
- UserService.GetAllUsersAsync - Filterung ohne includeDeleted
- UserService.GetAllUsersAsync - Filterung mit includeDeleted

### Integration Tests (C#)

- AdminController.DeleteUser - Vollständiger Flow
- AdminController.GetAllUsers - Filterung gelöschter User

### Property-Based Tests (C#)

Verwendung von FsCheck für Property-Based Testing:

- **Property 1**: Für beliebige User-Daten, Soft-Delete setzt alle Felder korrekt
- **Property 2**: Für beliebige User-Mengen, Filterung funktioniert korrekt
- **Property 3**: Für beliebige Soft-Delete Operationen, Audit-Log ist vollständig

Konfiguration: Minimum 100 Iterationen pro Property-Test.

### Flutter Widget Tests

- UserManagementScreen - Löschen-Option im Menü
- UserManagementScreen - Bestätigungsdialog
- UserManagementScreen - Selbst-Löschung deaktiviert
- UserManagementScreen - Erfolgs-/Fehlermeldungen
