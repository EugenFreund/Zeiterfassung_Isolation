# Requirements Document

## Introduction

Diese Spezifikation beschreibt die Implementierung eines Admin-Management-Systems für die Zeiterfassung-App. Das System erweitert die bestehende Anwendung um administrative Funktionen, die nur für Benutzer mit Admin-Rolle verfügbar sind. Dazu gehört die Erweiterung des Datenmodells um Benutzerrollen, eine neue Admin-Oberfläche und verschiedene Verwaltungsfunktionen.

## Requirements

### Requirement 1

**User Story:** Als System-Administrator möchte ich eine Rolle zugewiesen bekommen, damit ich administrative Funktionen nutzen kann

#### Acceptance Criteria

1. WHEN das System einen Benutzer authentifiziert THEN SHALL das System die Benutzerrolle aus der Datenbank laden
2. WHEN ein Benutzer die Rolle "admin" hat THEN SHALL das System administrative Funktionen freischalten
3. WHEN ein Benutzer die Rolle "user" hat THEN SHALL das System nur Standard-Funktionen anzeigen
4. IF ein Benutzer keine Rolle zugewiesen hat THEN SHALL das System standardmäßig die Rolle "user" verwenden

### Requirement 2

**User Story:** Als Administrator möchte ich eine Admin-Kachel in der Hauptnavigation sehen, damit ich schnell auf administrative Funktionen zugreifen kann

#### Acceptance Criteria

1. WHEN ein Administrator sich anmeldet THEN SHALL das System eine "Admin" Kachel links von der "Stempeln" Kachel anzeigen
2. WHEN ein normaler Benutzer sich anmeldet THEN SHALL das System keine Admin-Kachel anzeigen
3. WHEN auf die Admin-Kachel geklickt wird THEN SHALL das System zur Admin-Übersicht navigieren
4. WHEN die Admin-Kachel angezeigt wird THEN SHALL sie ein eindeutiges Admin-Icon verwenden

### Requirement 3

**User Story:** Als Administrator möchte ich Benutzerpasswörter zurücksetzen können, damit ich Benutzern bei vergessenen Passwörtern helfen kann

#### Acceptance Criteria

1. WHEN ein Administrator die Passwort-Reset-Funktion aufruft THEN SHALL das System eine Liste aller Benutzer anzeigen
2. WHEN ein Administrator einen Benutzer für Passwort-Reset auswählt THEN SHALL das System eine Bestätigung anfordern
3. WHEN der Administrator den Reset bestätigt THEN SHALL das System das Benutzerpasswort auf ein temporäres Passwort zurücksetzen
4. WHEN das Passwort erfolgreich zurückgesetzt wurde THEN SHALL das System eine Erfolgsmeldung mit dem temporären Passwort anzeigen
5. WHEN der Passwort-Reset fehlschlägt THEN SHALL das System eine aussagekräftige Fehlermeldung anzeigen

### Requirement 4

**User Story:** Als Administrator möchte ich neue Benutzer anlegen können, damit ich das Team erweitern kann

#### Acceptance Criteria

1. WHEN ein Administrator die Benutzer-Anlegen-Funktion aufruft THEN SHALL das System ein Formular mit Vorname, Nachname und Rolle anzeigen
2. WHEN der Administrator alle Pflichtfelder ausfüllt THEN SHALL das System den "Anlegen" Button aktivieren
3. WHEN der Administrator einen neuen Benutzer anlegt THEN SHALL das System ein temporäres Passwort generieren
4. WHEN der Benutzer erfolgreich angelegt wurde THEN SHALL das System eine Bestätigung mit Anmeldedaten anzeigen
5. WHEN die Benutzer-Erstellung fehlschlägt THEN SHALL das System eine aussagekräftige Fehlermeldung anzeigen
6. IF ein Benutzer mit gleichen Namen bereits existiert THEN SHALL das System eine Warnung anzeigen

### Requirement 5

**User Story:** Als Administrator möchte ich eine Übersicht aller Benutzer sehen, damit ich das Team verwalten kann

#### Acceptance Criteria

1. WHEN ein Administrator die Benutzer-Übersicht öffnet THEN SHALL das System alle Benutzer mit Name, Rolle und Status anzeigen
2. WHEN die Benutzerliste geladen wird THEN SHALL das System Administratoren und normale Benutzer unterschiedlich kennzeichnen
3. WHEN ein Benutzer in der Liste ausgewählt wird THEN SHALL das System Aktionen wie "Passwort zurücksetzen" anbieten
4. WHEN die Benutzerliste leer ist THEN SHALL das System eine entsprechende Meldung anzeigen

### Requirement 6

**User Story:** Als System möchte ich die Benutzerrolle in allen API-Responses einschließen, damit die App rollenbasierte Funktionen anzeigen kann

#### Acceptance Criteria

1. WHEN ein Benutzer sich anmeldet THEN SHALL das Backend die Benutzerrolle in der AuthResponse zurückgeben
2. WHEN die Benutzerrolle abgerufen wird THEN SHALL das Backend zwischen "admin" und "user" unterscheiden
3. WHEN ein neuer Benutzer angelegt wird THEN SHALL das Backend eine Standardrolle "user" zuweisen
4. WHEN die Rolle eines Benutzers geändert wird THEN SHALL das Backend die Änderung in der Datenbank speichern

### Requirement 7

**User Story:** Als Administrator möchte ich eine sichere Admin-Oberfläche haben, damit nur autorisierte Personen administrative Funktionen nutzen können

#### Acceptance Criteria

1. WHEN ein Benutzer ohne Admin-Rolle versucht auf Admin-Funktionen zuzugreifen THEN SHALL das System den Zugriff verweigern
2. WHEN administrative Aktionen ausgeführt werden THEN SHALL das System die Admin-Berechtigung erneut prüfen
3. WHEN ein Admin-API-Call gemacht wird THEN SHALL das Backend die Benutzerrolle validieren
4. WHEN ein nicht-autorisierter Zugriff erkannt wird THEN SHALL das System eine Fehlermeldung anzeigen

### Requirement 8

**User Story:** Als Administrator möchte ich Feedback zu meinen Aktionen erhalten, damit ich weiß ob Operationen erfolgreich waren

#### Acceptance Criteria

1. WHEN eine administrative Aktion erfolgreich ausgeführt wird THEN SHALL das System eine Erfolgsmeldung anzeigen
2. WHEN eine administrative Aktion fehlschlägt THEN SHALL das System eine detaillierte Fehlermeldung anzeigen
3. WHEN längere Operationen ausgeführt werden THEN SHALL das System einen Ladezustand anzeigen
4. WHEN kritische Aktionen ausgeführt werden THEN SHALL das System eine Bestätigung anfordern