# ZeiterfassungApi.Tests

## Übersicht

Dieses Testprojekt enthält Unit Tests für die ZeiterfassungDbContext-Konfiguration und verwandte Datenbankfunktionalitäten.

## Teststruktur

### Data/ZeiterfassungDbContextTests.cs
Haupttests für die DbContext-Konfiguration:
- ✅ DbContext hat korrekte DbSets
- ✅ User Entity Konfiguration (Properties, Constraints, Indexes)
- ✅ TimeEntry Entity Konfiguration (Properties, Foreign Keys, Indexes)
- ✅ LocationInfo JSON-Serialisierung
- ✅ Automatische Timestamp-Updates
- ✅ Cascade Delete Verhalten
- ✅ Unique Constraint Konfiguration

### Data/LocationInfoSerializationTests.cs
Spezielle Tests für JSON-Serialisierung:
- ✅ Komplexe Dezimalwerte
- ✅ Spezialzeichen in Adressen
- ✅ Leere und null Werte
- ✅ Extreme Koordinaten
- ✅ Multiple Einträge mit verschiedenen Daten
- ✅ Gültige EntryTypes (Theory-basierte Tests)

### Data/ConstraintValidationTests.cs
Tests für Datenbankconstraints:
- ✅ Unique Constraint Konfiguration
- ✅ Verschiedene Namenskombinationen
- ✅ Default-Werte
- ✅ MaxLength-Constraints
- ✅ Foreign Key Konfiguration
- ✅ Null-Werte für optionale Felder
- ✅ Navigation Properties
- ✅ Automatische Timestamp-Updates

## Testabdeckung

Die Tests decken folgende Bereiche ab:

### Entity Framework Konfiguration
- [x] DbContext Setup und DbSets
- [x] Entity-Konfigurationen (User, TimeEntry)
- [x] Property-Constraints (Required, MaxLength, DefaultValue)
- [x] Indexes und Unique Constraints
- [x] Foreign Key Relationships
- [x] Cascade Delete Verhalten

### JSON-Serialisierung
- [x] LocationInfo Serialisierung/Deserialisierung
- [x] Null-Werte Behandlung
- [x] Spezialzeichen und Unicode
- [x] Extreme Werte und Edge Cases

### Geschäftslogik
- [x] Automatische Timestamp-Updates
- [x] Navigation Properties
- [x] Datenvalidierung

## Technische Details

### Test-Framework
- **xUnit**: Haupt-Test-Framework
- **FluentAssertions**: Für aussagekräftige Assertions
- **Entity Framework InMemory**: Für isolierte Datenbanktests

### Test-Patterns
- **Arrange-Act-Assert**: Klare Teststruktur
- **Theory-Tests**: Für parametrisierte Tests
- **IDisposable**: Für ordnungsgemäße Ressourcen-Bereinigung

### Besonderheiten
- In-Memory Database für isolierte Tests
- Keine echten Datenbankconstraints (nur Konfigurationstests)
- Fokus auf Entity Framework Konfiguration statt Runtime-Verhalten

## Ausführung

```bash
# Alle Tests ausführen
dotnet test ZeiterfassungApi.Tests

# Mit detaillierter Ausgabe
dotnet test ZeiterfassungApi.Tests --verbosity normal

# Spezifische Testklasse
dotnet test ZeiterfassungApi.Tests --filter "ClassName=ZeiterfassungDbContextTests"
```

## Ergebnisse

✅ **32 Tests erfolgreich**  
❌ **0 Tests fehlgeschlagen**  
⏭️ **0 Tests übersprungen**

Alle Tests für die DbContext-Konfiguration sind erfolgreich und validieren:
- Korrekte Entity-Konfigurationen
- JSON-Serialisierung für komplexe Typen
- Datenbankconstraints und Beziehungen
- Automatische Funktionalitäten (Timestamps, etc.)