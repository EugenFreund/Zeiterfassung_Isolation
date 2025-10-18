using System.ComponentModel.DataAnnotations;

namespace ZeiterfassungApi.Configuration;

/// <summary>
/// Konfigurationsklasse für Health Check-Einstellungen
/// </summary>
public class HealthCheckSettings
{
    public const string SectionName = "HealthChecks";
    
    /// <summary>
    /// Ob Health Checks aktiviert sind
    /// </summary>
    public bool Enabled { get; set; } = true;
    
    /// <summary>
    /// Timeout für Datenbank-Health Checks in Sekunden
    /// </summary>
    [Range(1, 60)]
    public int DatabaseTimeoutSeconds { get; set; } = 10;
    
    /// <summary>
    /// Ob detaillierte Ausgabe in Health Check-Responses aktiviert ist
    /// </summary>
    public bool DetailedOutput { get; set; } = false;
    
    /// <summary>
    /// Intervall für Health Check-Evaluierung in Sekunden
    /// </summary>
    [Range(10, 300)]
    public int EvaluationIntervalSeconds { get; set; } = 30;
    
    /// <summary>
    /// Maximale Anzahl von History-Einträgen pro Endpoint
    /// </summary>
    [Range(10, 1000)]
    public int MaxHistoryEntries { get; set; } = 50;
}