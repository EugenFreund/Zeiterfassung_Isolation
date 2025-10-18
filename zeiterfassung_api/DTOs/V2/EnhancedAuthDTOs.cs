using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace ZeiterfassungApi.DTOs;

// Enhanced V2 DTOs

/// <summary>
/// Erweiterte Login-Anfrage für API Version 2.0 mit zusätzlichen Sicherheitsfeatures
/// </summary>
public class EnhancedLoginRequest
{
    [Required(ErrorMessage = "Vorname ist erforderlich")]
    [StringLength(100, ErrorMessage = "Vorname darf maximal 100 Zeichen lang sein")]
    [JsonPropertyName("firstName")]
    public string FirstName { get; set; } = string.Empty;
    
    [Required(ErrorMessage = "Nachname ist erforderlich")]
    [StringLength(100, ErrorMessage = "Nachname darf maximal 100 Zeichen lang sein")]
    [JsonPropertyName("lastName")]
    public string LastName { get; set; } = string.Empty;
    
    [Required(ErrorMessage = "Passwort ist erforderlich")]
    [JsonPropertyName("password")]
    public string Password { get; set; } = string.Empty;

    /// <summary>
    /// Soll der Benutzer angemeldet bleiben (längere Token-Gültigkeit)
    /// </summary>
    [JsonPropertyName("rememberMe")]
    public bool RememberMe { get; set; } = false;

    /// <summary>
    /// Geräteinformationen für erweiterte Sicherheit
    /// </summary>
    [JsonPropertyName("deviceInfo")]
    public DeviceInfo? DeviceInfo { get; set; }
}

/// <summary>
/// Geräteinformationen für Sicherheits- und Audit-Zwecke
/// </summary>
public class DeviceInfo
{
    [JsonPropertyName("deviceId")]
    public string? DeviceId { get; set; }

    [JsonPropertyName("platform")]
    public string? Platform { get; set; }

    [JsonPropertyName("version")]
    public string? Version { get; set; }

    [JsonPropertyName("userAgent")]
    public string? UserAgent { get; set; }
}

/// <summary>
/// Erweiterte Login-Antwort für API Version 2.0
/// </summary>
public class EnhancedLoginResponse
{
    [JsonPropertyName("success")]
    public bool Success { get; set; }
    
    [JsonPropertyName("token")]
    public string Token { get; set; } = string.Empty;
    
    /// <summary>
    /// Refresh-Token für Token-Erneuerung (Neu in V2)
    /// </summary>
    [JsonPropertyName("refreshToken")]
    public string RefreshToken { get; set; } = string.Empty;
    
    [JsonPropertyName("userId")]
    public string UserId { get; set; } = string.Empty;
    
    /// <summary>
    /// Erweitertes Benutzerprofil mit zusätzlichen Informationen
    /// </summary>
    [JsonPropertyName("profile")]
    public EnhancedUserProfile Profile { get; set; } = new();
    
    [JsonPropertyName("expiresAt")]
    public DateTime ExpiresAt { get; set; }

    /// <summary>
    /// Sicherheitsinformationen (Neu in V2)
    /// </summary>
    [JsonPropertyName("security")]
    public SecurityInfo Security { get; set; } = new();
    
    [JsonPropertyName("message")]
    public string Message { get; set; } = string.Empty;
}

/// <summary>
/// Erweitertes Benutzerprofil mit zusätzlichen Feldern für V2
/// </summary>
public class EnhancedUserProfile
{
    [JsonPropertyName("id")]
    public string Id { get; set; } = string.Empty;
    
    [JsonPropertyName("firstName")]
    public string FirstName { get; set; } = string.Empty;
    
    [JsonPropertyName("lastName")]
    public string LastName { get; set; } = string.Empty;
    
    [JsonPropertyName("fullName")]
    public string FullName { get; set; } = string.Empty;
    
    [JsonPropertyName("role")]
    public string Role { get; set; } = string.Empty;
    
    [JsonPropertyName("isAdmin")]
    public bool IsAdmin { get; set; }
    
    [JsonPropertyName("isActivated")]
    public bool IsActivated { get; set; }
    
    [JsonPropertyName("lastLogin")]
    public DateTime? LastLogin { get; set; }

    /// <summary>
    /// Benutzerberechtigungen (Neu in V2)
    /// </summary>
    [JsonPropertyName("permissions")]
    public List<string> Permissions { get; set; } = new();

    /// <summary>
    /// Benutzereinstellungen (Neu in V2)
    /// </summary>
    [JsonPropertyName("preferences")]
    public UserPreferences Preferences { get; set; } = new();
}

/// <summary>
/// Benutzereinstellungen und Präferenzen
/// </summary>
public class UserPreferences
{
    [JsonPropertyName("language")]
    public string Language { get; set; } = "de-DE";

    [JsonPropertyName("timezone")]
    public string Timezone { get; set; } = "Europe/Berlin";

    [JsonPropertyName("theme")]
    public string Theme { get; set; } = "light";

    [JsonPropertyName("notifications")]
    public NotificationSettings Notifications { get; set; } = new();
}

/// <summary>
/// Benachrichtigungseinstellungen
/// </summary>
public class NotificationSettings
{
    [JsonPropertyName("email")]
    public bool Email { get; set; } = true;

    [JsonPropertyName("push")]
    public bool Push { get; set; } = true;

    [JsonPropertyName("sms")]
    public bool SMS { get; set; } = false;
}

/// <summary>
/// Sicherheitsinformationen für erweiterte Authentifizierung
/// </summary>
public class SecurityInfo
{
    [JsonPropertyName("requiresMFA")]
    public bool RequiresMFA { get; set; }

    [JsonPropertyName("lastPasswordChange")]
    public DateTime? LastPasswordChange { get; set; }

    [JsonPropertyName("loginAttempts")]
    public int LoginAttempts { get; set; }

    [JsonPropertyName("deviceRegistered")]
    public bool DeviceRegistered { get; set; }

    [JsonPropertyName("accountLocked")]
    public bool AccountLocked { get; set; }

    [JsonPropertyName("lockoutEnd")]
    public DateTime? LockoutEnd { get; set; }
}

/// <summary>
/// Token-Refresh-Anfrage für V2
/// </summary>
public class TokenRefreshRequest
{
    [Required(ErrorMessage = "Refresh-Token ist erforderlich")]
    [JsonPropertyName("refreshToken")]
    public string RefreshToken { get; set; } = string.Empty;

    [JsonPropertyName("deviceId")]
    public string? DeviceId { get; set; }
}

/// <summary>
/// Token-Refresh-Antwort für V2
/// </summary>
public class TokenRefreshResponse
{
    [JsonPropertyName("success")]
    public bool Success { get; set; }
    
    [JsonPropertyName("token")]
    public string Token { get; set; } = string.Empty;
    
    [JsonPropertyName("refreshToken")]
    public string RefreshToken { get; set; } = string.Empty;
    
    [JsonPropertyName("expiresAt")]
    public DateTime ExpiresAt { get; set; }
    
    [JsonPropertyName("message")]
    public string Message { get; set; } = string.Empty;
}