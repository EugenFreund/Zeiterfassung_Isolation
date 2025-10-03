# Design Document

## Overview

Die Zeiterfassungs-App ist eine plattformübergreifende mobile Anwendung für Android und iOS, entwickelt mit Flutter. Die App bietet eine minimalistische Benutzeroberfläche für die Zeiterfassung mit automatischer GPS-Erfassung und Offline-Funktionalität.

## Architecture

### High-Level Architecture

```mermaid
graph TB
    UI[Flutter UI Layer - Widgets]
    SM[State Management - Provider/Riverpod]
    SL[Service Layer]
    DL[Data Layer]
    
    UI --> SM
    SM --> SL
    SL --> DL
    
    subgraph Services
        TS[TimeService]
        GS[GPSService]
        NS[NetworkService]
        SS[StorageService]
    end
    
    subgraph Data
        LS[Local Storage - SharedPreferences/Hive]
        API[Backend Webhook API]
    end
    
    SL --> Services
    DL --> Data
```

### Technology Stack

- **Framework:** Flutter (Cross-platform)
- **State Management:** Provider oder Riverpod
- **Local Storage:** SharedPreferences + Hive für komplexe Daten
- **GPS:** geolocator package
- **Network:** http package mit Retry-Logik
- **Permissions:** permission_handler package

## Components and Interfaces

### UI Components

#### MainScreen Widget
- **Zweck:** Hauptbildschirm mit Zeiterfassungs-Buttons
- **State:** Aktueller Arbeitsstatus (nicht_gestartet, arbeitet, pause)
- **Verhalten:** 
  - Zeigt großen "Kommen" Button im Ausgangszustand
  - Animiert Button-Übergänge bei Statuswechsel mit AnimatedContainer
  - Zeigt "Gehen" und "Pause starten/beenden" Buttons nach "Kommen"

#### ActionButton Widget
- **Properties:** 
  - `title: String` - Button-Text
  - `onPressed: VoidCallback` - Callback-Funktion
  - `size: ButtonSize` - Button-Größe (large/medium)
  - `isEnabled: bool` - Aktiviert-Status
- **Styling:** Material Design mit Custom Shapes, AnimatedContainer für Übergänge

### Service Interfaces

#### TimeService
```dart
abstract class TimeService {
  Future<void> recordAction(ActionType action);
  String getCurrentTimestamp();
  Future<WorkStatus> getWorkStatus();
}

enum ActionType { kommen, gehen, pauseStart, pauseEnd }
enum WorkStatus { notStarted, working, onBreak }
```

#### GPSService
```dart
abstract class GPSService {
  Future<LocationData> getCurrentLocation();
  Future<bool> requestPermissions();
  Future<bool> isLocationEnabled();
}

class LocationData {
  final String latitude;
  final String longitude;
  
  LocationData({required this.latitude, required this.longitude});
}
```

#### NetworkService
```dart
abstract class NetworkService {
  Future<bool> sendTimeEntry(TimeEntry entry);
  Future<bool> isConnected();
  Future<void> retryFailedEntries();
}
```

#### StorageService
```dart
abstract class StorageService {
  Future<void> saveTimeEntry(TimeEntry entry);
  Future<List<TimeEntry>> getPendingEntries();
  Future<void> removePendingEntry(String id);
  Future<WorkStatus> getWorkStatus();
  Future<void> setWorkStatus(WorkStatus status);
}
```

## Data Models

### TimeEntry Model
```dart
class TimeEntry {
  final String id; // Lokale UUID für Offline-Verwaltung
  final String timestamp; // ISO-8601 Format
  final ActionType aktion;
  final String latitude;
  final String longitude;
  final String mitarbeiterId;
  final bool synced; // Lokaler Status für Synchronisation

  TimeEntry({
    required this.id,
    required this.timestamp,
    required this.aktion,
    required this.latitude,
    required this.longitude,
    required this.mitarbeiterId,
    this.synced = false,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp,
    'aktion': aktion.name,
    'latitude': latitude,
    'longitude': longitude,
    'mitarbeiter_id': mitarbeiterId,
  };
}
```

### App State Model (Provider/Riverpod)
```dart
class AppState {
  final WorkStatus workStatus;
  final LocationData? currentLocation;
  final bool isLoading;
  final String? error;
  final List<TimeEntry> pendingEntries;

  AppState({
    this.workStatus = WorkStatus.notStarted,
    this.currentLocation,
    this.isLoading = false,
    this.error,
    this.pendingEntries = const [],
  });

  AppState copyWith({
    WorkStatus? workStatus,
    LocationData? currentLocation,
    bool? isLoading,
    String? error,
    List<TimeEntry>? pendingEntries,
  }) => AppState(
    workStatus: workStatus ?? this.workStatus,
    currentLocation: currentLocation ?? this.currentLocation,
    isLoading: isLoading ?? this.isLoading,
    error: error ?? this.error,
    pendingEntries: pendingEntries ?? this.pendingEntries,
  );
}
```

## Error Handling

### GPS Errors
- **Berechtigung verweigert:** Zeige Berechtigungs-Dialog mit Anleitung
- **GPS deaktiviert:** Zeige Aufforderung GPS zu aktivieren
- **Timeout:** Verwende letzten bekannten Standort oder zeige Fehler

### Network Errors
- **Keine Verbindung:** Speichere Eintrag lokal, zeige Offline-Indikator
- **Server-Fehler:** Retry-Mechanismus mit exponential backoff
- **Timeout:** Markiere als fehlgeschlagen, versuche später erneut

### Storage Errors
- **Speicher voll:** Zeige Warnung, lösche alte synchronisierte Einträge
- **Korrupte Daten:** Fallback auf Default-Werte, logge Fehler

## Testing Strategy

### Unit Tests
- Service-Layer Funktionen (TimeService, GPSService, etc.)
- Utility-Funktionen (Timestamp-Formatierung, Validierung)
- State Management (Reducer-Funktionen)

### Integration Tests
- Offline-zu-Online Synchronisation
- GPS-Berechtigung und Standortabruf
- Backend-Kommunikation mit Mock-Server

### E2E Tests
- Kompletter Arbeitsablauf (Kommen → Pause → Gehen)
- Offline-Szenario mit späterer Synchronisation
- Fehlerbehandlung bei GPS-Problemen

## Implementation Details

### Offline-First Approach
1. Alle Aktionen werden zuerst lokal gespeichert
2. Bei verfügbarer Internetverbindung sofortige Synchronisation
3. Background-Synchronisation bei Verbindungswiederherstellung
4. Retry-Mechanismus für fehlgeschlagene Übertragungen

### State Persistence
- Arbeitsstatus wird in AsyncStorage persistiert
- Ausstehende Einträge werden lokal gespeichert
- App-Neustart stellt letzten Zustand wieder her

### Animation und UX
- Smooth Transitions zwischen Button-Zuständen
- Loading-Indikatoren während GPS-Abruf
- Haptic Feedback bei Button-Interaktionen
- Visuelle Bestätigung erfolgreicher Aktionen

### Security Considerations
- Mitarbeiter-ID wird sicher in der App konfiguriert
- HTTPS für alle Backend-Kommunikation
- Lokale Daten werden verschlüsselt gespeichert
- GPS-Daten werden nur für Zeiterfassung verwendet

### Performance Optimizations
- Lazy Loading von Services
- Minimale Re-Renders durch optimierte State-Updates
- Efficient AsyncStorage-Operationen
- Background-Synchronisation ohne UI-Blockierung

## Deployment und Distribution

### Mobile App Distribution
- **Android:** APK/AAB-Datei für direkte Installation oder Google Play Store
- **iOS:** IPA-Datei für Enterprise Distribution oder Apple App Store
- **Development:** Flutter CLI für lokale Builds

### Build Process
- **Android:** `flutter build apk` oder `flutter build appbundle`
- **iOS:** `flutter build ios` mit Xcode für Signing
- **Cross-Platform:** Codemagic oder GitHub Actions für CI/CD

### Configuration Management
- Mitarbeiter-ID wird bei App-Installation/Setup konfiguriert
- Backend-Webhook-URL als Umgebungsvariable
- Build-spezifische Konfiguration (Development/Production)

### Backend Requirements
- Webhook-Endpoint muss HTTPS unterstützen
- JSON-Format wie spezifiziert akzeptieren
- Keine spezielle Hosting-Anforderung für die App selbst