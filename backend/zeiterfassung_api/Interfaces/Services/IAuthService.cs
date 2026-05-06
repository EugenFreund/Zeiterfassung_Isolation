using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Interfaces.Services;

/// <summary>
/// Interface für Authentifizierungsservices
/// </summary>
public interface IAuthService
{
    /// <summary>
    /// Verifiziert einen Benutzer mit Vor-/Nachname und initialem Passwort
    /// </summary>
    /// <param name="firstName">Vorname des Benutzers</param>
    /// <param name="lastName">Nachname des Benutzers</param>
    /// <param name="initialPassword">Initiales/temporäres Passwort</param>
    /// <returns>AuthResult mit Erfolg/Fehler-Information</returns>
    Task<AuthResult> VerifyUserAsync(string firstName, string lastName, string initialPassword);

    /// <summary>
    /// Meldet einen Benutzer mit Vor-/Nachname und Passwort an
    /// </summary>
    /// <param name="firstName">Vorname des Benutzers</param>
    /// <param name="lastName">Nachname des Benutzers</param>
    /// <param name="password">Passwort des Benutzers</param>
    /// <returns>AuthResult mit JWT-Token bei erfolgreichem Login</returns>
    Task<AuthResult> LoginAsync(string firstName, string lastName, string password);

    /// <summary>
    /// Setzt ein neues Passwort für einen Benutzer
    /// </summary>
    /// <param name="userId">ID des Benutzers</param>
    /// <param name="newPassword">Neues Passwort</param>
    /// <returns>True bei erfolgreichem Passwort-Update</returns>
    Task<bool> SetPasswordAsync(string userId, string newPassword);

    /// <summary>
    /// Generiert ein neues JWT-Token basierend auf einem bestehenden gültigen Token
    /// </summary>
    /// <param name="token">Das aktuelle, noch gültige JWT-Token</param>
    /// <returns>AuthResult mit dem neuen Token</returns>
    Task<AuthResult> RefreshTokenAsync(string token);

    /// <summary>
    /// Generiert ein JWT-Token für einen Benutzer
    /// </summary>
    /// <param name="user">Benutzer für den das Token generiert wird</param>
    /// <returns>JWT-Token als String</returns>
    Task<string> GenerateJwtTokenAsync(User user);
}

/// <summary>
/// Ergebnis einer Authentifizierungsoperation
/// </summary>
public class AuthResult
{
    /// <summary>
    /// Gibt an, ob die Authentifizierung erfolgreich war
    /// </summary>
    public bool IsSuccess { get; set; }

    /// <summary>
    /// Fehlermeldung bei nicht erfolgreicher Authentifizierung
    /// </summary>
    public string? ErrorMessage { get; set; }

    /// <summary>
    /// JWT-Token bei erfolgreicher Authentifizierung
    /// </summary>
    public string? Token { get; set; }

    /// <summary>
    /// Benutzerinformationen bei erfolgreicher Authentifizierung
    /// </summary>
    public User? User { get; set; }

    /// <summary>
    /// Token-Ablaufzeit
    /// </summary>
    public DateTime? ExpiresAt { get; set; }

    /// <summary>
    /// Gibt an, ob ein Passwort-Reset erforderlich ist
    /// </summary>
    public bool NeedsPasswordReset { get; set; }

    /// <summary>
    /// Erstellt ein erfolgreiches AuthResult
    /// </summary>
    public static AuthResult Success(string token, User user, DateTime expiresAt, bool needsPasswordReset = false)
    {
        return new AuthResult
        {
            IsSuccess = true,
            Token = token,
            User = user,
            ExpiresAt = expiresAt,
            NeedsPasswordReset = needsPasswordReset
        };
    }

    /// <summary>
    /// Erstellt ein fehlgeschlagenes AuthResult
    /// </summary>
    public static AuthResult Failure(string errorMessage)
    {
        return new AuthResult
        {
            IsSuccess = false,
            ErrorMessage = errorMessage
        };
    }
}