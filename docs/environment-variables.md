# Environment Variables - Zeiterfassung ASP.NET API Migration

## Übersicht

Diese Dokumentation beschreibt alle Environment-Variablen, die für die Zeiterfassung-Anwendung nach der Migration zur ASP.NET Core Web API benötigt werden.

## ASP.NET Core API Environment-Variablen

### Datenbank-Konfiguration

| Variable | Beschreibung | Beispiel | Erforderlich |
|----------|--------------|----------|--------------|
| `DB_HOST` | PostgreSQL Server Host | `localhost` | ✅ |
| `DB_PORT` | PostgreSQL Server Port | `5432` | ❌ (Standard: 5432) |
| `DB_NAME` | Name der Datenbank | `zeiterfassung_db` | ✅ |
| `DB_USER` | Datenbankbenutzer | `postgres` | ✅ |
| `DB_PASSWORD` | Datenbankpasswort | `secure_password` | ✅ |

### JWT-Konfiguration

| Variable | Beschreibung | Beispiel | Erforderlich |
|----------|--------------|----------|--------------|
| `JWT_SECRET_KEY` | JWT Signing Key (min. 32 Zeichen) | `your-32-character-secret-key-here` | ✅ |
| `JWT_ISSUER` | JWT Issuer | `ZeiterfassungApi` | ✅ |
| `JWT_AUDIENCE` | JWT Audience | `ZeiterfassungApp` | ✅ |

### CORS-Konfiguration

| Variable | Beschreibung | Beispiel | Erforderlich |
|----------|--------------|----------|--------------|
| `CORS_ALLOWED_ORIGINS` | Erlaubte Origins (kommagetrennt) | `http://localhost:3000,https://app.zeiterfassung.com` | ❌ |

### ASP.NET Core Konfiguration

| Variable | Beschreibung | Beispiel | Erforderlich |
|----------|--------------|----------|--------------|
| `ASPNETCORE_ENVIRONMENT` | ASP.NET Core Umgebung | `Development`, `Staging`, `Production` | ❌ |
| `ASPNETCORE_URLS` | Bind URLs | `http://+:8080` | ❌ |

## Flutter App Environment-Variablen

### API-Konfiguration

| Variable | Beschreibung | Beispiel | Erforderlich |
|----------|--------------|----------|--------------|
| `API_BASE_URL` | Base URL der ASP.NET API | `https://api.zeiterfassung.com/api/v1` | ❌ |
| `FLUTTER_ENV` | Flutter Umgebung | `development`, `staging`, `production` | ❌ |

### Logging-Konfiguration

| Variable | Beschreibung | Beispiel | Erforderlich |
|----------|--------------|----------|--------------|
| `ENABLE_LOGGING` | Logging aktivieren/deaktivieren | `true`, `false` | ❌ |
| `LOG_LEVEL` | Log Level | `debug`, `info`, `warning`, `error` | ❌ |
| `ENABLE_NETWORK_LOGGING` | Network Logging aktivieren | `true`, `false` | ❌ |

### Timeout-Konfiguration

| Variable | Beschreibung | Beispiel | Erforderlich |
|----------|--------------|----------|--------------|
| `CONNECT_TIMEOUT_SECONDS` | Connect Timeout in Sekunden | `30` | ❌ |
| `RECEIVE_TIMEOUT_SECONDS` | Receive Timeout in Sekunden | `30` | ❌ |
| `SEND_TIMEOUT_SECONDS` | Send Timeout in Sekunden | `30` | ❌ |
| `MAX_RETRIES` | Maximale Anzahl Wiederholungen | `3` | ❌ |

### SSL-Konfiguration

| Variable | Beschreibung | Beispiel | Erforderlich |
|----------|--------------|----------|--------------|
| `ENABLE_SSL_PINNING` | SSL Certificate Pinning aktivieren | `true`, `false` | ❌ |
| `ALLOW_SELF_SIGNED_CERTS` | Selbstsignierte Zertifikate erlauben | `true`, `false` | ❌ |

## Umgebungs-spezifische Konfigurationen

### Development Environment

```bash
# ASP.NET API
ASPNETCORE_ENVIRONMENT=Development
ASPNETCORE_URLS=http://+:8080
DB_HOST=localhost
DB_PORT=5432
DB_NAME=zeiterfassung_dev_db
DB_USER=postgres
DB_PASSWORD=dev_password
JWT_SECRET_KEY=development-jwt-secret-key-that-is-at-least-32-characters-long
JWT_ISSUER=ZeiterfassungApi-Dev
JWT_AUDIENCE=ZeiterfassungApp-Dev
CORS_ALLOWED_ORIGINS=http://localhost:3000,http://localhost:8080,http://localhost:4200

# Flutter App
API_BASE_URL=https://localhost:7001/api/v1
FLUTTER_ENV=development
ENABLE_LOGGING=true
LOG_LEVEL=debug
ENABLE_NETWORK_LOGGING=true
CONNECT_TIMEOUT_SECONDS=30
RECEIVE_TIMEOUT_SECONDS=30
SEND_TIMEOUT_SECONDS=30
MAX_RETRIES=3
ENABLE_SSL_PINNING=false
ALLOW_SELF_SIGNED_CERTS=true
```

### Staging Environment

```bash
# ASP.NET API
ASPNETCORE_ENVIRONMENT=Staging
ASPNETCORE_URLS=http://+:8080
DB_HOST=staging-db.zeiterfassung.com
DB_PORT=5432
DB_NAME=zeiterfassung_staging_db
DB_USER=staging_user
DB_PASSWORD=${STAGING_DB_PASSWORD}
JWT_SECRET_KEY=${STAGING_JWT_SECRET}
JWT_ISSUER=ZeiterfassungApi-Staging
JWT_AUDIENCE=ZeiterfassungApp-Staging
CORS_ALLOWED_ORIGINS=https://staging-app.zeiterfassung.com

# Flutter App
API_BASE_URL=https://staging-api.zeiterfassung.com/api/v1
FLUTTER_ENV=staging
ENABLE_LOGGING=true
LOG_LEVEL=info
ENABLE_NETWORK_LOGGING=true
CONNECT_TIMEOUT_SECONDS=20
RECEIVE_TIMEOUT_SECONDS=20
SEND_TIMEOUT_SECONDS=20
MAX_RETRIES=2
ENABLE_SSL_PINNING=true
ALLOW_SELF_SIGNED_CERTS=false
```

### Production Environment

```bash
# ASP.NET API
ASPNETCORE_ENVIRONMENT=Production
ASPNETCORE_URLS=http://+:8080
DB_HOST=${PRODUCTION_DB_HOST}
DB_PORT=5432
DB_NAME=zeiterfassung_prod_db
DB_USER=${PRODUCTION_DB_USER}
DB_PASSWORD=${PRODUCTION_DB_PASSWORD}
JWT_SECRET_KEY=${PRODUCTION_JWT_SECRET}
JWT_ISSUER=ZeiterfassungApi
JWT_AUDIENCE=ZeiterfassungApp
CORS_ALLOWED_ORIGINS=https://app.zeiterfassung.com

# Flutter App
API_BASE_URL=https://api.zeiterfassung.com/api/v1
FLUTTER_ENV=production
ENABLE_LOGGING=false
LOG_LEVEL=error
ENABLE_NETWORK_LOGGING=false
CONNECT_TIMEOUT_SECONDS=15
RECEIVE_TIMEOUT_SECONDS=15
SEND_TIMEOUT_SECONDS=15
MAX_RETRIES=2
ENABLE_SSL_PINNING=true
ALLOW_SELF_SIGNED_CERTS=false
```

## Docker Compose Konfiguration

### Development (docker-compose.yml)

```yaml
services:
  api:
    environment:
      - ASPNETCORE_ENVIRONMENT=Development
      - ASPNETCORE_URLS=http://+:8080
      - DB_HOST=postgres
      - DB_PORT=5432
      - DB_NAME=zeiterfassung_db
      - DB_USER=postgres
      - DB_PASSWORD=dev_password
      - JWT_SECRET_KEY=development-jwt-secret-key-that-is-at-least-32-characters-long-for-testing
      - JWT_ISSUER=ZeiterfassungApi-Dev
      - JWT_AUDIENCE=ZeiterfassungApp-Dev
      - CORS_ALLOWED_ORIGINS=http://localhost:3000,http://localhost:8080,http://localhost:4200
```

### Production (docker-compose.prod.yml)

```yaml
services:
  api:
    environment:
      - ASPNETCORE_ENVIRONMENT=Production
      - ASPNETCORE_URLS=http://+:8080
      - DB_HOST=${DB_HOST}
      - DB_PORT=${DB_PORT:-5432}
      - DB_NAME=${DB_NAME}
      - DB_USER=${DB_USER}
      - DB_PASSWORD=${DB_PASSWORD}
      - JWT_SECRET_KEY=${JWT_SECRET_KEY}
      - JWT_ISSUER=${JWT_ISSUER:-ZeiterfassungApi}
      - JWT_AUDIENCE=${JWT_AUDIENCE:-ZeiterfassungApp}
      - CORS_ALLOWED_ORIGINS=${CORS_ALLOWED_ORIGINS}
```

## Flutter Build-Befehle

### Development Build

```bash
flutter run \
  --dart-define=API_BASE_URL=https://localhost:7001/api/v1 \
  --dart-define=FLUTTER_ENV=development \
  --dart-define=ENABLE_LOGGING=true \
  --dart-define=LOG_LEVEL=debug
```

### Staging Build

```bash
flutter build apk \
  --dart-define=API_BASE_URL=https://staging-api.zeiterfassung.com/api/v1 \
  --dart-define=FLUTTER_ENV=staging \
  --dart-define=ENABLE_LOGGING=true \
  --dart-define=LOG_LEVEL=info
```

### Production Build

```bash
flutter build apk \
  --dart-define=API_BASE_URL=https://api.zeiterfassung.com/api/v1 \
  --dart-define=FLUTTER_ENV=production \
  --dart-define=ENABLE_LOGGING=false \
  --dart-define=LOG_LEVEL=error
```

## CI/CD GitHub Secrets

### Container Registry

```
CONTAINER_REGISTRY=your-registry.com
CONTAINER_USERNAME=your-username
CONTAINER_PASSWORD=your-password-or-token
```

### Staging Environment

```
STAGING_HOST=staging.zeiterfassung.com
STAGING_USERNAME=deploy
STAGING_SSH_KEY=-----BEGIN PRIVATE KEY-----...
STAGING_API_URL=https://staging-api.zeiterfassung.com/api/v1
```

### Production Environment

```
PRODUCTION_HOST=production.zeiterfassung.com
PRODUCTION_USERNAME=deploy
PRODUCTION_SSH_KEY=-----BEGIN PRIVATE KEY-----...
PRODUCTION_API_URL=https://api.zeiterfassung.com/api/v1
```

## Validierung der Environment-Variablen

### ASP.NET API Validierung

Die ASP.NET API validiert automatisch beim Start:
- JWT Secret Key Länge (mindestens 32 Zeichen)
- Datenbankverbindung
- CORS-Konfiguration

### Flutter App Validierung

Die Flutter App validiert:
- API Base URL Format
- Timeout-Werte
- SSL-Konfiguration in Production

### Validierungs-Script

```powershell
# PowerShell Script zur Validierung
.\scripts\validate-deployment.ps1 -ApiUrl "http://localhost:8080" -Environment "development"
```

## Troubleshooting

### Häufige Fehler

#### JWT Secret Key zu kurz
```
Error: JWT Secret Key must be at least 32 characters long
```
**Lösung**: JWT_SECRET_KEY mit mindestens 32 Zeichen setzen

#### Datenbankverbindung fehlgeschlagen
```
Error: Unable to connect to database
```
**Lösung**: DB_HOST, DB_USER, DB_PASSWORD prüfen

#### CORS-Fehler
```
Error: CORS policy blocked request
```
**Lösung**: CORS_ALLOWED_ORIGINS korrekt konfigurieren

#### API nicht erreichbar
```
Error: Connection refused
```
**Lösung**: API_BASE_URL und Netzwerk-Konfiguration prüfen

### Debug-Befehle

```bash
# Environment-Variablen anzeigen
docker-compose config

# Container-Logs anzeigen
docker-compose logs api

# Health Check testen
curl http://localhost:8080/health/ping

# JWT Token dekodieren (für Debugging)
echo "your-jwt-token" | base64 -d
```

## Sicherheitshinweise

### Sensible Daten
- ❌ Niemals JWT_SECRET_KEY in Code committen
- ❌ Niemals Datenbankpasswörter in Klartext speichern
- ✅ Verwende GitHub Secrets für CI/CD
- ✅ Verwende .env-Dateien für lokale Entwicklung

### Best Practices
- JWT Secret Keys regelmäßig rotieren
- Starke Datenbankpasswörter verwenden
- HTTPS in Production erzwingen
- SSL Certificate Pinning aktivieren

## Migration von n8n

### Entfernte Environment-Variablen
- `N8N_HOST` ❌
- `N8N_PORT` ❌
- `N8N_WEBHOOK_URL` ❌
- `N8N_API_KEY` ❌

### Neue Environment-Variablen
- `JWT_SECRET_KEY` ✅
- `JWT_ISSUER` ✅
- `JWT_AUDIENCE` ✅
- `API_BASE_URL` ✅

### Migrations-Checklist
- [ ] n8n-spezifische Variablen entfernt
- [ ] JWT-Konfiguration hinzugefügt
- [ ] API Base URLs aktualisiert
- [ ] CORS-Konfiguration angepasst
- [ ] SSL-Konfiguration aktiviert
- [ ] Deployment-Scripts aktualisiert