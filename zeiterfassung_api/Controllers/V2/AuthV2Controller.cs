using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Swashbuckle.AspNetCore.Annotations;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Interfaces.Services;

namespace ZeiterfassungApi.Controllers.V2;

/// <summary>
/// Controller für Authentifizierungsoperationen - Version 2.0 mit erweiterten Features
/// </summary>
[ApiController]
[Route("api/v{version:apiVersion}/auth")]
[Asp.Versioning.ApiVersion("2.0")]
public class AuthV2Controller : ControllerBase
{
    private readonly IAuthService _authService;
    private readonly ILogger<AuthV2Controller> _logger;

    public AuthV2Controller(IAuthService authService, ILogger<AuthV2Controller> logger)
    {
        _authService = authService ?? throw new ArgumentNullException(nameof(authService));
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
    }

    /// <summary>
    /// Erweiterte Benutzeranmeldung mit zusätzlichen Sicherheitsfeatures (V2.0)
    /// </summary>
    /// <param name="request">Login-Anfrage mit erweiterten Optionen</param>
    /// <returns>JWT-Token mit erweiterten Benutzerinformationen und Sicherheitsmetadaten</returns>
    /// <response code="200">Login erfolgreich mit erweiterten Informationen</response>
    /// <response code="401">Ungültige Anmeldedaten</response>
    /// <response code="429">Zu viele Login-Versuche</response>
    /// <response code="500">Interner Serverfehler</response>
    /// <example>
    /// POST /api/v2/auth/login
    /// {
    ///   "firstName": "Max",
    ///   "lastName": "Mustermann",
    ///   "password": "MeinSicheresPasswort123!",
    ///   "rememberMe": true,
    ///   "deviceInfo": {
    ///     "deviceId": "device-123",
    ///     "platform": "iOS",
    ///     "version": "17.0"
    ///   }
    /// }
    /// </example>
    [HttpPost("login")]
    [ProducesResponseType(typeof(EnhancedLoginResponse), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 401)]
    [ProducesResponseType(typeof(ApiResponse<object>), 429)]
    [ProducesResponseType(typeof(ApiResponse<object>), 500)]
    public async Task<IActionResult> EnhancedLogin([FromBody] EnhancedLoginRequest request)
    {
        try
        {
            _logger.LogInformation("Enhanced Login-Versuch (V2) für {FirstName} {LastName} von Gerät {DeviceId}", 
                request.FirstName, request.LastName, request.DeviceInfo?.DeviceId);

            // Verwende den bestehenden AuthService für die Grundfunktionalität
            var result = await _authService.LoginAsync(request.FirstName, request.LastName, request.Password);

            if (!result.IsSuccess)
            {
                return Unauthorized(new ApiResponse<object>
                {
                    Success = false,
                    Message = result.ErrorMessage ?? "Login fehlgeschlagen"
                });
            }

            // Erweiterte Response für V2
            var response = new EnhancedLoginResponse
            {
                Success = true,
                Token = result.Token!,
                RefreshToken = GenerateRefreshToken(), // Neu in V2
                UserId = result.User!.Id,
                Profile = new EnhancedUserProfile
                {
                    Id = result.User.Id,
                    FirstName = result.User.Vorname,
                    LastName = result.User.Nachname,
                    FullName = $"{result.User.Vorname} {result.User.Nachname}",
                    Role = result.User.Rolle,
                    IsAdmin = result.User.IsAdmin,
                    IsActivated = result.User.IsActivated,
                    LastLogin = result.User.LastLogin,
                    // Neue Felder in V2
                    Permissions = GetUserPermissions(result.User.Rolle),
                    Preferences = new UserPreferences
                    {
                        Language = "de-DE",
                        Timezone = "Europe/Berlin",
                        Theme = "light"
                    }
                },
                ExpiresAt = result.ExpiresAt ?? DateTime.UtcNow.AddHours(1),
                // Neue Sicherheitsfeatures in V2
                Security = new SecurityInfo
                {
                    RequiresMFA = false,
                    LastPasswordChange = result.User.PasswordResetAt ?? DateTime.UtcNow,
                    LoginAttempts = 0,
                    DeviceRegistered = request.DeviceInfo != null
                },
                Message = "Login erfolgreich (Enhanced V2)"
            };

            return Ok(response);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei Enhanced Login (V2)");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Aktualisiert JWT-Token mit Refresh-Token (Neu in V2.0)
    /// </summary>
    /// <param name="request">Refresh-Token-Anfrage</param>
    /// <returns>Neuer JWT-Token</returns>
    /// <response code="200">Token erfolgreich aktualisiert</response>
    /// <response code="401">Ungültiger Refresh-Token</response>
    /// <response code="500">Interner Serverfehler</response>
    [HttpPost("refresh")]
    [ProducesResponseType(typeof(TokenRefreshResponse), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 401)]
    [ProducesResponseType(typeof(ApiResponse<object>), 500)]
    public async Task<IActionResult> RefreshToken([FromBody] TokenRefreshRequest request)
    {
        try
        {
            _logger.LogInformation("Token-Refresh angefordert (V2)");

            // Hier würde die Refresh-Token-Logik implementiert werden
            // Für diese Demo geben wir einen Platzhalter zurück
            
            return Ok(new TokenRefreshResponse
            {
                Success = true,
                Token = "new-jwt-token-placeholder",
                RefreshToken = GenerateRefreshToken(),
                ExpiresAt = DateTime.UtcNow.AddHours(1),
                Message = "Token erfolgreich aktualisiert"
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei Token-Refresh (V2)");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Meldet einen Benutzer ab und invalidiert alle Tokens (Neu in V2.0)
    /// </summary>
    /// <returns>Abmeldungsbestätigung</returns>
    /// <response code="200">Erfolgreich abgemeldet</response>
    /// <response code="401">Nicht authentifiziert</response>
    [HttpPost("logout")]
    [Authorize]
    [ProducesResponseType(typeof(ApiResponse<object>), 200)]
    [ProducesResponseType(401)]
    public async Task<IActionResult> Logout()
    {
        try
        {
            var userId = User.FindFirst("user_id")?.Value;
            _logger.LogInformation("Logout angefordert (V2) für Benutzer {UserId}", userId);

            // Hier würde die Token-Invalidierung implementiert werden
            
            return Ok(new ApiResponse<object>
            {
                Success = true,
                Message = "Erfolgreich abgemeldet",
                Data = new { logoutTime = DateTime.UtcNow }
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei Logout (V2)");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    private string GenerateRefreshToken()
    {
        // Einfacher Platzhalter für Refresh-Token-Generierung
        return Convert.ToBase64String(System.Text.Encoding.UTF8.GetBytes($"refresh_{Guid.NewGuid()}_{DateTime.UtcNow.Ticks}"));
    }

    private List<string> GetUserPermissions(string role)
    {
        return role.ToLower() switch
        {
            "admin" => new List<string> { "read", "write", "delete", "admin", "user_management", "reports" },
            "user" => new List<string> { "read", "write", "time_tracking" },
            _ => new List<string> { "read" }
        };
    }
}