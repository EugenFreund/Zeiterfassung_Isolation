# Design Document: User Authentication & Profile Management

## Overview

Dieses Design-Dokument beschreibt die Implementierung eines User-Authentifizierungs- und Profilverwaltungssystems für die Zeiterfassungs-App. Das System ermöglicht es Benutzern, sich beim ersten Start zu registrieren, ihre Identität über ein Backend zu verifizieren und ein sicheres Passwort zu setzen. Das User-Profil wird lokal verschlüsselt gespeichert, während Passwörter im Backend gehasht werden.

### Hauptziele
- Lokale Speicherung von User-Profilen mit sicherer Verschlüsselung
- Backend-basierte Authentifizierung über Webhook
- Sichere Passwortverwaltung mit Hashing im Backend
- Nahtlose Integration in die bestehende App-Architektur
- Benutzerfreundlicher Onboarding-Flow

## Architecture

### High-Level Architecture

```mermaid
graph TB
    A[App Start] --> B{Profil vorhanden?}
    B -->|Nein| C[Welcome Screen]
    B -->|Ja| D[Main Screen]
    C --> E[User Input: Name + Initial PW]
    E --> F[Backend Verification]
    F -->|Erfolgreich| G[Password Setup Screen]
    F -->|Fehlgeschlagen| E
    G --> H[Neues Passwort setzen]
    H --> I[Backend: Hash & Save]
    I --> J[Lokales Profil erstellen]
    J --> D
```

### Architektur-Schichten

1. **Presentation Layer** (UI)
   - WelcomeScreen: Begrüßungsbildschirm für neue Benutzer
   - PasswordSetupScreen: Passwort-Setup nach Verifizierung
   - Routing-Logik basierend auf Profil-Status

2. **Business Logic Layer**
   - AuthService: Authentifizierungs-Logik und Backend-Kommunikation
   - ProfileService: Profilverwaltung und lokale Speicherung
   - PasswordValidator: Validierung von Passwortstärke

3. **Data Layer**
   - SecureStorageService: Verschlüsselte lokale Speicherung
   - NetworkService: Erweitert für Auth-Endpoints
   - UserProfile Model: Datenmodell für User-Profil

## Components and Interfaces

### 1. Data Models

#### UserProfile
```dart
class UserProfile {
  final String userId;
  final String firstName;
  final String lastName;
  final String email; // Optional, falls vom Backend bereitgestellt
  final DateTime createdAt;
  
  UserProfile({
    required this.userId,
    required this.firstName,
    required this.lastName,
    this.email,
    required this.createdAt,
  });
  
  Map<String, dynamic> toJson();
  factory UserProfile.fromJson(Map<String, dynamic> json);
}
```

#### AuthRequest
```dart
class AuthRequest {
  final String firstName;
  final String lastName;
  final String initialPassword;
  
  AuthRequest({
    required this.firstName,
    required this.lastName,
    required this.initialPassword,
  });
  
  Map<String, dynamic> toJson();
}
```

#### AuthResponse
```dart
class AuthResponse {
  final bool success;
  final String? userId;
  final String? email;
  final String? errorMessage;
  
  AuthResponse({
    required this.success,
    this.userId,
    this.email,
    this.errorMessage,
  });
  
  factory AuthResponse.fromJson(Map<String, dynamic> json);
}
```

#### PasswordSetupRequest
```dart
class PasswordSetupRequest {
  final String userId;
  final String newPassword;
  
  PasswordSetupRequest({
    required this.userId,
    required this.newPassword,
  });
  
  Map<String, dynamic> toJson();
}
```

### 2. Services

#### SecureStorageService
Erweitert die bestehende Storage-Funktionalität mit verschlüsselter Speicherung.

```dart
class SecureStorageService {
  final FlutterSecureStorage _secureStorage;
  
  // Speichert User-Profil verschlüsselt
  Future<void> saveUserProfile(UserProfile profile);
  
  // Lädt User-Profil
  Future<UserProfile?> getUserProfile();
  
  // Löscht User-Profil
  Future<void> deleteUserProfile();
  
  // Prüft ob Profil existiert
  Future<bool> hasUserProfile();
}
```

**Design-Entscheidung:** Verwendung von `flutter_secure_storage` für plattformübergreifende verschlüsselte Speicherung (Keychain auf iOS, KeyStore auf Android).

#### AuthService
Verwaltet die Authentifizierungs-Logik und Backend-Kommunikation.

```dart
class AuthService {
  final NetworkService _networkService;
  final SecureStorageService _secureStorageService;
  
  // Verifiziert Benutzer über Backend
  Future<AuthResponse> verifyUser(AuthRequest request);
  
  // Setzt neues Passwort im Backend
  Future<bool> setPassword(PasswordSetupRequest request);
  
  // Erstellt lokales User-Profil nach erfolgreicher Auth
  Future<void> createLocalProfile(UserProfile profile);
  
  // Logout: Löscht lokales Profil
  Future<void> logout();
}
```

#### ProfileService
Verwaltet das lokale User-Profil.

```dart
class ProfileService {
  final SecureStorageService _secureStorageService;
  
  // Lädt aktuelles Profil
  Future<UserProfile?> getCurrentProfile();
  
  // Aktualisiert Profil
  Future<void> updateProfile(UserProfile profile);
  
  // Prüft ob Profil existiert
  Future<bool> isProfileSetup();
}
```

#### PasswordValidator
Validiert Passwortstärke und -anforderungen.

```dart
class PasswordValidator {
  // Validiert Passwortstärke
  static ValidationResult validate(String password);
  
  // Prüft Mindestlänge (8 Zeichen)
  static bool hasMinLength(String password);
  
  // Prüft auf Groß- und Kleinbuchstaben
  static bool hasMixedCase(String password);
  
  // Prüft auf Zahlen
  static bool hasNumbers(String password);
  
  // Gibt Feedback zur Passwortstärke
  static String getStrengthFeedback(String password);
}

class ValidationResult {
  final bool isValid;
  final List<String> errors;
  final PasswordStrength strength;
}

enum PasswordStrength { weak, medium, strong }
```

### 3. UI Components

#### WelcomeScreen
Begrüßungsbildschirm für neue Benutzer.

**Features:**
- Eingabefelder für Vorname, Nachname, Initial-Passwort
- Validierung der Eingaben
- Loading-Indikator während Backend-Verifizierung
- Fehleranzeige bei fehlgeschlagener Verifizierung

**State Management:** Verwendet Provider für Zustandsverwaltung

#### PasswordSetupScreen
Bildschirm zum Setzen eines neuen Passworts.

**Features:**
- Eingabefelder für "Neues Passwort" und "Passwort bestätigen"
- Echtzeit-Validierung der Passwortstärke
- Visuelles Feedback zur Passwortstärke (Farb-Indikator)
- Anzeige von Validierungsfehlern
- Loading-Indikator während Passwort-Speicherung

#### AuthStateNotifier
Provider für Authentifizierungs-Zustand.

```dart
class AuthStateNotifier extends ChangeNotifier {
  final AuthService _authService;
  final ProfileService _profileService;
  
  AuthState _state = AuthState.initial();
  AuthState get state => _state;
  
  // Initialisiert Auth-State (prüft ob Profil existiert)
  Future<void> initialize();
  
  // Verifiziert Benutzer
  Future<void> verifyUser(String firstName, String lastName, String initialPassword);
  
  // Setzt neues Passwort
  Future<void> setupPassword(String password);
  
  // Logout
  Future<void> logout();
}

class AuthState {
  final bool isAuthenticated;
  final UserProfile? profile;
  final bool isLoading;
  final String? error;
  final AuthStep currentStep;
}

enum AuthStep {
  checkingProfile,    // Prüft ob Profil existiert
  welcome,            // Begrüßungsbildschirm
  verifying,          // Backend-Verifizierung läuft
  passwordSetup,      // Passwort-Setup
  authenticated       // Erfolgreich authentifiziert
}
```

### 4. Routing & Navigation

#### App-Start-Flow
```dart
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthStateNotifier(...)),
        ChangeNotifierProvider(create: (_) => AppStateNotifier(...)),
      ],
      child: MaterialApp(
        home: AuthGate(), // Entscheidet basierend auf Auth-Status
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AuthStateNotifier>(
      builder: (context, authState, _) {
        switch (authState.state.currentStep) {
          case AuthStep.checkingProfile:
            return LoadingScreen();
          case AuthStep.welcome:
            return WelcomeScreen();
          case AuthStep.passwordSetup:
            return PasswordSetupScreen();
          case AuthStep.authenticated:
            return MainScreen();
          default:
            return WelcomeScreen();
        }
      },
    );
  }
}
```

## Data Models

### Lokale Speicherung (SecureStorage)

**Key:** `user_profile`
**Format:** JSON (verschlüsselt)
```json
{
  "userId": "12345",
  "firstName": "Max",
  "lastName": "Mustermann",
  "email": "max@example.com",
  "createdAt": "2025-10-06T10:00:00Z"
}
```

### Backend API Contracts

#### 1. User Verification Endpoint

**Request:**
```http
POST /webhook/verify-user
Content-Type: application/json
X-API-Key: <api-key>

{
  "firstName": "Max",
  "lastName": "Mustermann",
  "initialPassword": "initial123"
}
```

**Response (Success):**
```json
{
  "success": true,
  "userId": "12345",
  "email": "max@example.com"
}
```

**Response (Failure):**
```json
{
  "success": false,
  "errorMessage": "Benutzer nicht gefunden oder falsches Initial-Passwort"
}
```

#### 2. Password Setup Endpoint

**Request:**
```http
POST /webhook/set-password
Content-Type: application/json
X-API-Key: <api-key>

{
  "userId": "12345",
  "newPassword": "SecurePass123"
}
```

**Response (Success):**
```json
{
  "success": true,
  "message": "Passwort erfolgreich gesetzt"
}
```

**Response (Failure):**
```json
{
  "success": false,
  "errorMessage": "Passwort entspricht nicht den Anforderungen"
}
```

### Backend-Implementierung (Hinweise)

Das Backend sollte folgende Sicherheitsmaßnahmen implementieren:

1. **Password Hashing:**
   - Verwendung von bcrypt, Argon2 oder PBKDF2
   - Salt pro Benutzer
   - Mindestens 10 Runden (bcrypt) oder äquivalent

2. **Datenbank-Schema:**
```sql
CREATE TABLE users (
  id VARCHAR(255) PRIMARY KEY,
  first_name VARCHAR(255) NOT NULL,
  last_name VARCHAR(255) NOT NULL,
  email VARCHAR(255),
  password_hash VARCHAR(255) NOT NULL,
  initial_password_hash VARCHAR(255),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);
```

3. **Rate Limiting:**
   - Maximal 5 Verifizierungsversuche pro IP/Stunde
   - Exponential Backoff bei fehlgeschlagenen Versuchen

## Error Handling

### Error Types

```dart
enum AuthErrorType {
  networkError,           // Keine Internetverbindung
  serverError,            // Backend-Fehler (5xx)
  invalidCredentials,     // Falsche Credentials
  userNotFound,           // Benutzer existiert nicht
  weakPassword,           // Passwort zu schwach
  passwordMismatch,       // Passwörter stimmen nicht überein
  unknown                 // Unbekannter Fehler
}

class AuthException implements Exception {
  final AuthErrorType type;
  final String message;
  final dynamic originalError;
  
  AuthException(this.type, this.message, [this.originalError]);
}
```

### Error Handling Strategy

1. **Network Errors:**
   - Zeige benutzerfreundliche Meldung: "Keine Internetverbindung"
   - Biete Retry-Option an
   - Logge technische Details für Debugging

2. **Validation Errors:**
   - Zeige spezifische Fehlermeldungen bei Eingabefeldern
   - Highlight fehlerhafte Felder
   - Gebe konkrete Hinweise zur Behebung

3. **Backend Errors:**
   - Parse Backend-Fehlermeldungen
   - Zeige benutzerfreundliche Übersetzung
   - Fallback auf generische Meldung bei unbekannten Fehlern

4. **Logging:**
   - Verwende strukturiertes Logging (z.B. logger package)
   - Logge alle Fehler mit Kontext
   - Keine sensiblen Daten (Passwörter) loggen

### User Feedback

```dart
class ErrorMessageMapper {
  static String getUserMessage(AuthException error) {
    switch (error.type) {
      case AuthErrorType.networkError:
        return 'Keine Internetverbindung. Bitte prüfe deine Netzwerkeinstellungen.';
      case AuthErrorType.invalidCredentials:
        return 'Die eingegebenen Daten sind nicht korrekt. Bitte überprüfe deine Eingaben.';
      case AuthErrorType.userNotFound:
        return 'Benutzer nicht gefunden. Bitte wende dich an deinen Administrator.';
      case AuthErrorType.weakPassword:
        return 'Das Passwort ist zu schwach. Es muss mindestens 8 Zeichen lang sein und Groß-/Kleinbuchstaben sowie Zahlen enthalten.';
      case AuthErrorType.passwordMismatch:
        return 'Die Passwörter stimmen nicht überein.';
      default:
        return 'Ein Fehler ist aufgetreten. Bitte versuche es erneut.';
    }
  }
}
```

## Testing Strategy

### Unit Tests

1. **PasswordValidator Tests:**
   - Test Mindestlänge
   - Test Groß-/Kleinbuchstaben
   - Test Zahlen
   - Test Sonderzeichen (optional)
   - Test Feedback-Generierung

2. **AuthService Tests:**
   - Mock NetworkService
   - Test erfolgreiche Verifizierung
   - Test fehlgeschlagene Verifizierung
   - Test Netzwerkfehler
   - Test Passwort-Setup

3. **ProfileService Tests:**
   - Mock SecureStorageService
   - Test Profil-Speicherung
   - Test Profil-Laden
   - Test Profil-Löschen

4. **Model Tests:**
   - Test JSON Serialisierung/Deserialisierung
   - Test Validierung

### Integration Tests

1. **Auth Flow Tests:**
   - Test kompletter Onboarding-Flow
   - Test Navigation zwischen Screens
   - Test State-Management

2. **Storage Tests:**
   - Test verschlüsselte Speicherung
   - Test Persistenz über App-Neustarts

### Widget Tests

1. **WelcomeScreen Tests:**
   - Test Eingabevalidierung
   - Test Button-States
   - Test Fehleranzeige

2. **PasswordSetupScreen Tests:**
   - Test Passwortstärke-Anzeige
   - Test Validierung
   - Test Passwort-Matching

### E2E Tests

1. **Happy Path:**
   - Neuer Benutzer öffnet App
   - Gibt Daten ein
   - Verifizierung erfolgreich
   - Setzt Passwort
   - Landet auf Main Screen

2. **Error Scenarios:**
   - Falsche Credentials
   - Netzwerkfehler
   - Schwaches Passwort

## Security Considerations

### Client-Side Security

1. **Secure Storage:**
   - Verwendung von flutter_secure_storage
   - Verschlüsselung über Plattform-APIs (Keychain/KeyStore)
   - Keine sensiblen Daten in SharedPreferences

2. **Password Handling:**
   - Passwörter niemals im Klartext speichern
   - Passwörter nicht loggen
   - Passwort-Felder mit obscureText

3. **Network Security:**
   - HTTPS für alle Backend-Kommunikation
   - Certificate Pinning (optional, für höhere Sicherheit)
   - API-Key im Header, nicht in URL

### Backend Security

1. **Password Storage:**
   - Hashing mit bcrypt/Argon2
   - Unique Salt pro Benutzer
   - Mindestens 10 Runden

2. **API Security:**
   - API-Key Validierung
   - Rate Limiting
   - Input Validation
   - SQL Injection Prevention

3. **Audit Logging:**
   - Logge alle Auth-Versuche
   - Logge Passwort-Änderungen
   - Monitoring für verdächtige Aktivitäten

## Dependencies

### Neue Dependencies

```yaml
dependencies:
  # Secure Storage
  flutter_secure_storage: ^9.0.0
  
  # Logging
  logger: ^2.0.0
```

### Bestehende Dependencies (werden erweitert)
- `http`: Für Backend-Kommunikation
- `provider`: Für State Management
- `shared_preferences`: Für nicht-sensible Daten

## Migration & Rollout

### Phase 1: Implementierung
1. Implementiere Data Models
2. Implementiere Services (SecureStorage, Auth, Profile)
3. Implementiere UI Components
4. Implementiere Routing-Logik

### Phase 2: Testing
1. Unit Tests
2. Widget Tests
3. Integration Tests
4. E2E Tests

### Phase 3: Backend-Integration
1. Backend-Endpoints implementieren
2. API-Contracts testen
3. End-to-End Testing mit echtem Backend

### Phase 4: Rollout
1. Beta-Testing mit ausgewählten Benutzern
2. Feedback sammeln und Anpassungen vornehmen
3. Production Rollout

## Performance Considerations

1. **Startup Performance:**
   - Profil-Check sollte < 100ms dauern
   - Lazy Loading von Auth-Screens

2. **Network Performance:**
   - Timeout für Backend-Requests: 10 Sekunden
   - Retry-Mechanismus mit Exponential Backoff

3. **Storage Performance:**
   - SecureStorage-Zugriffe sind asynchron
   - Caching von Profil-Daten im Memory

## Accessibility

1. **Screen Reader Support:**
   - Semantics für alle Eingabefelder
   - Aussagekräftige Labels

2. **Keyboard Navigation:**
   - Tab-Order für Eingabefelder
   - Enter-Taste zum Absenden

3. **Visual Accessibility:**
   - Ausreichender Kontrast
   - Skalierbare Schriftgrößen
   - Fehler nicht nur durch Farbe kennzeichnen

## Future Enhancements

1. **Biometric Authentication:**
   - Face ID / Touch ID Support
   - Schnellerer Login für wiederkehrende Benutzer

2. **Password Reset:**
   - Passwort-Vergessen-Flow
   - Email-basierte Verifizierung

3. **Multi-Factor Authentication:**
   - SMS/Email-basierte 2FA
   - TOTP-Support

4. **Session Management:**
   - Token-basierte Sessions
   - Auto-Logout nach Inaktivität

5. **Profile Sync:**
   - Cloud-Backup von Profildaten
   - Multi-Device Support
