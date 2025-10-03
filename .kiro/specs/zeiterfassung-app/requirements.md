# Requirements Document

## Introduction

Eine einfache mobile Zeiterfassungs-App für Android und iOS, die es Arbeitern ermöglicht, ihre Arbeitszeiten (Kommen, Gehen, Pausenstart, Pausenende) mit GPS-Koordinaten aufzuzeichnen. Die App synchronisiert Daten mit einem Backend-Webhook und speichert sie lokal bei fehlender Internetverbindung.

## Requirements

### Requirement 1

**User Story:** Als Arbeiter möchte ich meine Ankunftszeit erfassen können, damit meine Arbeitszeit korrekt dokumentiert wird.

#### Acceptance Criteria

1. WHEN der Benutzer die App öffnet THEN das System SHALL einen großen "Kommen" Button anzeigen
2. WHEN der Benutzer den "Kommen" Button drückt THEN das System SHALL die aktuelle Zeit und GPS-Koordinaten erfassen
3. WHEN der "Kommen" Button gedrückt wird THEN das System SHALL den Button ausblenden und zwei neue Buttons ("Gehen" und "Pause starten") anzeigen
4. WHEN die Aktion erfasst wird THEN das System SHALL die Daten im Format {"timestamp": "ISO-8601", "aktion": "kommen", "latitude": "string", "longitude": "string", "mitarbeiter_id": "string"} strukturieren

### Requirement 2

**User Story:** Als Arbeiter möchte ich Pausen starten und beenden können, damit meine Pausenzeiten korrekt erfasst werden.

#### Acceptance Criteria

1. WHEN der Benutzer "Pause starten" drückt THEN das System SHALL die Pausenzeit mit GPS-Koordinaten erfassen
2. WHEN eine Pause gestartet wurde THEN das System SHALL den "Pause starten" Button durch "Pause beenden" ersetzen
3. WHEN der Benutzer "Pause beenden" drückt THEN das System SHALL die Pausenende-Zeit mit GPS-Koordinaten erfassen
4. WHEN eine Pause beendet wird THEN das System SHALL wieder den "Pause starten" Button anzeigen

### Requirement 3

**User Story:** Als Arbeiter möchte ich meine Arbeitszeit beenden können, damit mein Arbeitstag korrekt abgeschlossen wird.

#### Acceptance Criteria

1. WHEN der Benutzer den "Gehen" Button drückt THEN das System SHALL die Endzeit mit GPS-Koordinaten erfassen
2. WHEN "Gehen" gedrückt wird THEN das System SHALL alle Buttons ausblenden und wieder den ursprünglichen "Kommen" Button anzeigen
3. WHEN die Gehen-Aktion erfasst wird THEN das System SHALL die Daten mit "aktion": "gehen" senden

### Requirement 4

**User Story:** Als Arbeiter möchte ich dass meine Zeitbuchungen auch ohne Internetverbindung gespeichert werden, damit keine Daten verloren gehen.

#### Acceptance Criteria

1. WHEN keine Internetverbindung verfügbar ist THEN das System SHALL alle Zeitbuchungen lokal auf dem Gerät speichern
2. WHEN eine Internetverbindung wieder verfügbar ist THEN das System SHALL alle gespeicherten Zeitbuchungen automatisch an das Backend senden
3. WHEN Daten erfolgreich gesendet wurden THEN das System SHALL die lokalen Kopien löschen
4. IF das Senden fehlschlägt THEN das System SHALL die Daten lokal behalten und später erneut versuchen

### Requirement 5

**User Story:** Als System möchte ich Zeitbuchungen an ein Backend-Webhook senden, damit die Daten zentral verarbeitet werden können.

#### Acceptance Criteria

1. WHEN eine Zeitbuchung erfasst wird UND Internetverbindung verfügbar ist THEN das System SHALL die Daten sofort an den Webhook senden
2. WHEN Daten gesendet werden THEN das System SHALL das JSON-Format {"timestamp": "ISO-8601", "aktion": "string", "latitude": "string", "longitude": "string", "mitarbeiter_id": "string"} verwenden
3. WHEN das Backend erfolgreich antwortet THEN das System SHALL die Aktion als erfolgreich markieren
4. IF das Backend nicht erreichbar ist THEN das System SHALL die Daten für späteren Versand speichern

### Requirement 6

**User Story:** Als Arbeiter möchte ich eine intuitive Benutzeroberfläche haben, damit ich die App einfach bedienen kann.

#### Acceptance Criteria

1. WHEN die App gestartet wird THEN das System SHALL eine einfache Oberfläche mit einem großen "Kommen" Button anzeigen
2. WHEN der "Kommen" Button gedrückt wird THEN das System SHALL ihn kleiner machen und zwei neue Buttons ("Gehen" und "Pause starten") tropfenförmig darunter anzeigen
3. WHEN Buttons angezeigt werden THEN das System SHALL sie in einer Reihe unterhalb des "Kommen" Buttons positionieren
4. WHEN eine Aktion ausgeführt wird THEN das System SHALL visuelles Feedback geben

### Requirement 7

**User Story:** Als System möchte ich GPS-Koordinaten bei jeder Zeitbuchung erfassen, damit der Standort dokumentiert wird.

#### Acceptance Criteria

1. WHEN eine Zeitbuchung erstellt wird THEN das System SHALL die aktuellen GPS-Koordinaten abrufen
2. WHEN GPS-Berechtigung nicht erteilt ist THEN das System SHALL den Benutzer um Berechtigung bitten
3. IF GPS nicht verfügbar ist THEN das System SHALL einen Fehler anzeigen und die Aktion nicht ausführen
4. WHEN GPS-Koordinaten erfasst werden THEN das System SHALL sie als Latitude und Longitude in String-Format speichern