# Sicherheitsrichtlinien

## ⚠️ WICHTIGE SICHERHEITSHINWEISE

### Dateien die NIEMALS ins Git gehören:

1. **`.kiro/settings/mcp.json`** - Enthält API Keys und Tokens
2. **`zeiterfassung_app/lib/config/secrets.dart`** - Enthält API Keys und URLs
3. **`.env` Dateien** - Umgebungsvariablen mit sensiblen Daten
4. **Keystore Dateien** - Android/iOS Signing Keys

### Vor dem ersten Commit:

1. Kopiere `.kiro/settings/mcp.json.example` zu `.kiro/settings/mcp.json`
2. Trage deine echten API Keys ein
3. Kopiere `zeiterfassung_app/lib/config/secrets.dart.example` zu `secrets.dart`
4. Trage deine echten URLs und Keys ein

### API Keys rotieren:

Wenn diese Dateien versehentlich committed wurden:
1. **Sofort** alle API Keys in n8n regenerieren
2. **Sofort** alle Passwörter ändern
3. Git History bereinigen (siehe unten)

### Git History bereinigen:

```bash
# Datei aus Git History entfernen
git filter-branch --force --index-filter \
  'git rm --cached --ignore-unmatch .kiro/settings/mcp.json' \
  --prune-empty --tag-name-filter cat -- --all

# Force Push (VORSICHT!)
git push origin --force --all
```

### Credential IDs in n8n-workflows:

Die Workflow-JSONs enthalten Credential-IDs. Diese sind weniger kritisch, 
aber sollten bei einem Sicherheitsvorfall auch rotiert werden:

- HTTP Header Auth: `VC6MhSQBRXbQe4HP`
- PostgreSQL: `qAiTCVB4EJ6Q9jkX`

### Webhook URLs:

Die Webhook-URLs in den Workflows sind öffentlich sichtbar. 
Stelle sicher, dass:
- Authentifizierung aktiviert ist
- Rate Limiting konfiguriert ist
- Monitoring aktiviert ist

## Meldung von Sicherheitsproblemen

Bei Sicherheitsproblemen bitte direkt kontaktieren, nicht über Issues.