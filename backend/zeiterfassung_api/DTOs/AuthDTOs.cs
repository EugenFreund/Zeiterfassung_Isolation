using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace ZeiterfassungApi.DTOs;

// Authentication Request DTOs

/// <summary>
/// Anfrage zur Benutzerverifikation mit initialem Passwort
/// </summary>
public class VerifyUserRequest
{
    [Required(ErrorMessage = "Vorname ist erforderlich")]
    [StringLength(100, ErrorMessage = "Vorname darf maximal 100 Zeichen lang sein")]
    [JsonPropertyName("firstName")]
    public string FirstName { get; set; } = string.Empty;
    
    [Required(ErrorMessage = "Nachname ist erforderlich")]
    [StringLength(100, ErrorMessage = "Nachname darf maximal 100 Zeichen lang sein")]
    [JsonPropertyName("lastName")]
    public string LastName { get; set; } = string.Empty;
    
    [Required(ErrorMessage = "Initiales Passwort ist erforderlich")]
    [JsonPropertyName("initialPassword")]
    public string InitialPassword { get; set; } = string.Empty;
}

/// <summary>
/// Anfrage für Benutzeranmeldung mit Vor-/Nachname und Passwort
/// </summary>
public class LoginRequest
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
}

/// <summary>
/// Anfrage zum Setzen eines neuen Passworts für einen Benutzer
/// </summary>
public class SetPasswordRequest
{
    [Required(ErrorMessage = "Benutzer-ID ist erforderlich")]
    [JsonPropertyName("userId")]
    public string UserId { get; set; } = string.Empty;
    
    [Required(ErrorMessage = "Neues Passwort ist erforderlich")]
    [StringLength(100, MinimumLength = 8, ErrorMessage = "Passwort muss zwischen 8 und 100 Zeichen lang sein")]
    [RegularExpression(@"^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).{8,}$", 
        ErrorMessage = "Passwort muss mindestens 8 Zeichen lang sein und Groß-, Kleinbuchstaben sowie Zahlen enthalten")]
    [JsonPropertyName("newPassword")]
    public string NewPassword { get; set; } = string.Empty;
}

// Authentication Response DTOs

/// <summary>
/// Antwort bei erfolgreicher Authentifizierung mit JWT-Token und Benutzerprofil
/// </summary>
public class AuthResponse
{
    [JsonPropertyName("token")]
    public string Token { get; set; } = string.Empty;
    
    [JsonPropertyName("profile")]
    public UserProfile Profile { get; set; } = new();
    
    [JsonPropertyName("expiresAt")]
    public DateTime ExpiresAt { get; set; }
}

/// <summary>
/// Benutzerprofil mit grundlegenden Informationen und Berechtigungen
/// </summary>
public class UserProfile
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
}

// Legacy DTOs (keeping for backward compatibility)
public class UserCheckRequest
{
    [Required]
    [JsonPropertyName("firstName")]
    public string FirstName { get; set; } = string.Empty;
    
    [Required]
    [JsonPropertyName("lastName")]
    public string LastName { get; set; } = string.Empty;
}

public class UserLoginRequest
{
    [Required]
    [JsonPropertyName("firstName")]
    public string FirstName { get; set; } = string.Empty;
    
    [Required]
    [JsonPropertyName("lastName")]
    public string LastName { get; set; } = string.Empty;
    
    [Required]
    [JsonPropertyName("password")]
    public string Password { get; set; } = string.Empty;
}

public class UserCheckResponse
{
    [JsonPropertyName("success")]
    public bool Success { get; set; }
    
    [JsonPropertyName("userExists")]
    public bool UserExists { get; set; }
    
    [JsonPropertyName("isActivated")]
    public bool IsActivated { get; set; }
    
    [JsonPropertyName("needsInitialSetup")]
    public bool NeedsInitialSetup { get; set; }
    
    [JsonPropertyName("needsLogin")]
    public bool NeedsLogin { get; set; }
    
    [JsonPropertyName("role")]
    public string? Role { get; set; }
    
    [JsonPropertyName("isAdmin")]
    public bool IsAdmin { get; set; }
    
    [JsonPropertyName("message")]
    public string Message { get; set; } = string.Empty;
}

public class LoginResponse
{
    [JsonPropertyName("success")]
    public bool Success { get; set; }
    
    [JsonPropertyName("token")]
    public string? Token { get; set; }
    
    [JsonPropertyName("userId")]
    public string? UserId { get; set; }
    
    [JsonPropertyName("firstName")]
    public string? FirstName { get; set; }
    
    [JsonPropertyName("lastName")]
    public string? LastName { get; set; }
    
    [JsonPropertyName("role")]
    public string? Role { get; set; }
    
    [JsonPropertyName("isAdmin")]
    public bool IsAdmin { get; set; }
    
    [JsonPropertyName("message")]
    public string Message { get; set; } = string.Empty;
    
    [JsonPropertyName("expiresAt")]
    public DateTime? ExpiresAt { get; set; }

    [JsonPropertyName("needsPasswordReset")]
    public bool NeedsPasswordReset { get; set; }
}

// Generic API Response

/// <summary>
/// Generische API-Antwort mit Erfolgs-/Fehlerstatus und optionalen Daten
/// </summary>
/// <typeparam name="T">Typ der zurückgegebenen Daten</typeparam>
public class ApiResponse<T>
{
    [JsonPropertyName("success")]
    public bool Success { get; set; }
    
    [JsonPropertyName("data")]
    public T? Data { get; set; }
    
    [JsonPropertyName("message")]
    public string Message { get; set; } = string.Empty;
    
    [JsonPropertyName("errorMessage")]
    public string? ErrorMessage { get; set; }
}