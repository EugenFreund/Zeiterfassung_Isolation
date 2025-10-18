using System.Text.Json.Serialization;

namespace ZeiterfassungApi.DTOs;

/// <summary>
/// Standardisierte Fehlerantwort für API-Endpoints
/// </summary>
public class ErrorResponse
{
    /// <summary>
    /// HTTP-Status-Code
    /// </summary>
    [JsonPropertyName("statusCode")]
    public int StatusCode { get; set; }

    /// <summary>
    /// Hauptfehlermeldung
    /// </summary>
    [JsonPropertyName("message")]
    public string Message { get; set; } = string.Empty;

    /// <summary>
    /// Detaillierte Fehlerbeschreibung (optional)
    /// </summary>
    [JsonPropertyName("details")]
    public string? Details { get; set; }

    /// <summary>
    /// Eindeutige Korrelations-ID für Request-Tracking
    /// </summary>
    [JsonPropertyName("correlationId")]
    public string? CorrelationId { get; set; }

    /// <summary>
    /// Zeitstempel des Fehlers
    /// </summary>
    [JsonPropertyName("timestamp")]
    public DateTime Timestamp { get; set; } = DateTime.UtcNow;

    /// <summary>
    /// Pfad der API-Route, die den Fehler verursacht hat
    /// </summary>
    [JsonPropertyName("path")]
    public string? Path { get; set; }

    /// <summary>
    /// Validierungsfehler (falls vorhanden)
    /// </summary>
    [JsonPropertyName("validationErrors")]
    public Dictionary<string, string[]>? ValidationErrors { get; set; }
}

/// <summary>
/// Spezielle Fehlerantwort für Validierungsfehler
/// </summary>
public class ValidationErrorResponse : ErrorResponse
{
    public ValidationErrorResponse()
    {
        StatusCode = 400;
        Message = "Validation failed";
        ValidationErrors = new Dictionary<string, string[]>();
    }

    public ValidationErrorResponse(Dictionary<string, string[]> validationErrors) : this()
    {
        ValidationErrors = validationErrors;
    }
}