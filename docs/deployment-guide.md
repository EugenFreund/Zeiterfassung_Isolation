# Deployment Guide - Zeiterfassung ASP.NET API Migration

## Übersicht

Dieses Dokument beschreibt den Deployment-Prozess für die Zeiterfassung-Anwendung nach der Migration von n8n-Workflows zur ASP.NET Core Web API.

## Architektur

### Vorher (n8n-basiert)
```
Flutter App → n8n Webhooks → PostgreSQL
```

### Nachher (ASP.NET API)
```
Flutter App → ASP.NET Core API → PostgreSQL
```

## Umgebungen

### Development
- **API URL**: `https://localhost:7001/api/v1`
- **Zweck**: Lokale Entwicklung
- **Features**: Swagger UI, detailliertes Logging, Self-signed Certificates erlaubt

### Staging
- **API URL**: `https://staging-api.zeiterfassung.com/api/v1`
- **Zweck**: Testing und QA
- **Features**: Logging aktiviert, SSL Pinning, Error Reporting

### Production
- **API URL**: `https://api.zeiterfassung.com/api/v1`
- **Zweck**: Live-System
- **Features**: Minimales Logging, SSL Pinning, Error Reporting, Performance-Optimierungen

## Environment-Variablen

### Erforderliche Variablen für ASP.NET API

#### Datenbank-Konfiguration
```bash
DB_HOST=localhost                    # PostgreSQL Host
DB_PORT=5432                        # PostgreSQL Port
DB_NAME=zeiterfassung_db            # Datenbankname
DB_USER=postgres                    # Datenbankbenutzer
DB_PASSWORD=your_secure_password    # Datenbankpasswort
```

#### JWT-Konfiguration
```bash
JWT_SECRET_KEY=your-32-character-secret-key-here
JWT_ISSUER=ZeiterfassungApi
JWT_AUDIENCE=ZeiterfassungApp
```

#### CORS-Konfiguration
```bash
CORS_ALLOWED_ORIGINS=http://localhost:3000,https://app.zeiterfassung.com
```

### Flutter App Environment-Variablen

#### API-Konfiguration
```bash
API_BASE_URL=https://api.zeiterfassung.com/api/v1
FLUTTER_ENV=production              # development, staging, production
```

#### Logging-Konfiguration
```bash
ENABLE_LOGGING=false                # true/false
LOG_LEVEL=error                     # debug, info, warning, error
ENABLE_NETWORK_LOGGING=false       # true/false
```

#### Timeout-Konfiguration
```bash
CONNECT_TIMEOUT_SECONDS=15          # Connect Timeout
RECEIVE_TIMEOUT_SECONDS=15          # Receive Timeout
SEND_TIMEOUT_SECONDS=15             # Send Timeout
MAX_RETRIES=2                       # Maximale Wiederholungen
```

#### SSL-Konfiguration
```bash
ENABLE_SSL_PINNING=true             # SSL Certificate Pinning
ALLOW_SELF_SIGNED_CERTS=false      # Selbstsignierte Zertifikate
```

## CI/CD Pipeline

### GitHub Actions Secrets

Die folgenden Secrets müssen in GitHub konfiguriert werden:

#### Container Registry
```
CONTAINER_REGISTRY=your-registry.com
CONTAINER_USERNAME=your-username
CONTAINER_PASSWORD=your-password
```

#### Staging Environment
```
STAGING_HOST=staging.zeiterfassung.com
STAGING_USERNAME=deploy
STAGING_SSH_KEY=-----BEGIN PRIVATE KEY-----...
STAGING_API_URL=https://staging-api.zeiterfassung.com/api/v1
```

#### Production Environment
```
PRODUCTION_HOST=production.zeiterfassung.com
PRODUCTION_USERNAME=deploy
PRODUCTION_SSH_KEY=-----BEGIN PRIVATE KEY-----...
PRODUCTION_API_URL=https://api.zeiterfassung.com/api/v1
```

### Pipeline-Schritte

1. **API Tests & Build**: ASP.NET API wird getestet und gebaut
2. **Flutter Tests & Build**: Flutter App wird getestet und gebaut
3. **Docker Build**: Docker Image wird erstellt und gepusht
4. **API Connectivity Tests**: API-Endpoints werden getestet
5. **Deployment**: Automatisches Deployment zu Staging/Production
6. **Smoke Tests**: Grundlegende Funktionalitätstests
7. **Rollback**: Automatisches Rollback bei Fehlern

## Deployment-Befehle

### Lokale Entwicklung

```bash
# Services starten
docker-compose up -d

# API testen
curl http://localhost:8080/health/ping

# Flutter App starten (separates Terminal)
cd zeiterfassung_app
flutter run --dart-define=API_BASE_URL=http://localhost:8080/api/v1 --dart-define=FLUTTER_ENV=development
```

### Staging Deployment

```bash
# Manuelles Deployment
git push origin develop

# Oder mit spezifischen Environment-Variablen
docker-compose -f docker-compose.yml up -d
```

### Production Deployment

```bash
# Automatisches Deployment via GitHub Actions
git push origin main

# Manuelles Deployment
docker-compose -f docker-compose.prod.yml up -d
```

## Health Checks

### API Health Endpoints

- **Ping**: `GET /health/ping` - Einfacher Alive-Check
- **Health**: `GET /health` - Detaillierter Health-Check mit Komponenten-Status
- **Ready**: `GET /health/ready` - Readiness-Check für Kubernetes
- **Live**: `GET /health/live` - Liveness-Check für Kubernetes

### Beispiel Health Check Response

```json
{
  "status": "healthy",
  "totalDuration": 45.2,
  "timestamp": "2024-01-15T10:30:00Z",
  "checks": [
    {
      "name": "database",
      "status": "healthy",
      "description": "PostgreSQL database connection",
      "duration": 12.5
    },
    {
      "name": "application",
      "status": "healthy", 
      "description": "Application health check",
      "duration": 2.1
    }
  ]
}
```

## Monitoring und Logging

### Logging-Konfiguration

#### Development
- **Level**: Debug
- **Network Logging**: Aktiviert
- **Sensitive Data**: Aktiviert

#### Staging
- **Level**: Info
- **Network Logging**: Aktiviert
- **Error Reporting**: Aktiviert

#### Production
- **Level**: Error
- **Network Logging**: Deaktiviert
- **Error Reporting**: Aktiviert
- **Performance Monitoring**: Aktiviert

### Log-Ausgabe

Logs werden in strukturiertem JSON-Format ausgegeben:

```json
{
  "timestamp": "2024-01-15T10:30:00Z",
  "level": "Information",
  "message": "HTTP GET /api/v1/timeentries responded 200 in 45.2 ms",
  "properties": {
    "RequestMethod": "GET",
    "RequestPath": "/api/v1/timeentries",
    "StatusCode": 200,
    "Elapsed": 45.2,
    "UserId": "123e4567-e89b-12d3-a456-426614174000",
    "CorrelationId": "abc123-def456"
  }
}
```

## Sicherheit

### SSL/TLS-Konfiguration

- **Development**: HTTP erlaubt, Self-signed Certificates
- **Staging**: HTTPS erzwungen, SSL Pinning aktiviert
- **Production**: HTTPS erzwungen, SSL Pinning aktiviert, HSTS Headers

### JWT-Token-Sicherheit

- **Algorithmus**: HMAC SHA-256
- **Expiry**: 24 Stunden
- **Refresh**: Automatisch bei Bedarf
- **Storage**: Flutter Secure Storage

### API-Sicherheit

- **Rate Limiting**: Aktiviert für alle Endpoints
- **CORS**: Konfiguriert für erlaubte Origins
- **Security Headers**: X-Frame-Options, X-Content-Type-Options, etc.

## Troubleshooting

### Häufige Probleme

#### API nicht erreichbar
```bash
# Health Check testen
curl -f http://localhost:8080/health/ping

# Container-Status prüfen
docker-compose ps

# Logs anzeigen
docker-compose logs api
```

#### Datenbankverbindung fehlgeschlagen
```bash
# PostgreSQL-Status prüfen
docker-compose logs postgres

# Verbindung testen
docker exec -it zeiterfassung-postgres psql -U postgres -d zeiterfassung_db
```

#### JWT-Token-Probleme
```bash
# Token-Konfiguration prüfen
echo $JWT_SECRET_KEY | wc -c  # Sollte mindestens 32 Zeichen haben

# API-Logs für JWT-Fehler prüfen
docker-compose logs api | grep -i jwt
```

### Rollback-Verfahren

#### Automatisches Rollback (Production)
Das CI/CD-System führt automatisch ein Rollback durch, wenn:
- Health Checks fehlschlagen
- Smoke Tests fehlschlagen
- Deployment-Fehler auftreten

#### Manuelles Rollback
```bash
# Zu vorheriger Version zurückkehren
docker-compose down
docker tag zeiterfassung-api:backup-YYYYMMDD-HHMMSS zeiterfassung-api:current
docker-compose up -d

# Oder spezifische Version verwenden
docker pull your-registry.com/zeiterfassung-api:previous-tag
docker-compose up -d
```

## Performance-Optimierungen

### Datenbank
- Connection Pooling aktiviert
- Retry-Policy für transiente Fehler
- Query-Optimierungen

### API
- Response Caching
- Gzip-Kompression
- Keep-Alive Connections

### Flutter App
- HTTP Client mit Connection Pooling
- Request/Response Caching
- Offline-Unterstützung

## Migration von n8n

### Entfernte Komponenten
- ✅ n8n-Container aus docker-compose.yml entfernt
- ✅ n8n-Webhook-URLs aus Flutter-Konfiguration entfernt
- ✅ n8n-spezifische Environment-Variablen entfernt

### Neue Komponenten
- ✅ ASP.NET Core Web API
- ✅ JWT-basierte Authentifizierung
- ✅ REST-konforme Endpoints
- ✅ Umfassende Health Checks
- ✅ Strukturiertes Logging
- ✅ CI/CD-Pipeline

### Validierung der Migration
```bash
# Deployment validieren
./scripts/validate-deployment.ps1

# API-Endpoints testen
curl http://localhost:8080/api/v1/auth/login
curl http://localhost:8080/api/v1/timeentries
curl http://localhost:8080/api/v1/admin/users
```

## Support und Wartung

### Monitoring-Dashboards
- API-Performance-Metriken
- Fehlerrate-Tracking
- Benutzer-Aktivitäts-Monitoring

### Backup-Strategie
- Tägliche Datenbank-Backups
- Docker Image-Versionierung
- Konfigurationsdateien-Backup

### Update-Prozess
1. Staging-Deployment testen
2. Smoke Tests durchführen
3. Production-Deployment
4. Post-Deployment-Validierung
5. Monitoring für 24h

Für weitere Fragen oder Support kontaktieren Sie das Entwicklungsteam.