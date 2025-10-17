# Design Document

## Overview

Das Admin-Management-System erweitert die bestehende Zeiterfassung-App um rollenbasierte administrative Funktionen. Das Design folgt dem bestehenden Architekturmuster der App und integriert sich nahtlos in die vorhandene Navigation und das Authentifizierungssystem.

## Architecture

### High-Level Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Flutter App   │    │   n8n Backend   │    │   Database      │
│                 │    │                 │    │                 │
│ ┌─────────────┐ │    │ ┌─────────────┐ │    │ ┌─────────────┐ │
│ │ Admin UI    │ │◄──►│ │ Admin APIs  │ │◄──►│ │ Users Table │ │
│ └─────────────┘ │    │ └─────────────┘ │    │ │ + role col  │ │
│ ┌─────────────┐ │    │ ┌─────────────┐ │    │ └─────────────┘ │
│ │ Role Check  │ │◄──►│ │ Auth APIs   │ │    │                 │
│ └─────────────┘ │    │ └─────────────┘ │    │                 │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

### Role-Based Access Control

- **User Roles**: `admin`, `user`
- **Default Role**: `user` für neue Benutzer
- **Role Storage**: Neue Spalte `rolle` in der Mitarbeiter-Tabelle
- **Role Validation**: Sowohl Frontend als auch Backend prüfen Berechtigungen

## Components and Interfaces

### 1. Data Models

#### UserProfile Extension
```dart
class UserProfile {
  final String mitarbeiterId;
  final String vorname;
  final String nachname;
  final String rolle; // NEU: 'admin' oder 'user'
  final bool isActivated;
}
```

#### Admin-Specific Models
```dart
class AdminUser {
  final String id;
  final String vorname;
  final String nachname;
  final String rolle;
  final bool isActivated;
  final DateTime? lastLogin;
}

class PasswordResetRequest {
  final String userId;
  final String adminId;
}

class CreateUserRequest {
  final String vorname;
  final String nachname;
  final String rolle;
  final String adminId;
}
```

### 2. UI Components

#### MainScreen Extension
- **Conditional Tab**: Admin-Tab wird nur für Administratoren angezeigt
- **Tab Order**: Admin, Stempeln, Übersicht
- **Icon**: `Icons.admin_panel_settings` für Admin-Tab

#### AdminScreen
```dart
class AdminScreen extends StatefulWidget {
  // Hauptbildschirm für administrative Funktionen
  // - Benutzer-Übersicht
  // - Schnellaktionen (Passwort Reset, Benutzer anlegen)
  // - Statistiken (optional)
}
```

#### UserManagementScreen
```dart
class UserManagementScreen extends StatefulWidget {
  // Detaillierte Benutzerverwaltung
  // - Liste aller Benutzer
  // - Suchfunktion
  // - Benutzer-Details und Aktionen
}
```

#### CreateUserDialog
```dart
class CreateUserDialog extends StatefulWidget {
  // Modal für Benutzer-Erstellung
  // - Formular mit Validierung
  // - Rolle-Auswahl
  // - Temporäres Passwort anzeigen
}
```

### 3. Services

#### AdminService
```dart
class AdminService {
  Future<List<AdminUser>> getAllUsers();
  Future<bool> resetUserPassword(String userId);
  Future<CreateUserResponse> createUser(CreateUserRequest request);
  Future<bool> updateUserRole(String userId, String newRole);
}
```

#### RoleService
```dart
class RoleService {
  bool isAdmin(UserProfile? profile);
  bool canAccessAdminFeatures(UserProfile? profile);
  List<String> getAvailableRoles();
}
```

### 4. Backend APIs (n8n Workflows)

#### Get All Users Workflow
- **Endpoint**: `/webhook/admin/get-users`
- **Method**: POST
- **Auth**: Admin-Rolle erforderlich
- **Response**: Liste aller Benutzer mit Rollen

#### Reset Password Workflow
- **Endpoint**: `/webhook/admin/reset-password`
- **Method**: POST
- **Auth**: Admin-Rolle erforderlich
- **Input**: `userId`, `adminId`
- **Response**: Temporäres Passwort

#### Create User Workflow
- **Endpoint**: `/webhook/admin/create-user`
- **Method**: POST
- **Auth**: Admin-Rolle erforderlich
- **Input**: `vorname`, `nachname`, `rolle`
- **Response**: Benutzer-ID und temporäres Passwort

## Data Models

### Database Schema Extension

#### Mitarbeiter Table Update
```sql
ALTER TABLE mitarbeiter 
ADD COLUMN rolle VARCHAR(20) DEFAULT 'user';

-- Bestehende Admin-Benutzer aktualisieren
UPDATE mitarbeiter 
SET rolle = 'admin' 
WHERE mitarbeiter_id IN ('admin-001'); -- Beispiel
```

### API Response Updates

#### AuthResponse Extension
```json
{
  "success": true,
  "profile": {
    "mitarbeiterId": "user-001",
    "vorname": "Max",
    "nachname": "Mustermann",
    "rolle": "user",
    "isActivated": true
  }
}
```

## Error Handling

### Frontend Error Handling
- **Unauthorized Access**: Redirect zu Login mit Fehlermeldung
- **Insufficient Permissions**: Toast-Nachricht "Keine Berechtigung"
- **Network Errors**: Retry-Mechanismus mit Benutzer-Feedback
- **Validation Errors**: Inline-Validierung in Formularen

### Backend Error Handling
- **Role Validation**: HTTP 403 für unberechtigte Zugriffe
- **User Not Found**: HTTP 404 mit aussagekräftiger Nachricht
- **Database Errors**: HTTP 500 mit generischer Fehlermeldung
- **Duplicate Users**: HTTP 409 mit Hinweis auf bestehenden Benutzer

## Testing Strategy

### Unit Tests
- **RoleService**: Rolle-Validierung und Berechtigungsprüfung
- **AdminService**: API-Aufrufe und Datenverarbeitung
- **Data Models**: Serialisierung und Validierung

### Integration Tests
- **Admin Workflows**: End-to-End Tests für alle Admin-Funktionen
- **Role-Based Access**: Zugriffskontrolle in verschiedenen Szenarien
- **UI Navigation**: Tab-Anzeige basierend auf Benutzerrolle

### User Acceptance Tests
- **Admin Login**: Vollständiger Admin-Workflow
- **User Creation**: Neuen Benutzer anlegen und aktivieren
- **Password Reset**: Passwort zurücksetzen und neues Passwort testen
- **Permission Boundaries**: Versuche unberechtigter Zugriffe

## Security Considerations

### Authentication & Authorization
- **Double Validation**: Frontend und Backend prüfen Berechtigungen
- **Session Management**: Admin-Sessions haben kürzere Gültigkeit
- **Audit Logging**: Alle Admin-Aktionen werden protokolliert
- **Temporary Passwords**: Sichere Generierung und Übertragung

### Data Protection
- **Sensitive Data**: Passwörter werden nie im Klartext übertragen
- **User Privacy**: Minimale Datenexposition in Admin-Übersichten
- **Access Logs**: Protokollierung von Admin-Zugriffen
- **Role Changes**: Änderungen an Benutzerrollen werden geloggt

## Implementation Notes

### Phase 1: Core Infrastructure
1. Datenbank-Schema erweitern (rolle Spalte)
2. UserProfile Model aktualisieren
3. RoleService implementieren
4. Bestehende Auth-Workflows erweitern

### Phase 2: Admin UI
1. MainScreen um Admin-Tab erweitern
2. AdminScreen mit Grundfunktionen
3. Benutzer-Übersicht implementieren
4. Navigation und Berechtigungsprüfung

### Phase 3: Admin Functions
1. Passwort-Reset Funktionalität
2. Benutzer-Erstellung
3. Backend-Workflows für Admin-APIs
4. Error Handling und Validierung

### Phase 4: Polish & Security
1. Umfassende Tests
2. Security Audit
3. UI/UX Verbesserungen
4. Performance Optimierung