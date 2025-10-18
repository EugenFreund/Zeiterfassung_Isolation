namespace ZeiterfassungApi.Configuration;

/// <summary>
/// Konfigurationsklasse für JWT-Einstellungen
/// </summary>
public class JwtSettings
{
    public const string SectionName = "JwtSettings";
    
    /// <summary>
    /// Geheimer Schlüssel für JWT-Token-Signierung
    /// </summary>
    public string SecretKey { get; set; } = string.Empty;
    
    /// <summary>
    /// JWT Token Aussteller
    /// </summary>
    public string Issuer { get; set; } = string.Empty;
    
    /// <summary>
    /// JWT Token Zielgruppe
    /// </summary>
    public string Audience { get; set; } = string.Empty;
    
    /// <summary>
    /// Token-Gültigkeitsdauer in Minuten
    /// </summary>
    public int ExpirationInMinutes { get; set; } = 60;
}