using System.ComponentModel.DataAnnotations;

namespace ZeiterfassungApi.Configuration;

/// <summary>
/// Konfigurationsklasse für Datenbankeinstellungen
/// </summary>
public class DatabaseSettings
{
    public const string SectionName = "Database";
    
    /// <summary>
    /// Command Timeout in Sekunden für Datenbankoperationen
    /// </summary>
    [Range(1, 300)]
    public int CommandTimeout { get; set; } = 30;
    
    /// <summary>
    /// Maximale Anzahl von Wiederholungsversuchen bei Datenbankfehlern
    /// </summary>
    [Range(0, 10)]
    public int MaxRetryCount { get; set; } = 3;
    
    /// <summary>
    /// Maximale Verzögerung zwischen Wiederholungsversuchen
    /// </summary>
    public TimeSpan MaxRetryDelay { get; set; } = TimeSpan.FromSeconds(30);
    
    /// <summary>
    /// Ob sensitive Daten in Logs angezeigt werden sollen (nur Development)
    /// </summary>
    public bool EnableSensitiveDataLogging { get; set; } = false;
    
    /// <summary>
    /// Ob detaillierte Fehlermeldungen angezeigt werden sollen (nur Development)
    /// </summary>
    public bool EnableDetailedErrors { get; set; } = false;
    
    /// <summary>
    /// Maximale Anzahl von Verbindungen im Connection Pool
    /// </summary>
    [Range(1, 1000)]
    public int MaxPoolSize { get; set; } = 100;
    
    /// <summary>
    /// Minimale Anzahl von Verbindungen im Connection Pool
    /// </summary>
    [Range(0, 100)]
    public int MinPoolSize { get; set; } = 0;
    
    /// <summary>
    /// Connection Lifetime in Sekunden
    /// </summary>
    [Range(0, 3600)]
    public int ConnectionLifetime { get; set; } = 0;
}