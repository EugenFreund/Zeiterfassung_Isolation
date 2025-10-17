# Zeiterfassung App

Eine Flutter-basierte Zeiterfassungsapp mit n8n-Backend für GPS-basierte Arbeitszeiterfassung.

## 🚀 Setup

### 1. Repository klonen
```bash
git clone <your-repo-url>
cd zeiterfassung-app
```

### 2. Sicherheitskonfiguration
```bash
# MCP Konfiguration kopieren und anpassen
cp .kiro/settings/mcp.json.example .kiro/settings/mcp.json
# Trage deine echten API Keys ein!

# Flutter Secrets kopieren und anpassen  
cp zeiterfassung_app/lib/config/secrets.dart.example zeiterfassung_app/lib/config/secrets.dart
# Trage deine echten URLs und API Keys ein!
```

### 3. Flutter Setup
```bash
cd zeiterfassung_app
flutter pub get
flutter run
```

### 4. Datenbank Setup
```bash
# PostgreSQL Tabellen erstellen
psql -d your_database -f database/create_tables.sql
```

## 📱 Features

- **GPS-basierte Zeiterfassung** - Automatische Standorterfassung
- **Benutzerauthentifizierung** - Sichere Anmeldung mit Rollen
- **Admin-Panel** - Benutzerverwaltung für Administratoren
- **Offline-Fähigkeit** - Lokale Datenspeicherung bei Netzwerkproblemen
- **n8n Integration** - Flexible Workflow-Automatisierung

## 🏗️ Architektur

### Frontend (Flutter)
- **Dart/Flutter** - Cross-platform mobile app
- **Geolocator** - GPS-Standorterfassung
- **Secure Storage** - Sichere lokale Datenspeicherung
- **HTTP Client** - API-Kommunikation

### Backend (n8n Workflows)
- **Zeiterfassung** - GPS-Daten verarbeitung
- **Benutzerauthentifizierung** - Login/Registrierung
- **Admin-Funktionen** - Benutzerverwaltung
- **PostgreSQL** - Datenpersistierung

## 🔐 Sicherheit

⚠️ **WICHTIG**: Lies die [SECURITY.md](SECURITY.md) vor dem ersten Commit!

### Sensible Dateien (NIEMALS committen):
- `.kiro/settings/mcp.json` - Enthält n8n API Keys
- `zeiterfassung_app/lib/config/secrets.dart` - Enthält App-Konfiguration
- `.env` Dateien - Umgebungsvariablen

### API Keys rotieren:
Falls sensible Daten versehentlich committed wurden, sofort:
1. n8n API Keys regenerieren
2. Alle Passwörter ändern
3. Credentials in n8n neu erstellen

## 📊 n8n Workflows

Die App nutzt folgende n8n-Workflows:

### Benutzer-Workflows
- **User Check** - Benutzer-Existenz prüfen
- **User Login** - Authentifizierung
- **User Verification** - Initial-Passwort Verifikation
- **Password Setup** - Passwort setzen
- **Zeiterfassung** - GPS-Daten erfassen
- **Get Time Entries** - Zeiteinträge abrufen

### Admin-Workflows
- **Admin Create User** - Neue Benutzer anlegen
- **Admin Get All Users** - Alle Benutzer auflisten
- **Admin Reset Password** - Passwort zurücksetzen

## 🛠️ Entwicklung

### Lokale Entwicklung
```bash
# Flutter Hot Reload
flutter run

# n8n lokal starten (optional)
docker run -it --rm --name n8n -p 5678:5678 n8nio/n8n

# PostgreSQL lokal (Docker)
docker run --name postgres -e POSTGRES_PASSWORD=password -p 5432:5432 -d postgres
```

### Testing
```bash
# Flutter Tests
cd zeiterfassung_app
flutter test

# n8n Workflow Tests
# Teste Workflows über n8n UI oder API
```

## 📝 API Dokumentation

Siehe [n8n-workflows/README.md](n8n-workflows/README.md) für detaillierte API-Dokumentation.

## 🤝 Contributing

1. Fork das Repository
2. Erstelle einen Feature Branch (`git checkout -b feature/amazing-feature`)
3. Committe deine Änderungen (`git commit -m 'Add amazing feature'`)
4. Pushe zum Branch (`git push origin feature/amazing-feature`)
5. Öffne einen Pull Request

## 📄 Lizenz

Dieses Projekt ist unter der MIT Lizenz lizenziert - siehe [LICENSE](LICENSE) für Details.

## 🆘 Support

Bei Problemen:
1. Prüfe die [SECURITY.md](SECURITY.md) für Sicherheitsprobleme
2. Schaue in die [Issues](../../issues) für bekannte Probleme
3. Erstelle ein neues Issue mit detaillierter Beschreibung