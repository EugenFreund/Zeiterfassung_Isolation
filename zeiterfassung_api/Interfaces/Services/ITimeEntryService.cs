using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Interfaces.Services;

/// <summary>
/// Interface für Zeiterfassungsservices
/// </summary>
public interface ITimeEntryService
{
    /// <summary>
    /// Erstellt einen neuen Zeiterfassungseintrag mit Validierung und GPS-Daten
    /// </summary>
    /// <param name="request">Zeiterfassungsanfrage</param>
    /// <param name="userId">ID des Benutzers</param>
    /// <returns>Erstellter Zeiterfassungseintrag</returns>
    Task<TimeEntry> CreateTimeEntryAsync(CreateTimeEntryRequest request, string userId);

    /// <summary>
    /// Ruft Zeiterfassungseinträge eines Benutzers mit Datumsfilterung ab
    /// </summary>
    /// <param name="userId">ID des Benutzers</param>
    /// <param name="from">Startdatum (optional)</param>
    /// <param name="to">Enddatum (optional)</param>
    /// <returns>Liste der Zeiterfassungseinträge</returns>
    Task<IEnumerable<TimeEntry>> GetUserTimeEntriesAsync(string userId, DateTime? from = null, DateTime? to = null);

    /// <summary>
    /// Ruft alle Zeiterfassungseinträge für Admin-Zugriff ab
    /// </summary>
    /// <param name="from">Startdatum (optional)</param>
    /// <param name="to">Enddatum (optional)</param>
    /// <param name="userId">Spezifischer Benutzer (optional)</param>
    /// <returns>Liste aller Zeiterfassungseinträge</returns>
    Task<IEnumerable<TimeEntry>> GetAllTimeEntriesAsync(DateTime? from = null, DateTime? to = null, string? userId = null);

    /// <summary>
    /// Ruft einen spezifischen Zeiterfassungseintrag ab
    /// </summary>
    /// <param name="entryId">ID des Eintrags</param>
    /// <param name="userId">ID des Benutzers (für Berechtigung)</param>
    /// <returns>Zeiterfassungseintrag oder null</returns>
    Task<TimeEntry?> GetTimeEntryByIdAsync(string entryId, string? userId = null);

    /// <summary>
    /// Validiert eine Zeiterfassungssequenz für einen Benutzer
    /// </summary>
    /// <param name="userId">ID des Benutzers</param>
    /// <param name="entryType">Typ des neuen Eintrags</param>
    /// <param name="timestamp">Zeitstempel des neuen Eintrags</param>
    /// <returns>Validierungsergebnis</returns>
    Task<TimeEntryValidationResult> ValidateTimeEntrySequenceAsync(string userId, string entryType, DateTime timestamp);

    /// <summary>
    /// Ruft den letzten Zeiterfassungseintrag eines Benutzers ab
    /// </summary>
    /// <param name="userId">ID des Benutzers</param>
    /// <param name="workDate">Arbeitstag (optional, Standard: heute)</param>
    /// <returns>Letzter Zeiterfassungseintrag oder null</returns>
    Task<TimeEntry?> GetLastTimeEntryAsync(string userId, DateTime? workDate = null);

    /// <summary>
    /// Ruft Zeiterfassungsstatistiken für einen Benutzer ab
    /// </summary>
    /// <param name="userId">ID des Benutzers</param>
    /// <param name="from">Startdatum</param>
    /// <param name="to">Enddatum</param>
    /// <returns>Zeiterfassungsstatistiken</returns>
    Task<TimeEntryStatistics> GetTimeEntryStatisticsAsync(string userId, DateTime from, DateTime to);
}

/// <summary>
/// Ergebnis einer Zeiterfassungsvalidierung
/// </summary>
public class TimeEntryValidationResult
{
    /// <summary>
    /// Gibt an, ob die Zeiterfassung gültig ist
    /// </summary>
    public bool IsValid { get; set; } = true;

    /// <summary>
    /// Liste der Validierungsfehler
    /// </summary>
    public List<string> Errors { get; set; } = new();

    /// <summary>
    /// Liste der Warnungen
    /// </summary>
    public List<string> Warnings { get; set; } = new();

    /// <summary>
    /// Erwarteter nächster Eintragstyp
    /// </summary>
    public string? ExpectedNextEntryType { get; set; }

    /// <summary>
    /// Letzter Eintrag des Benutzers
    /// </summary>
    public TimeEntry? LastEntry { get; set; }

    /// <summary>
    /// Kombinierte Fehlermeldung
    /// </summary>
    public string ErrorMessage => string.Join("; ", Errors);

    /// <summary>
    /// Kombinierte Warnmeldung
    /// </summary>
    public string WarningMessage => string.Join("; ", Warnings);

    /// <summary>
    /// Erstellt ein erfolgreiches Validierungsergebnis
    /// </summary>
    public static TimeEntryValidationResult Success(string? expectedNext = null, TimeEntry? lastEntry = null)
    {
        return new TimeEntryValidationResult
        {
            IsValid = true,
            ExpectedNextEntryType = expectedNext,
            LastEntry = lastEntry
        };
    }

    /// <summary>
    /// Erstellt ein fehlgeschlagenes Validierungsergebnis
    /// </summary>
    public static TimeEntryValidationResult Failure(string error, string? expectedNext = null, TimeEntry? lastEntry = null)
    {
        return new TimeEntryValidationResult
        {
            IsValid = false,
            Errors = new List<string> { error },
            ExpectedNextEntryType = expectedNext,
            LastEntry = lastEntry
        };
    }
}

/// <summary>
/// Zeiterfassungsstatistiken für einen Benutzer
/// </summary>
public class TimeEntryStatistics
{
    /// <summary>
    /// Gesamtanzahl der Einträge
    /// </summary>
    public int TotalEntries { get; set; }

    /// <summary>
    /// Anzahl der Arbeitstage
    /// </summary>
    public int WorkDays { get; set; }

    /// <summary>
    /// Gesamtarbeitszeit in Minuten
    /// </summary>
    public int TotalWorkMinutes { get; set; }

    /// <summary>
    /// Gesamtpausenzeit in Minuten
    /// </summary>
    public int TotalBreakMinutes { get; set; }

    /// <summary>
    /// Durchschnittliche Arbeitszeit pro Tag in Minuten
    /// </summary>
    public double AverageWorkMinutesPerDay { get; set; }

    /// <summary>
    /// Erster Zeiterfassungseintrag im Zeitraum
    /// </summary>
    public DateTime? FirstEntry { get; set; }

    /// <summary>
    /// Letzter Zeiterfassungseintrag im Zeitraum
    /// </summary>
    public DateTime? LastEntry { get; set; }

    /// <summary>
    /// Anzahl unvollständiger Arbeitstage (ohne End-Eintrag)
    /// </summary>
    public int IncompleteWorkDays { get; set; }
}