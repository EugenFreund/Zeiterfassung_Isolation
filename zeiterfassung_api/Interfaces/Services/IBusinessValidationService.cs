using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Interfaces.Services;

/// <summary>
/// Interface für Geschäftslogik-Validierungsservices
/// </summary>
public interface IBusinessValidationService
{
    /// <summary>
    /// Validiert Zeiterfassungssequenzen (start vor end, keine Überlappungen)
    /// </summary>
    /// <param name="userId">ID des Benutzers</param>
    /// <param name="entryType">Typ des neuen Eintrags</param>
    /// <param name="timestamp">Zeitstempel des neuen Eintrags</param>
    /// <param name="workDate">Arbeitstag</param>
    /// <returns>Validierungsergebnis</returns>
    Task<BusinessValidationResult> ValidateTimeEntrySequenceAsync(string userId, string entryType, DateTime timestamp, DateTime workDate);

    /// <summary>
    /// Prüft auf Duplikate bei Benutzererstellung (Name-Kombination)
    /// </summary>
    /// <param name="firstName">Vorname</param>
    /// <param name="lastName">Nachname</param>
    /// <param name="excludeUserId">Benutzer-ID die ausgeschlossen werden soll (für Updates)</param>
    /// <returns>Validierungsergebnis</returns>
    Task<BusinessValidationResult> ValidateUserDuplicateAsync(string firstName, string lastName, string? excludeUserId = null);

    /// <summary>
    /// Validiert GPS-Koordinaten (gültige Breiten-/Längengrad-Bereiche)
    /// </summary>
    /// <param name="latitude">Breitengrad</param>
    /// <param name="longitude">Längengrad</param>
    /// <param name="accuracy">Genauigkeit (optional)</param>
    /// <returns>Validierungsergebnis</returns>
    BusinessValidationResult ValidateGpsCoordinates(decimal latitude, decimal longitude, double? accuracy = null);

    /// <summary>
    /// Erstellt Audit-Log für kritische Operationen
    /// </summary>
    /// <param name="operation">Art der Operation</param>
    /// <param name="userId">Benutzer der die Operation ausführt</param>
    /// <param name="targetUserId">Zielbenutzer (optional)</param>
    /// <param name="details">Zusätzliche Details</param>
    /// <param name="ipAddress">IP-Adresse (optional)</param>
    /// <returns>Task</returns>
    Task CreateAuditLogAsync(string operation, string userId, string? targetUserId = null, string? details = null, string? ipAddress = null);

    /// <summary>
    /// Validiert Zeiterfassungsüberlappungen
    /// </summary>
    /// <param name="userId">ID des Benutzers</param>
    /// <param name="startTime">Startzeit</param>
    /// <param name="endTime">Endzeit</param>
    /// <param name="excludeEntryId">Eintrag-ID die ausgeschlossen werden soll</param>
    /// <returns>Validierungsergebnis</returns>
    Task<BusinessValidationResult> ValidateTimeEntryOverlapAsync(string userId, DateTime startTime, DateTime endTime, string? excludeEntryId = null);

    /// <summary>
    /// Validiert Geschäftsregeln für Zeiterfassung
    /// </summary>
    /// <param name="userId">ID des Benutzers</param>
    /// <param name="entryType">Typ des Eintrags</param>
    /// <param name="timestamp">Zeitstempel</param>
    /// <returns>Validierungsergebnis</returns>
    Task<BusinessValidationResult> ValidateBusinessRulesAsync(string userId, string entryType, DateTime timestamp);
}

/// <summary>
/// Ergebnis einer Geschäftslogik-Validierung
/// </summary>
public class BusinessValidationResult
{
    /// <summary>
    /// Gibt an, ob die Validierung erfolgreich war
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
    /// Zusätzliche Informationen
    /// </summary>
    public Dictionary<string, object> AdditionalInfo { get; set; } = new();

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
    public static BusinessValidationResult Success(string? message = null)
    {
        var result = new BusinessValidationResult { IsValid = true };
        if (!string.IsNullOrEmpty(message))
        {
            result.AdditionalInfo["message"] = message;
        }
        return result;
    }

    /// <summary>
    /// Erstellt ein fehlgeschlagenes Validierungsergebnis
    /// </summary>
    public static BusinessValidationResult Failure(string error)
    {
        return new BusinessValidationResult
        {
            IsValid = false,
            Errors = new List<string> { error }
        };
    }

    /// <summary>
    /// Erstellt ein Validierungsergebnis mit Warnung
    /// </summary>
    public static BusinessValidationResult Warning(string warning)
    {
        return new BusinessValidationResult
        {
            IsValid = true,
            Warnings = new List<string> { warning }
        };
    }

    /// <summary>
    /// Fügt einen Fehler hinzu
    /// </summary>
    public void AddError(string error)
    {
        Errors.Add(error);
        IsValid = false;
    }

    /// <summary>
    /// Fügt eine Warnung hinzu
    /// </summary>
    public void AddWarning(string warning)
    {
        Warnings.Add(warning);
    }
}