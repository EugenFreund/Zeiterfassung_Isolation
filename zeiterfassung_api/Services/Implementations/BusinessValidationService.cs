using Microsoft.EntityFrameworkCore;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.Interfaces.Services;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Services.Implementations;

/// <summary>
/// Implementierung des Geschäftslogik-Validierungsservices
/// </summary>
public class BusinessValidationService : IBusinessValidationService
{
    private readonly ZeiterfassungDbContext _context;
    private readonly ILogger<BusinessValidationService> _logger;

    // Geschäftsregeln Konstanten
    private const int MaxWorkHoursPerDay = 12; // Maximale Arbeitszeit pro Tag in Stunden
    private const int MinBreakMinutes = 30; // Mindestpausenzeit in Minuten
    private const int MaxBreakHours = 4; // Maximale Pausenzeit in Stunden
    private const double MaxGpsAccuracyMeters = 1000; // Maximale GPS-Genauigkeit in Metern

    // Gültige Eintragstyp-Sequenzen
    private static readonly Dictionary<string, string[]> ValidEntrySequences = new()
    {
        { "start", new[] { "end", "pause_start" } },
        { "pause_start", new[] { "pause_end" } },
        { "pause_end", new[] { "end", "pause_start" } },
        { "end", new[] { "start" } }
    };

    public BusinessValidationService(
        ZeiterfassungDbContext context,
        ILogger<BusinessValidationService> logger)
    {
        _context = context ?? throw new ArgumentNullException(nameof(context));
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
    }

    /// <summary>
    /// Validiert Zeiterfassungssequenzen (start vor end, keine Überlappungen)
    /// </summary>
    public async Task<BusinessValidationResult> ValidateTimeEntrySequenceAsync(string userId, string entryType, DateTime timestamp, DateTime workDate)
    {
        try
        {
            _logger.LogDebug("Validiere Zeiterfassungssequenz für Benutzer {UserId}: {EntryType} um {Timestamp}", 
                userId, entryType, timestamp);

            var result = new BusinessValidationResult();

            // Grundlegende Validierung
            if (string.IsNullOrWhiteSpace(userId))
            {
                result.AddError("Benutzer-ID ist erforderlich");
                return result;
            }

            if (string.IsNullOrWhiteSpace(entryType))
            {
                result.AddError("Eintragstyp ist erforderlich");
                return result;
            }

            // Eintragstyp validieren
            if (!ValidEntrySequences.ContainsKey(entryType))
            {
                result.AddError($"Ungültiger Eintragstyp: {entryType}");
                return result;
            }

            // Zeitstempel in der Zukunft prüfen
            if (timestamp > DateTime.UtcNow.AddMinutes(5)) // 5 Minuten Toleranz für Zeitzonenunterschiede
            {
                result.AddError("Zeitstempel darf nicht in der Zukunft liegen");
                return result;
            }

            // Zeitstempel zu weit in der Vergangenheit prüfen (max. 7 Tage)
            if (timestamp < DateTime.UtcNow.AddDays(-7))
            {
                result.AddWarning("Zeitstempel liegt mehr als 7 Tage in der Vergangenheit");
            }

            // Alle Einträge des Benutzers für den Arbeitstag abrufen
            var dayEntries = await _context.TimeEntries
                .Where(te => te.UserId == userId && te.WorkDate == workDate.Date)
                .OrderBy(te => te.TimestampEntry)
                .ToListAsync();

            // Letzten Eintrag prüfen
            var lastEntry = dayEntries.LastOrDefault();
            if (lastEntry != null)
            {
                // Sequenz-Validierung
                var validNextTypes = ValidEntrySequences[lastEntry.EntryType];
                if (!validNextTypes.Contains(entryType))
                {
                    var expectedTypes = string.Join(" oder ", validNextTypes);
                    result.AddError($"Nach '{lastEntry.EntryType}' ist nur '{expectedTypes}' erlaubt, nicht '{entryType}'");
                    return result;
                }

                // Zeitstempel muss nach dem letzten Eintrag sein
                if (timestamp <= lastEntry.TimestampEntry)
                {
                    result.AddError($"Zeitstempel muss nach dem letzten Eintrag ({lastEntry.TimestampEntry:HH:mm}) liegen");
                    return result;
                }

                // Minimaler Abstand zwischen Einträgen (1 Minute)
                if ((timestamp - lastEntry.TimestampEntry).TotalMinutes < 1)
                {
                    result.AddError("Zwischen Zeiterfassungseinträgen muss mindestens 1 Minute liegen");
                    return result;
                }
            }
            else if (entryType != "start")
            {
                // Erster Eintrag des Tages muss "start" sein
                result.AddError("Der erste Eintrag des Tages muss vom Typ 'start' sein");
                return result;
            }

            // Geschäftsregeln validieren
            var businessRulesResult = await ValidateBusinessRulesAsync(userId, entryType, timestamp);
            if (!businessRulesResult.IsValid)
            {
                result.Errors.AddRange(businessRulesResult.Errors);
            }
            result.Warnings.AddRange(businessRulesResult.Warnings);

            _logger.LogDebug("Zeiterfassungssequenz-Validierung abgeschlossen für Benutzer {UserId}: {IsValid}", 
                userId, result.IsValid);

            return result;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei der Zeiterfassungssequenz-Validierung für Benutzer {UserId}", userId);
            throw;
        }
    }

    /// <summary>
    /// Prüft auf Duplikate bei Benutzererstellung (Name-Kombination)
    /// </summary>
    public async Task<BusinessValidationResult> ValidateUserDuplicateAsync(string firstName, string lastName, string? excludeUserId = null)
    {
        try
        {
            _logger.LogDebug("Prüfe Benutzer-Duplikat: {FirstName} {LastName}", firstName, lastName);

            var result = new BusinessValidationResult();

            // Input-Validierung
            if (string.IsNullOrWhiteSpace(firstName) || string.IsNullOrWhiteSpace(lastName))
            {
                result.AddError("Vor- und Nachname sind erforderlich");
                return result;
            }

            // Normalisierung der Namen
            var normalizedFirstName = firstName.Trim();
            var normalizedLastName = lastName.Trim();

            // Duplikatsprüfung
            var query = _context.Users
                .Where(u => u.Vorname == normalizedFirstName && u.Nachname == normalizedLastName);

            // Benutzer ausschließen falls angegeben (für Updates)
            if (!string.IsNullOrWhiteSpace(excludeUserId))
            {
                query = query.Where(u => u.Id != excludeUserId);
            }

            var existingUser = await query.FirstOrDefaultAsync();
            if (existingUser != null)
            {
                result.AddError($"Benutzer {normalizedFirstName} {normalizedLastName} existiert bereits");
                result.AdditionalInfo["existingUserId"] = existingUser.Id;
                result.AdditionalInfo["existingUserCreated"] = existingUser.CreatedAt;
            }

            // Ähnliche Namen prüfen (Warnung)
            var similarUsers = await _context.Users
                .Where(u => (u.Vorname.Contains(normalizedFirstName) || normalizedFirstName.Contains(u.Vorname)) &&
                           (u.Nachname.Contains(normalizedLastName) || normalizedLastName.Contains(u.Nachname)) &&
                           (excludeUserId == null || u.Id != excludeUserId))
                .Take(3)
                .ToListAsync();

            if (similarUsers.Any())
            {
                var similarNames = string.Join(", ", similarUsers.Select(u => $"{u.Vorname} {u.Nachname}"));
                result.AddWarning($"Ähnliche Benutzernamen gefunden: {similarNames}");
            }

            return result;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei der Benutzer-Duplikatsprüfung für {FirstName} {LastName}", firstName, lastName);
            throw;
        }
    }

    /// <summary>
    /// Validiert GPS-Koordinaten (gültige Breiten-/Längengrad-Bereiche)
    /// </summary>
    public BusinessValidationResult ValidateGpsCoordinates(decimal latitude, decimal longitude, double? accuracy = null)
    {
        _logger.LogDebug("Validiere GPS-Koordinaten: Lat={Latitude}, Lon={Longitude}, Accuracy={Accuracy}", 
            latitude, longitude, accuracy);

        var result = new BusinessValidationResult();

        // Breitengrad validieren (-90 bis +90)
        if (latitude < -90 || latitude > 90)
        {
            result.AddError($"Breitengrad muss zwischen -90 und 90 liegen (aktuell: {latitude})");
        }

        // Längengrad validieren (-180 bis +180)
        if (longitude < -180 || longitude > 180)
        {
            result.AddError($"Längengrad muss zwischen -180 und 180 liegen (aktuell: {longitude})");
        }

        // Null-Koordinaten prüfen (oft ein Zeichen für GPS-Probleme)
        if (latitude == 0 && longitude == 0)
        {
            result.AddWarning("GPS-Koordinaten sind (0,0) - möglicherweise kein GPS-Signal verfügbar");
        }

        // Genauigkeit validieren
        if (accuracy.HasValue)
        {
            if (accuracy.Value < 0)
            {
                result.AddError("GPS-Genauigkeit darf nicht negativ sein");
            }
            else if (accuracy.Value > MaxGpsAccuracyMeters)
            {
                result.AddWarning($"GPS-Genauigkeit ist sehr ungenau ({accuracy.Value:F1}m). Empfohlen: unter {MaxGpsAccuracyMeters}m");
            }
            else if (accuracy.Value > 100)
            {
                result.AddWarning($"GPS-Genauigkeit ist ungenau ({accuracy.Value:F1}m)");
            }
        }

        // Koordinaten in Deutschland/Europa prüfen (Warnung)
        if (result.IsValid)
        {
            var isInEurope = latitude >= 35 && latitude <= 72 && longitude >= -25 && longitude <= 45;
            if (!isInEurope)
            {
                result.AddWarning("GPS-Koordinaten liegen außerhalb Europas");
            }
        }

        return result;
    }

    /// <summary>
    /// Erstellt Audit-Log für kritische Operationen
    /// </summary>
    public async Task CreateAuditLogAsync(string operation, string userId, string? targetUserId = null, string? details = null, string? ipAddress = null)
    {
        try
        {
            _logger.LogInformation("Erstelle Audit-Log: Operation={Operation}, User={UserId}, Target={TargetUserId}, IP={IpAddress}", 
                operation, userId, targetUserId, ipAddress);

            // Hier würde normalerweise ein AuditLog-Entity erstellt werden
            // Da wir keine AuditLog-Tabelle haben, loggen wir strukturiert
            var auditData = new
            {
                Timestamp = DateTime.UtcNow,
                Operation = operation,
                UserId = userId,
                TargetUserId = targetUserId,
                Details = details,
                IpAddress = ipAddress
            };

            // Strukturiertes Logging für Audit-Trail
            _logger.LogWarning("AUDIT: {@AuditData}", auditData);

            // In einer vollständigen Implementierung würde hier ein AuditLog-Eintrag in die Datenbank geschrieben
            // await _context.AuditLogs.AddAsync(new AuditLog { ... });
            // await _context.SaveChangesAsync();
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Erstellen des Audit-Logs für Operation {Operation}", operation);
            // Audit-Log-Fehler sollten die Hauptoperation nicht blockieren
        }
    }

    /// <summary>
    /// Validiert Zeiterfassungsüberlappungen
    /// </summary>
    public async Task<BusinessValidationResult> ValidateTimeEntryOverlapAsync(string userId, DateTime startTime, DateTime endTime, string? excludeEntryId = null)
    {
        try
        {
            _logger.LogDebug("Prüfe Zeiterfassungsüberlappungen für Benutzer {UserId} von {StartTime} bis {EndTime}", 
                userId, startTime, endTime);

            var result = new BusinessValidationResult();

            if (startTime >= endTime)
            {
                result.AddError("Startzeit muss vor der Endzeit liegen");
                return result;
            }

            // Überlappende Einträge suchen
            var workDate = startTime.Date;
            var query = _context.TimeEntries
                .Where(te => te.UserId == userId && te.WorkDate == workDate);

            if (!string.IsNullOrWhiteSpace(excludeEntryId))
            {
                query = query.Where(te => te.Id != excludeEntryId);
            }

            var existingEntries = await query
                .OrderBy(te => te.TimestampEntry)
                .ToListAsync();

            // Vereinfachte Überlappungsprüfung basierend auf Zeitstempeln
            foreach (var entry in existingEntries)
            {
                if (entry.TimestampEntry >= startTime && entry.TimestampEntry <= endTime)
                {
                    result.AddError($"Zeiterfassungseintrag um {entry.TimestampEntry:HH:mm} überschneidet sich mit dem angegebenen Zeitraum");
                }
            }

            return result;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei der Überlappungsprüfung für Benutzer {UserId}", userId);
            throw;
        }
    }

    /// <summary>
    /// Validiert Geschäftsregeln für Zeiterfassung
    /// </summary>
    public async Task<BusinessValidationResult> ValidateBusinessRulesAsync(string userId, string entryType, DateTime timestamp)
    {
        try
        {
            _logger.LogDebug("Validiere Geschäftsregeln für Benutzer {UserId}: {EntryType} um {Timestamp}", 
                userId, entryType, timestamp);

            var result = new BusinessValidationResult();
            var workDate = timestamp.Date;

            // Alle Einträge des Tages abrufen
            var dayEntries = await _context.TimeEntries
                .Where(te => te.UserId == userId && te.WorkDate == workDate)
                .OrderBy(te => te.TimestampEntry)
                .ToListAsync();

            // Arbeitszeit-Validierung
            if (entryType == "end")
            {
                var workTimeValidation = ValidateWorkTime(dayEntries, timestamp);
                result.Errors.AddRange(workTimeValidation.Errors);
                result.Warnings.AddRange(workTimeValidation.Warnings);
            }

            // Pausenzeit-Validierung
            if (entryType == "pause_end")
            {
                var breakTimeValidation = ValidateBreakTime(dayEntries, timestamp);
                result.Errors.AddRange(breakTimeValidation.Errors);
                result.Warnings.AddRange(breakTimeValidation.Warnings);
            }

            // Wochenend-/Feiertag-Warnung
            if (timestamp.DayOfWeek == DayOfWeek.Saturday || timestamp.DayOfWeek == DayOfWeek.Sunday)
            {
                result.AddWarning("Zeiterfassung am Wochenende");
            }

            // Nachtarbeit-Warnung
            if (timestamp.Hour < 6 || timestamp.Hour > 22)
            {
                result.AddWarning("Zeiterfassung außerhalb der regulären Arbeitszeiten (06:00-22:00)");
            }

            return result;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei der Geschäftsregeln-Validierung für Benutzer {UserId}", userId);
            throw;
        }
    }

    /// <summary>
    /// Validiert die Arbeitszeit eines Tages
    /// </summary>
    private BusinessValidationResult ValidateWorkTime(List<TimeEntry> dayEntries, DateTime endTimestamp)
    {
        var result = new BusinessValidationResult();

        var startEntry = dayEntries.FirstOrDefault(e => e.EntryType == "start");
        if (startEntry == null)
        {
            return result; // Kein Start-Eintrag vorhanden
        }

        var totalWorkMinutes = CalculateWorkMinutes(dayEntries, endTimestamp);
        var totalWorkHours = totalWorkMinutes / 60.0;

        // Maximale Arbeitszeit prüfen
        if (totalWorkHours > MaxWorkHoursPerDay)
        {
            result.AddError($"Maximale Arbeitszeit von {MaxWorkHoursPerDay} Stunden pro Tag überschritten ({totalWorkHours:F1}h)");
        }
        else if (totalWorkHours > 10)
        {
            result.AddWarning($"Lange Arbeitszeit: {totalWorkHours:F1} Stunden");
        }

        // Sehr kurze Arbeitszeit
        if (totalWorkHours < 1)
        {
            result.AddWarning($"Sehr kurze Arbeitszeit: {totalWorkHours:F1} Stunden");
        }

        return result;
    }

    /// <summary>
    /// Validiert die Pausenzeit
    /// </summary>
    private BusinessValidationResult ValidateBreakTime(List<TimeEntry> dayEntries, DateTime pauseEndTimestamp)
    {
        var result = new BusinessValidationResult();

        var pauseStartEntry = dayEntries.LastOrDefault(e => e.EntryType == "pause_start");
        if (pauseStartEntry == null)
        {
            return result; // Kein Pausenstart vorhanden
        }

        var breakMinutes = (pauseEndTimestamp - pauseStartEntry.TimestampEntry).TotalMinutes;

        // Minimale Pausenzeit prüfen
        if (breakMinutes < MinBreakMinutes)
        {
            result.AddWarning($"Pausenzeit ist sehr kurz ({breakMinutes:F0} Minuten). Empfohlen: mindestens {MinBreakMinutes} Minuten");
        }

        // Maximale Pausenzeit prüfen
        if (breakMinutes > MaxBreakHours * 60)
        {
            result.AddWarning($"Sehr lange Pausenzeit: {breakMinutes / 60:F1} Stunden");
        }

        return result;
    }

    /// <summary>
    /// Berechnet die Arbeitsminuten für einen Tag
    /// </summary>
    private int CalculateWorkMinutes(List<TimeEntry> dayEntries, DateTime endTimestamp)
    {
        int workMinutes = 0;
        DateTime? workStart = null;

        var entriesWithEnd = dayEntries.ToList();
        entriesWithEnd.Add(new TimeEntry { EntryType = "end", TimestampEntry = endTimestamp });

        foreach (var entry in entriesWithEnd.OrderBy(e => e.TimestampEntry))
        {
            switch (entry.EntryType)
            {
                case "start":
                    workStart = entry.TimestampEntry;
                    break;

                case "pause_start":
                    if (workStart.HasValue)
                    {
                        workMinutes += (int)(entry.TimestampEntry - workStart.Value).TotalMinutes;
                        workStart = null;
                    }
                    break;

                case "pause_end":
                    workStart = entry.TimestampEntry;
                    break;

                case "end":
                    if (workStart.HasValue)
                    {
                        workMinutes += (int)(entry.TimestampEntry - workStart.Value).TotalMinutes;
                        workStart = null;
                    }
                    break;
            }
        }

        return workMinutes;
    }
}