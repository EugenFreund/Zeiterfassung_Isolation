namespace ZeiterfassungApi.Configuration;

/// <summary>
/// Konfigurationsklasse für CORS-Einstellungen
/// </summary>
public class CorsSettings
{
    public const string SectionName = "Cors";
    
    /// <summary>
    /// Erlaubte Origins für CORS
    /// </summary>
    public string[] AllowedOrigins { get; set; } = Array.Empty<string>();
    
    /// <summary>
    /// Erlaubte HTTP-Methoden
    /// </summary>
    public string[] AllowedMethods { get; set; } = Array.Empty<string>();
    
    /// <summary>
    /// Erlaubte HTTP-Header
    /// </summary>
    public string[] AllowedHeaders { get; set; } = Array.Empty<string>();
    
    /// <summary>
    /// Ob Credentials erlaubt sind
    /// </summary>
    public bool AllowCredentials { get; set; } = false;
}