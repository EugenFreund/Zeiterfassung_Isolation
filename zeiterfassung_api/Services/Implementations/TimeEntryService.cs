using Microsoft.EntityFrameworkCore;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Interfaces.Services;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Services.Implementations;

/// <summary>
/// Implementierung des Zeiterfassungsservices
/// </summary>
public class TimeEntryService : ITimeEntryService
{
    private readonly ZeiterfassungDbContext _context;
    private readonly ILogger<TimeEntryService> _logger;

    // Gültige Eintragstypen und deren Sequenzen
    private static readonly Dictionary<string, string[]> ValidEntrySequences = new()
    {
        { "start", new[] { "end", "pause_start" } },
        { "pause_start", new[] { "pause_end" } },
        { "pause_end", new[] { "end", "pause_start" } },
        { "end", new[] { "start" } }
    };

    public TimeEntryService(
        ZeiterfassungDbContext context,
        ILogger<TimeEntryService> logger)
    {
        _context = context ?? throw new ArgumentNullException(nameof(context));
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
    }

    /// <summary>
    /// Erstellt einen neuen Zeiterfassungseintrag mit Validierung und GPS-Daten
    /// </summary>
    public async Task<TimeEntry> CreateTimeEntryAsync(CreateTimeEntryRequest request, string userId)
    {
        try
        {
            _logger.LogInformation("Erstelle Zeiterfassungseintrag für Benutzer {UserId}: {EntryType} um {Timestamp}", 
                userId, request.EntryType, request.Timestamp);

            // Input-Validierung
            if (string.IsNullOrWhiteSpace(userId))
            {
                throw new ArgumentException("Benutzer-ID ist erforderlich");
            }

            if (string.IsNullOrWhiteSpace(request.EntryType))
            {
                throw new ArgumentException("Eintragstyp ist erforderlich");
            }

            // GPS-Koordinaten validieren
            if (request.LocationInfo == null)
            {
                throw new ArgumentException("Standortinformationen sind erforderlich");
            }

            if (!IsValidGpsCoordinate(request.LocationInfo.Latitude, request.LocationInfo.Longitude))
            {
                throw new ArgumentException("Ungültige GPS-Koordinaten");
            }

            // Zeiterfassungssequenz validieren
            var validationResult = await ValidateTimeEntrySequenceAsync(userId, request.EntryType, request.Timestamp);
            if (!validationResult.IsValid)
            {
                _logger.LogWarning("Ungültige Zeiterfassungssequenz für Benutzer {UserId}: {Errors}", 
                    userId, validationResult.ErrorMessage);
                throw new InvalidOperationException(validationResult.ErrorMessage);
            }

            // Arbeitstag berechnen (basierend auf Timestamp)
            var workDate = request.Timestamp.Date;

            // Zeiterfassungseintrag erstellen
            var timeEntry = new TimeEntry
            {
                Id = Guid.NewGuid().ToString(),
                UserId = userId,
                EntryType = request.EntryType.ToLower(),
                TimestampEntry = request.Timestamp,
                WorkDate = workDate,
                Notes = request.Notes?.Trim(),
                LocationInfo = new LocationInfo
                {
                    Latitude = request.LocationInfo.Latitude,
                    Longitude = request.LocationInfo.Longitude,
                    Accuracy = request.LocationInfo.Accuracy,
                    Address = request.LocationInfo.Address?.Trim()
                },
                DeviceInfo = request.DeviceInfo?.Trim(),
                CreatedAt = DateTime.UtcNow,
                UpdatedAt = DateTime.UtcNow
            };

            // In Datenbank speichern
            _context.TimeEntries.Add(timeEntry);
            await _context.SaveChangesAsync();

            // Eintrag mit Benutzerinformationen laden
            var createdEntry = await _context.TimeEntries
                .Include(te => te.User)
                .FirstAsync(te => te.Id == timeEntry.Id);

            _logger.LogInformation("Zeiterfassungseintrag {EntryId} erfolgreich erstellt für Benutzer {UserId}", 
                createdEntry.Id, userId);

            return createdEntry;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Erstellen des Zeiterfassungseintrags für Benutzer {UserId}", userId);
            throw;
        }
    }

    /// <summary>
    /// Ruft Zeiterfassungseinträge eines Benutzers mit Datumsfilterung ab
    /// </summary>
    public async Task<IEnumerable<TimeEntry>> GetUserTimeEntriesAsync(string userId, DateTime? from = null, DateTime? to = null)
    {
        try
        {
            _logger.LogInformation("Abrufen der Zeiterfassungseinträge für Benutzer {UserId} von {From} bis {To}", 
                userId, from, to);

            if (string.IsNullOrWhiteSpace(userId))
            {
                throw new ArgumentException("Benutzer-ID ist erforderlich");
            }

            var query = _context.TimeEntries
                .Include(te => te.User)
                .Where(te => te.UserId == userId);

            // Datumsfilter anwenden
            if (from.HasValue)
            {
                query = query.Where(te => te.WorkDate >= from.Value.Date);
            }

            if (to.HasValue)
            {
                query = query.Where(te => te.WorkDate <= to.Value.Date);
            }

            var entries = await query
                .OrderBy(te => te.WorkDate)
                .ThenBy(te => te.TimestampEntry)
                .ToListAsync();

            _logger.LogInformation("Erfolgreich {Count} Zeiterfassungseinträge für Benutzer {UserId} abgerufen", 
                entries.Count, userId);

            return entries;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen der Zeiterfassungseinträge für Benutzer {UserId}", userId);
            throw;
        }
    }

    /// <summary>
    /// Ruft alle Zeiterfassungseinträge für Admin-Zugriff ab
    /// </summary>
    public async Task<IEnumerable<TimeEntry>> GetAllTimeEntriesAsync(DateTime? from = null, DateTime? to = null, string? userId = null)
    {
        try
        {
            _logger.LogInformation("Abrufen aller Zeiterfassungseinträge von {From} bis {To} für Benutzer {UserId}", 
                from, to, userId ?? "alle");

            var query = _context.TimeEntries
                .Include(te => te.User)
                .AsQueryable();

            // Benutzerfilter anwenden
            if (!string.IsNullOrWhiteSpace(userId))
            {
                query = query.Where(te => te.UserId == userId);
            }

            // Datumsfilter anwenden
            if (from.HasValue)
            {
                query = query.Where(te => te.WorkDate >= from.Value.Date);
            }

            if (to.HasValue)
            {
                query = query.Where(te => te.WorkDate <= to.Value.Date);
            }

            var entries = await query
                .OrderBy(te => te.User.Nachname)
                .ThenBy(te => te.User.Vorname)
                .ThenBy(te => te.WorkDate)
                .ThenBy(te => te.TimestampEntry)
                .ToListAsync();

            _logger.LogInformation("Erfolgreich {Count} Zeiterfassungseinträge abgerufen", entries.Count);

            return entries;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen aller Zeiterfassungseinträge");
            throw;
        }
    }

    /// <summary>
    /// Ruft einen spezifischen Zeiterfassungseintrag ab
    /// </summary>
    public async Task<TimeEntry?> GetTimeEntryByIdAsync(string entryId, string? userId = null)
    {
        try
        {
            if (string.IsNullOrWhiteSpace(entryId))
            {
                return null;
            }

            _logger.LogDebug("Suche Zeiterfassungseintrag {EntryId} für Benutzer {UserId}", entryId, userId);

            var query = _context.TimeEntries
                .Include(te => te.User)
                .Where(te => te.Id == entryId);

            // Benutzerfilter anwenden wenn angegeben
            if (!string.IsNullOrWhiteSpace(userId))
            {
                query = query.Where(te => te.UserId == userId);
            }

            var entry = await query.FirstOrDefaultAsync();

            return entry;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen des Zeiterfassungseintrags {EntryId}", entryId);
            throw;
        }
    }

    /// <summary>
    /// Validiert eine Zeiterfassungssequenz für einen Benutzer
    /// </summary>
    public async Task<TimeEntryValidationResult> ValidateTimeEntrySequenceAsync(string userId, string entryType, DateTime timestamp)
    {
        try
        {
            _logger.LogDebug("Validiere Zeiterfassungssequenz für Benutzer {UserId}: {EntryType} um {Timestamp}", 
                userId, entryType, timestamp);

            // Eintragstyp validieren
            if (!ValidEntrySequences.ContainsKey(entryType))
            {
                return TimeEntryValidationResult.Failure($"Ungültiger Eintragstyp: {entryType}");
            }

            // Letzten Eintrag des Benutzers für den Arbeitstag abrufen
            var workDate = timestamp.Date;
            var lastEntry = await GetLastTimeEntryAsync(userId, workDate);

            // Wenn kein vorheriger Eintrag existiert, muss es ein "start" sein
            if (lastEntry == null)
            {
                if (entryType != "start")
                {
                    return TimeEntryValidationResult.Failure(
                        "Der erste Eintrag des Tages muss vom Typ 'start' sein", 
                        "start");
                }
                return TimeEntryValidationResult.Success("end");
            }

            // Prüfen ob der neue Eintragstyp nach dem letzten Eintrag gültig ist
            var validNextTypes = ValidEntrySequences[lastEntry.EntryType];
            if (!validNextTypes.Contains(entryType))
            {
                var expectedTypes = string.Join(" oder ", validNextTypes);
                return TimeEntryValidationResult.Failure(
                    $"Nach '{lastEntry.EntryType}' ist nur '{expectedTypes}' erlaubt, nicht '{entryType}'",
                    validNextTypes.FirstOrDefault(),
                    lastEntry);
            }

            // Zeitstempel-Validierung: neuer Eintrag muss nach dem letzten sein
            if (timestamp <= lastEntry.TimestampEntry)
            {
                return TimeEntryValidationResult.Failure(
                    $"Zeitstempel muss nach dem letzten Eintrag ({lastEntry.TimestampEntry:HH:mm}) liegen",
                    entryType,
                    lastEntry);
            }

            // Bestimme den nächsten erwarteten Eintragstyp
            var nextExpectedTypes = ValidEntrySequences[entryType];
            var nextExpected = nextExpectedTypes.FirstOrDefault();

            return TimeEntryValidationResult.Success(nextExpected, lastEntry);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei der Validierung der Zeiterfassungssequenz für Benutzer {UserId}", userId);
            throw;
        }
    }

    /// <summary>
    /// Ruft den letzten Zeiterfassungseintrag eines Benutzers ab
    /// </summary>
    public async Task<TimeEntry?> GetLastTimeEntryAsync(string userId, DateTime? workDate = null)
    {
        try
        {
            if (string.IsNullOrWhiteSpace(userId))
            {
                return null;
            }

            var targetDate = workDate?.Date ?? DateTime.Today;

            _logger.LogDebug("Suche letzten Zeiterfassungseintrag für Benutzer {UserId} am {WorkDate}", 
                userId, targetDate);

            var lastEntry = await _context.TimeEntries
                .Include(te => te.User)
                .Where(te => te.UserId == userId && te.WorkDate == targetDate)
                .OrderByDescending(te => te.TimestampEntry)
                .FirstOrDefaultAsync();

            return lastEntry;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen des letzten Zeiterfassungseintrags für Benutzer {UserId}", userId);
            throw;
        }
    }

    /// <summary>
    /// Ruft Zeiterfassungsstatistiken für einen Benutzer ab
    /// </summary>
    public async Task<TimeEntryStatistics> GetTimeEntryStatisticsAsync(string userId, DateTime from, DateTime to)
    {
        try
        {
            _logger.LogInformation("Berechne Zeiterfassungsstatistiken für Benutzer {UserId} von {From} bis {To}", 
                userId, from, to);

            if (string.IsNullOrWhiteSpace(userId))
            {
                throw new ArgumentException("Benutzer-ID ist erforderlich");
            }

            var entries = await _context.TimeEntries
                .Where(te => te.UserId == userId && te.WorkDate >= from.Date && te.WorkDate <= to.Date)
                .OrderBy(te => te.WorkDate)
                .ThenBy(te => te.TimestampEntry)
                .ToListAsync();

            var statistics = new TimeEntryStatistics
            {
                TotalEntries = entries.Count,
                FirstEntry = entries.FirstOrDefault()?.TimestampEntry,
                LastEntry = entries.LastOrDefault()?.TimestampEntry
            };

            if (entries.Count == 0)
            {
                return statistics;
            }

            // Gruppiere Einträge nach Arbeitstag
            var entriesByDay = entries.GroupBy(e => e.WorkDate).ToList();
            statistics.WorkDays = entriesByDay.Count;

            int totalWorkMinutes = 0;
            int totalBreakMinutes = 0;
            int incompleteWorkDays = 0;

            foreach (var dayGroup in entriesByDay)
            {
                var dayEntries = dayGroup.OrderBy(e => e.TimestampEntry).ToList();
                var (workMinutes, breakMinutes, isComplete) = CalculateDayWorkTime(dayEntries);
                
                totalWorkMinutes += workMinutes;
                totalBreakMinutes += breakMinutes;
                
                if (!isComplete)
                {
                    incompleteWorkDays++;
                }
            }

            statistics.TotalWorkMinutes = totalWorkMinutes;
            statistics.TotalBreakMinutes = totalBreakMinutes;
            statistics.IncompleteWorkDays = incompleteWorkDays;
            statistics.AverageWorkMinutesPerDay = statistics.WorkDays > 0 
                ? (double)totalWorkMinutes / statistics.WorkDays 
                : 0;

            _logger.LogInformation("Statistiken berechnet für Benutzer {UserId}: {WorkDays} Arbeitstage, {TotalWorkMinutes} Arbeitsminuten", 
                userId, statistics.WorkDays, statistics.TotalWorkMinutes);

            return statistics;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Berechnen der Zeiterfassungsstatistiken für Benutzer {UserId}", userId);
            throw;
        }
    }

    /// <summary>
    /// Validiert GPS-Koordinaten
    /// </summary>
    private static bool IsValidGpsCoordinate(decimal latitude, decimal longitude)
    {
        return latitude >= -90 && latitude <= 90 && longitude >= -180 && longitude <= 180;
    }

    /// <summary>
    /// Berechnet Arbeits- und Pausenzeit für einen Tag
    /// </summary>
    private static (int workMinutes, int breakMinutes, bool isComplete) CalculateDayWorkTime(List<TimeEntry> dayEntries)
    {
        if (dayEntries.Count == 0)
        {
            return (0, 0, false);
        }

        int workMinutes = 0;
        int breakMinutes = 0;
        bool isComplete = false;
        
        DateTime? workStart = null;
        DateTime? breakStart = null;

        foreach (var entry in dayEntries)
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
                    breakStart = entry.TimestampEntry;
                    break;

                case "pause_end":
                    if (breakStart.HasValue)
                    {
                        breakMinutes += (int)(entry.TimestampEntry - breakStart.Value).TotalMinutes;
                        breakStart = null;
                    }
                    workStart = entry.TimestampEntry;
                    break;

                case "end":
                    if (workStart.HasValue)
                    {
                        workMinutes += (int)(entry.TimestampEntry - workStart.Value).TotalMinutes;
                        workStart = null;
                    }
                    if (breakStart.HasValue)
                    {
                        breakMinutes += (int)(entry.TimestampEntry - breakStart.Value).TotalMinutes;
                        breakStart = null;
                    }
                    isComplete = true;
                    break;
            }
        }

        return (workMinutes, breakMinutes, isComplete);
    }
}