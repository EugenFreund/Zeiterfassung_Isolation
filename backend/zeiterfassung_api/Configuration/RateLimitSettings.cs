namespace ZeiterfassungApi.Configuration;

/// <summary>
/// Konfigurationsklasse für Rate Limiting-Einstellungen
/// </summary>
public class RateLimitSettings
{
    public const string SectionName = "RateLimit";

    /// <summary>
    /// Maximale Anzahl von Requests pro Zeitfenster
    /// </summary>
    public int MaxRequests { get; set; } = 10;

    /// <summary>
    /// Zeitfenster in Minuten
    /// </summary>
    public int TimeWindowMinutes { get; set; } = 1;

    /// <summary>
    /// Pfade, die durch Rate Limiting geschützt werden sollen
    /// </summary>
    public string[] ProtectedPaths { get; set; } = Array.Empty<string>();

    /// <summary>
    /// Konvertiert die Einstellungen zu RateLimitOptions
    /// </summary>
    public ZeiterfassungApi.Middleware.RateLimitOptions ToRateLimitOptions()
    {
        return new ZeiterfassungApi.Middleware.RateLimitOptions
        {
            MaxRequests = MaxRequests,
            TimeWindow = TimeSpan.FromMinutes(TimeWindowMinutes),
            ProtectedPaths = ProtectedPaths
        };
    }
}