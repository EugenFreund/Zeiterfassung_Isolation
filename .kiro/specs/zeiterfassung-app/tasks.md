# Implementation Plan

- [x] 1. Flutter Projekt-Setup und Grundstruktur erstellen






  - Flutter Projekt initialisieren mit `flutter create`
  - Ordnerstruktur für Services, Widgets, Models erstellen
  - Abhängigkeiten in pubspec.yaml hinzufügen (geolocator, http, shared_preferences, provider)
  - _Requirements: 1.1, 6.1_

- [x] 2. Core Data Models und Enums implementieren


  - [x] 2.1 Dart Classes für TimeEntry und AppState definieren


    - TimeEntry Class mit allen erforderlichen Feldern und toJson() Methode erstellen
    - AppState Class für State Management mit copyWith() Methode definieren
    - ActionType und WorkStatus Enums implementieren
    - _Requirements: 1.4, 2.1, 3.3, 5.2_

  - [x] 2.2 Utility-Funktionen für Datenvalidierung erstellen


    - Timestamp-Formatierung in ISO-8601 mit DateTime implementieren
    - UUID-Generierung für lokale IDs mit uuid package
    - Validierungsfunktionen für TimeEntry-Daten
    - _Requirements: 1.4, 5.2_

- [x] 3. Service Layer implementieren


  - [x] 3.1 StorageService für lokale Datenpersistierung erstellen


    - SharedPreferences Wrapper-Funktionen implementieren
    - TimeEntry speichern/laden mit JSON Serialization
    - WorkStatus Persistierung implementieren
    - _Requirements: 4.1, 4.3_

  - [x] 3.2 GPSService für Standorterfassung implementieren


    - GPS-Berechtigungen mit permission_handler anfordern und prüfen
    - Aktuelle Koordinaten mit geolocator package abrufen
    - LocationData Class implementieren mit Error Handling
    - _Requirements: 7.1, 7.2, 7.3, 7.4_

  - [x] 3.3 NetworkService für Backend-Kommunikation erstellen


    - Webhook HTTP-Client mit http package implementieren
    - Internetverbindung mit connectivity_plus prüfen
    - Retry-Mechanismus mit exponential backoff implementieren
    - _Requirements: 5.1, 5.3, 4.4_

  - [x] 3.4 TimeService als Hauptkoordinator implementieren


    - Aktionen aufzeichnen und Services koordinieren
    - WorkStatus Management mit State Updates
    - Offline-zu-Online Synchronisation implementieren
    - _Requirements: 1.2, 2.1, 3.1, 4.2_

- [x] 4. State Management mit Provider einrichten



  - [x] 4.1 AppStateNotifier mit ChangeNotifier erstellen


    - AppStateNotifier Class mit ChangeNotifier implementieren
    - Alle State-Updates mit notifyListeners() behandeln
    - Initial State Setup mit persistiertem WorkStatus
    - _Requirements: 6.1, 4.1_

  - [x] 4.2 Provider Setup und State Loading implementieren


    - ChangeNotifierProvider für AppStateNotifier konfigurieren
    - Consumer Widgets für State-Zugriff in UI
    - State Persistence beim App-Start mit initState laden
    - _Requirements: 6.1, 4.1_


- [x] 5. UI Widgets entwickeln





  - [x] 5.1 ActionButton Widget implementieren

    - Wiederverwendbarer ElevatedButton mit ButtonSize enum und isEnabled
    - Material Design Styling für große und mittlere Buttons
    - onPressed VoidCallback-Handling

    - _Requirements: 6.2, 6.3_

  - [x] 5.2 MainScreen Widget erstellen

    - Scaffold mit dynamischer Button-Anzeige basierend auf WorkStatus
    - Consumer Widget für AppStateNotifier-Zugriff
    - AnimatedContainer für Button-Übergänge implementieren
    - _Requirements: 1.1, 1.3, 2.2, 3.2, 6.2, 6.3_

  - [x] 5.3 Loading und Error UI Widgets hinzufügen

    - CircularProgressIndicator während GPS-Abruf
    - SnackBar für GPS und Network-Probleme
    - Offline-Status mit Icon und Text-Indikator
    - _Requirements: 6.4, 7.3_

- [x] 6. App Integration und Workflow implementieren

  - [x] 6.1 Hauptapp-Logik in main.dart integrieren


    - MaterialApp mit ChangeNotifierProvider um MainScreen wrappen
    - Permissions beim App-Start mit initState anfordern
    - Background-Synchronisation mit Timer einrichten
    - _Requirements: 1.1, 7.2, 4.2_

  - [x] 6.2 Action-Handling für alle Zeiterfassungs-Buttons

    - "Kommen" Button Funktionalität mit GPS und Backend-Call
    - "Gehen" Button mit WorkStatus-Reset zu notStarted
    - "Pause starten/beenden" Toggle-Logik zwischen working und onBreak
    - _Requirements: 1.2, 2.1, 2.3, 3.1_



  - [x] 6.3 Offline-Synchronisation und Error Recovery

    - Pending Entries automatisch senden bei Verbindung mit connectivity_plus
    - Failed Entries Retry-Logik mit Timer
    - Network Status Monitoring und UI-Updates
    - _Requirements: 4.2, 4.4, 5.4_


- [x] 7. App-Konfiguration und Build-Setup



  - [x] 7.1 Umgebungskonfiguration implementieren


    - Mitarbeiter-ID Konfiguration in SharedPreferences
    - Backend-Webhook-URL als const String oder Environment Variable
    - Development/Production Build-Konfiguration mit --dart-define
    - _Requirements: 5.2_

  - [x] 7.2 Android und iOS Build-Konfiguration


    - Android Permissions in android/app/src/main/AndroidManifest.xml
    - iOS Permissions in ios/Runner/Info.plist
    - Build-Scripts für `flutter build apk` und `flutter build ios`
    - _Requirements: 7.2_

- [ ]* 8. Testing implementieren
  - [ ]* 8.1 Unit Tests für Services schreiben
    - StorageService Tests mit Mock SharedPreferences
    - GPSService Tests mit Mock geolocator
    - NetworkService Tests mit Mock http client
    - TimeService Tests mit Mock Dependencies
    - _Requirements: Alle Service-Requirements_

  - [ ]* 8.2 Integration Tests für Workflows erstellen
    - Kompletter Kommen-Gehen Workflow Test mit flutter_test
    - Offline-zu-Online Synchronisation Test
    - GPS Permission und Error Handling Test
    - _Requirements: 1.1-1.4, 2.1-2.4, 3.1-3.3, 4.1-4.4_