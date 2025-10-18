using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using ZeiterfassungApi.Configuration;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.Interfaces.Services;
using ZeiterfassungApi.Models;
using ZeiterfassungApi.Services;
using ZeiterfassungApi.Services.Interfaces;
using AuthResult = ZeiterfassungApi.Interfaces.Services.AuthResult;

namespace ZeiterfassungApi.Services.Implementations;

/// <summary>
/// Implementierung des Authentifizierungsservices
/// </summary>
public class AuthService : IAuthService
{
    private readonly ZeiterfassungDbContext _context;
    private readonly JwtSettings _jwtSettings;
    private readonly ILogger<AuthService> _logger;
    private readonly IAuditLoggingService _auditService;

    public AuthService(
        ZeiterfassungDbContext context,
        IOptions<JwtSettings> jwtSettings,
        ILogger<AuthService> logger,
        IAuditLoggingService auditService)
    {
        _context = context ?? throw new ArgumentNullException(nameof(context));
        _jwtSettings = jwtSettings?.Value ?? throw new ArgumentNullException(nameof(jwtSettings));
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
        _auditService = auditService ?? throw new ArgumentNullException(nameof(auditService));
    }

    /// <summary>
    /// Verifiziert einen Benutzer mit Vor-/Nachname und initialem Passwort
    /// </summary>
    public async Task<AuthResult> VerifyUserAsync(string firstName, string lastName, string initialPassword)
    {
        try
        {
            _logger.LogInformation("Benutzerverifikation gestartet für {FirstName} {LastName}", firstName, lastName);

            // Input-Validierung
            if (string.IsNullOrWhiteSpace(firstName) || string.IsNullOrWhiteSpace(lastName) || string.IsNullOrWhiteSpace(initialPassword))
            {
                _logger.LogWarning("Ungültige Eingabedaten bei Benutzerverifikation");
                return AuthResult.Failure("Vor- und Nachname sowie Passwort sind erforderlich");
            }

            // Benutzer in Datenbank suchen
            var user = await _context.Users
                .FirstOrDefaultAsync(u => u.Vorname == firstName && u.Nachname == lastName);

            if (user == null)
            {
                _logger.LogWarning("Benutzer {FirstName} {LastName} nicht gefunden", firstName, lastName);
                return AuthResult.Failure("Benutzer nicht gefunden");
            }

            // Prüfen ob Benutzer bereits aktiviert ist
            if (user.IsActivated && !user.PasswordResetRequired)
            {
                _logger.LogWarning("Benutzer {UserId} ist bereits aktiviert", user.Id);
                return AuthResult.Failure("Benutzer ist bereits aktiviert. Verwenden Sie die Login-Funktion");
            }

            // Passwort verifizieren
            if (!PasswordSecurityService.VerifyPassword(initialPassword, user.PasswordHash))
            {
                _logger.LogWarning("Ungültiges initiales Passwort für Benutzer {UserId}", user.Id);
                
                // Audit-Log für fehlgeschlagene Verifikation
                await _auditService.LogAuthenticationEventAsync(
                    AuditOperations.UserVerification, 
                    user.Id, 
                    $"{user.Vorname} {user.Nachname}", 
                    false, 
                    failureReason: "Invalid password");
                
                return AuthResult.Failure("Ungültiges Passwort");
            }

            // Audit-Log für erfolgreiche Verifikation
            await _auditService.LogAuthenticationEventAsync(
                AuditOperations.UserVerification, 
                user.Id, 
                $"{user.Vorname} {user.Nachname}", 
                true);

            _logger.LogInformation("Benutzerverifikation erfolgreich für {UserId}", user.Id);
            return AuthResult.Success(string.Empty, user, DateTime.UtcNow); // Kein Token bei Verifikation
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei Benutzerverifikation für {FirstName} {LastName}", firstName, lastName);
            return AuthResult.Failure("Ein Fehler ist aufgetreten. Bitte versuchen Sie es später erneut");
        }
    }

    /// <summary>
    /// Meldet einen Benutzer mit Vor-/Nachname und Passwort an
    /// </summary>
    public async Task<AuthResult> LoginAsync(string firstName, string lastName, string password)
    {
        try
        {
            _logger.LogInformation("Login-Versuch für {FirstName} {LastName}", firstName, lastName);

            // Input-Validierung
            if (string.IsNullOrWhiteSpace(firstName) || string.IsNullOrWhiteSpace(lastName) || string.IsNullOrWhiteSpace(password))
            {
                _logger.LogWarning("Ungültige Eingabedaten bei Login");
                return AuthResult.Failure("Vor- und Nachname sowie Passwort sind erforderlich");
            }

            // Benutzer in Datenbank suchen
            var user = await _context.Users
                .FirstOrDefaultAsync(u => u.Vorname == firstName && u.Nachname == lastName);

            if (user == null)
            {
                _logger.LogWarning("Login-Versuch für nicht existierenden Benutzer {FirstName} {LastName}", firstName, lastName);
                return AuthResult.Failure("Ungültige Anmeldedaten");
            }

            // Prüfen ob Benutzer aktiviert ist
            if (!user.IsActivated)
            {
                _logger.LogWarning("Login-Versuch für nicht aktivierten Benutzer {UserId}", user.Id);
                return AuthResult.Failure("Benutzer ist nicht aktiviert. Bitte verwenden Sie zunächst die Verifikation");
            }

            // Passwort verifizieren
            if (!PasswordSecurityService.VerifyPassword(password, user.PasswordHash))
            {
                _logger.LogWarning("Ungültiges Passwort bei Login für Benutzer {UserId}", user.Id);
                
                // Audit-Log für fehlgeschlagenen Login
                await _auditService.LogAuthenticationEventAsync(
                    AuditOperations.LoginFailed, 
                    user.Id, 
                    $"{user.Vorname} {user.Nachname}", 
                    false, 
                    failureReason: "Invalid password");
                
                return AuthResult.Failure("Ungültige Anmeldedaten");
            }

            // Prüfen ob Passwort-Reset erforderlich ist
            if (PasswordSecurityService.IsPasswordResetRequired(user))
            {
                _logger.LogInformation("Passwort-Reset erforderlich für Benutzer {UserId}", user.Id);
                return AuthResult.Failure("Passwort-Reset erforderlich. Bitte setzen Sie ein neues Passwort");
            }

            // LastLogin aktualisieren
            user.LastLogin = DateTime.UtcNow;
            await _context.SaveChangesAsync();

            // JWT-Token generieren
            var token = await GenerateJwtTokenAsync(user);
            var expiresAt = DateTime.UtcNow.AddMinutes(_jwtSettings.ExpirationInMinutes);

            // Audit-Log für erfolgreichen Login
            await _auditService.LogAuthenticationEventAsync(
                AuditOperations.Login, 
                user.Id, 
                $"{user.Vorname} {user.Nachname}", 
                true);

            _logger.LogInformation("Erfolgreicher Login für Benutzer {UserId}", user.Id);
            return AuthResult.Success(token, user, expiresAt);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei Login für {FirstName} {LastName}", firstName, lastName);
            return AuthResult.Failure("Ein Fehler ist aufgetreten. Bitte versuchen Sie es später erneut");
        }
    }

    /// <summary>
    /// Setzt ein neues Passwort für einen Benutzer
    /// </summary>
    public async Task<bool> SetPasswordAsync(string userId, string newPassword)
    {
        try
        {
            _logger.LogInformation("Passwort-Update gestartet für Benutzer {UserId}", userId);

            // Input-Validierung
            if (string.IsNullOrWhiteSpace(userId) || string.IsNullOrWhiteSpace(newPassword))
            {
                _logger.LogWarning("Ungültige Eingabedaten bei Passwort-Update");
                return false;
            }

            // Passwort-Stärke validieren
            var passwordValidation = PasswordSecurityService.ValidatePasswordStrength(newPassword);
            if (!passwordValidation.IsValid)
            {
                _logger.LogWarning("Schwaches Passwort bei Update für Benutzer {UserId}: {Errors}", 
                    userId, string.Join(", ", passwordValidation.Errors));
                return false;
            }

            // Benutzer in Datenbank suchen
            var user = await _context.Users.FirstOrDefaultAsync(u => u.Id == userId);
            if (user == null)
            {
                _logger.LogWarning("Benutzer {UserId} nicht gefunden bei Passwort-Update", userId);
                return false;
            }

            // Neues Passwort hashen und speichern
            user.PasswordHash = PasswordSecurityService.HashPassword(newPassword);
            user.IsActivated = true;
            user.PasswordResetRequired = false;
            user.PasswordResetAt = DateTime.UtcNow;
            user.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            // Audit-Log für Passwort-Änderung
            await _auditService.LogPasswordOperationAsync(
                AuditOperations.PasswordSet, 
                userId);

            _logger.LogInformation("Passwort erfolgreich aktualisiert für Benutzer {UserId}", userId);
            return true;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei Passwort-Update für Benutzer {UserId}", userId);
            return false;
        }
    }

    /// <summary>
    /// Generiert ein JWT-Token für einen Benutzer mit allen erforderlichen Claims
    /// </summary>
    public Task<string> GenerateJwtTokenAsync(User user)
    {
        try
        {
            if (user == null)
                throw new ArgumentNullException(nameof(user));

            _logger.LogDebug("JWT-Token-Generierung für Benutzer {UserId}", user.Id);

            // Claims für den JWT-Token erstellen - alle erforderlichen Claims gemäß Task 3.2
            var claims = new List<Claim>
            {
                // Standard JWT Claims
                new(JwtRegisteredClaimNames.Sub, user.Id),
                new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
                new(JwtRegisteredClaimNames.Iat, DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString(), ClaimValueTypes.Integer64),
                new(JwtRegisteredClaimNames.Exp, DateTimeOffset.UtcNow.AddMinutes(_jwtSettings.ExpirationInMinutes).ToUnixTimeSeconds().ToString(), ClaimValueTypes.Integer64),
                new(JwtRegisteredClaimNames.Iss, _jwtSettings.Issuer),
                new(JwtRegisteredClaimNames.Aud, _jwtSettings.Audience),
                
                // Standard ASP.NET Core Claims
                new(ClaimTypes.NameIdentifier, user.Id),
                new(ClaimTypes.Name, user.FullName),
                new(ClaimTypes.GivenName, user.Vorname),
                new(ClaimTypes.Surname, user.Nachname),
                new(ClaimTypes.Role, user.Rolle),
                
                // Custom Claims für erweiterte Funktionalität
                new("user_id", user.Id),
                new("first_name", user.Vorname),
                new("last_name", user.Nachname),
                new("full_name", user.FullName),
                new("role", user.Rolle),
                new("is_admin", user.IsAdmin.ToString().ToLower()),
                new("is_activated", user.IsActivated.ToString().ToLower()),
                new("created_at", user.CreatedAt.ToString("O")),
                new("last_login", user.LastLogin?.ToString("O") ?? "")
            };

            // Zusätzliche rollenspezifische Claims
            if (user.IsAdmin)
            {
                claims.Add(new Claim("admin_access", "true"));
                claims.Add(new Claim("permissions", "admin,user,read,write,delete"));
            }
            else
            {
                claims.Add(new Claim("permissions", "user,read,write"));
            }

            // Signing Key erstellen
            var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwtSettings.SecretKey));
            var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

            // Token-Descriptor erstellen mit allen Validierungsparametern
            var tokenDescriptor = new SecurityTokenDescriptor
            {
                Subject = new ClaimsIdentity(claims),
                Expires = DateTime.UtcNow.AddMinutes(_jwtSettings.ExpirationInMinutes),
                NotBefore = DateTime.UtcNow,
                IssuedAt = DateTime.UtcNow,
                Issuer = _jwtSettings.Issuer,
                Audience = _jwtSettings.Audience,
                SigningCredentials = credentials
            };

            // Token erstellen und serialisieren
            var tokenHandler = new JwtSecurityTokenHandler();
            var token = tokenHandler.CreateToken(tokenDescriptor);
            var tokenString = tokenHandler.WriteToken(token);

            _logger.LogInformation("JWT-Token erfolgreich generiert für Benutzer {UserId} mit Rolle {Role}", 
                user.Id, user.Rolle);
            
            // Token-Details für Debugging (nur in Development)
            if (_logger.IsEnabled(LogLevel.Debug))
            {
                _logger.LogDebug("Token Claims: {Claims}", 
                    string.Join(", ", claims.Select(c => $"{c.Type}={c.Value}")));
                _logger.LogDebug("Token Expires: {ExpiresAt}", tokenDescriptor.Expires);
            }

            return Task.FromResult(tokenString);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei JWT-Token-Generierung für Benutzer {UserId}", user?.Id);
            throw;
        }
    }
}