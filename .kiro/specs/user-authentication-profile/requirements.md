# Requirements Document

## Einführung

Dieses Feature implementiert ein vollständiges User-Authentifizierungs- und Profilverwaltungssystem für die Zeiterfassungs-App. Aktuell wird die User-ID über Build-Konfigurationen gesetzt, was unpraktisch und unsicher ist. Das neue System ermöglicht es Benutzern, sich beim ersten Start der App mit ihren Daten zu registrieren, ihre Identität über ein Initial-Passwort zu verifizieren und ein sicheres Passwort zu setzen. Das Profil wird lokal in der App gespeichert, während die Authentifizierung über das Backend erfolgt. Passwörter werden im Backend gehasht gespeichert, sodass sie für Administratoren nicht lesbar sind.

## Requirements

### Requirement 1: Lokale Profilverwaltung

**User Story:** Als Benutzer möchte ich, dass mein Profil lokal in der App gespeichert wird, damit ich nicht bei jedem App-Start meine Daten neu eingeben muss.

#### Acceptance Criteria

1. WHEN die App gestartet wird THEN SHALL das System prüfen, ob ein lokales User-Profil existiert
2. IF ein User-Profil existiert THEN SHALL das System direkt zur Hauptansicht navigieren
3. IF kein User-Profil existiert THEN SHALL das System zum Begrüßungsbildschirm navigieren
4. WHEN ein User-Profil gespeichert wird THEN SHALL das System mindestens User-ID, Vorname, Nachname und verschlüsselte Authentifizierungsdaten speichern
5. WHEN die App deinstalliert wird THEN SHALL das lokale User-Profil gelöscht werden

### Requirement 2: Begrüßungsbildschirm und Erstregistrierung

**User Story:** Als neuer Benutzer möchte ich beim ersten Start der App nach meinen Daten gefragt werden, damit ich mein Profil einrichten kann.

#### Acceptance Criteria

1. WHEN kein lokales Profil existiert THEN SHALL das System einen Begrüßungsbildschirm anzeigen
2. WHEN der Begrüßungsbildschirm angezeigt wird THEN SHALL das System Eingabefelder für Vorname, Nachname und Initial-Passwort bereitstellen
3. WHEN der Benutzer Daten eingibt THEN SHALL das System die Eingaben validieren (nicht leer, minimale Länge)
4. WHEN alle Pflichtfelder ausgefüllt sind THEN SHALL das System einen "Weiter"-Button aktivieren
5. WHEN der Benutzer auf "Weiter" klickt THEN SHALL das System die Daten zur Backend-Verifizierung senden

### Requirement 3: Backend-Verifizierung über Webhook

**User Story:** Als System möchte ich die Benutzeridentität über das Backend verifizieren, damit nur autorisierte Benutzer Zugang erhalten.

#### Acceptance Criteria

1. WHEN die App Benutzerdaten zur Verifizierung sendet THEN SHALL das System einen Webhook-Request mit Vorname, Nachname und Initial-Passwort an das Backend senden
2. WHEN das Backend antwortet THEN SHALL das System prüfen, ob der Benutzer existiert und das Initial-Passwort korrekt ist
3. IF die Verifizierung erfolgreich ist THEN SHALL das Backend die User-ID und Profildaten zurückgeben
4. IF die Verifizierung fehlschlägt THEN SHALL das System eine Fehlermeldung anzeigen und den Benutzer zur erneuten Eingabe auffordern
5. WHEN die Netzwerkverbindung fehlschlägt THEN SHALL das System eine entsprechende Fehlermeldung anzeigen
6. WHEN die Backend-Antwort ungültig ist THEN SHALL das System einen Fehler loggen und eine Benutzerfreundliche Meldung anzeigen

### Requirement 4: Passwort-Setup nach erfolgreicher Verifizierung

**User Story:** Als verifizierter Benutzer möchte ich nach der ersten Anmeldung ein neues, sicheres Passwort setzen, damit mein Account geschützt ist.

#### Acceptance Criteria

1. WHEN die Backend-Verifizierung erfolgreich ist THEN SHALL das System zum Passwort-Setup-Bildschirm navigieren
2. WHEN der Passwort-Setup-Bildschirm angezeigt wird THEN SHALL das System Eingabefelder für "Neues Passwort" und "Passwort bestätigen" bereitstellen
3. WHEN der Benutzer ein Passwort eingibt THEN SHALL das System die Passwortstärke validieren (mindestens 8 Zeichen, Groß-/Kleinbuchstaben, Zahlen)
4. WHEN die Passwörter nicht übereinstimmen THEN SHALL das System eine Fehlermeldung anzeigen
5. WHEN der Benutzer ein gültiges Passwort setzt THEN SHALL das System das Passwort an das Backend senden
6. WHEN das Backend das Passwort erfolgreich speichert THEN SHALL das System das lokale User-Profil erstellen und zur Hauptansicht navigieren

### Requirement 5: Sichere Passwortspeicherung im Backend

**User Story:** Als Administrator möchte ich, dass Passwörter im Backend gehasht gespeichert werden, damit sie nicht im Klartext lesbar sind.

#### Acceptance Criteria

1. WHEN das Backend ein neues Passwort erhält THEN SHALL das System das Passwort mit einem sicheren Hashing-Algorithmus (z.B. bcrypt, Argon2) hashen
2. WHEN das gehashte Passwort gespeichert wird THEN SHALL das System nur den Hash in der Datenbank speichern, niemals das Klartext-Passwort
3. WHEN ein Administrator die User-Tabelle einsieht THEN SHALL das System nur gehashte Passwörter anzeigen
4. WHEN ein Benutzer sich später authentifiziert THEN SHALL das System das eingegebene Passwort hashen und mit dem gespeicherten Hash vergleichen
5. IF das Hashing fehlschlägt THEN SHALL das System einen Fehler loggen und die Passwort-Speicherung ablehnen

### Requirement 6: Lokale Datenpersistenz und Sicherheit

**User Story:** Als Benutzer möchte ich, dass meine Profildaten sicher auf meinem Gerät gespeichert werden, damit sie nicht von Dritten ausgelesen werden können.

#### Acceptance Criteria

1. WHEN das User-Profil lokal gespeichert wird THEN SHALL das System einen sicheren Storage-Mechanismus verwenden (z.B. flutter_secure_storage)
2. WHEN sensible Daten gespeichert werden THEN SHALL das System diese verschlüsseln
3. WHEN die App auf das lokale Profil zugreift THEN SHALL das System die Daten entschlüsseln
4. WHEN der Benutzer sich abmeldet THEN SHALL das System die Option bieten, das lokale Profil zu löschen
5. IF das Gerät gerootet/gejailbreakt ist THEN SHALL das System eine Warnung anzeigen (optional)

### Requirement 7: Fehlerbehandlung und Benutzerfeedback

**User Story:** Als Benutzer möchte ich klare Fehlermeldungen und Feedback erhalten, damit ich verstehe, was bei Problemen schief gelaufen ist.

#### Acceptance Criteria

1. WHEN ein Netzwerkfehler auftritt THEN SHALL das System eine benutzerfreundliche Fehlermeldung anzeigen
2. WHEN die Backend-Verifizierung fehlschlägt THEN SHALL das System den spezifischen Grund anzeigen (z.B. "Benutzer nicht gefunden", "Falsches Initial-Passwort")
3. WHEN die Passwortstärke unzureichend ist THEN SHALL das System konkrete Hinweise zur Verbesserung geben
4. WHEN ein Ladevorgang läuft THEN SHALL das System einen Loading-Indikator anzeigen
5. WHEN eine Aktion erfolgreich ist THEN SHALL das System eine Bestätigungsmeldung anzeigen
