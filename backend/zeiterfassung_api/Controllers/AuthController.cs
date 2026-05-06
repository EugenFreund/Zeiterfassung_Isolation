using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Swashbuckle.AspNetCore.Annotations;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Interfaces.Services;

namespace ZeiterfassungApi.Controllers;

/// <summary>
/// Controller für Authentifizierungsoperationen
/// </summary>
[ApiController]
[Route("api/v{version:apiVersion}/[controller]")]
[Asp.Versioning.ApiVersion("1.0")]
public class AuthController : ControllerBase
{
    private readonly IAuthService _authService;
    private readonly ILogger<AuthController> _logger;

    public AuthController(IAuthService authService, ILogger<AuthController> logger)
    {
        _authService = authService ?? throw new ArgumentNullException(nameof(authService));
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
    }

    /// <summary>
    /// Verifiziert einen Benutzer mit initialem Passwort
    /// </summary>
    /// <param name="request">Verifikationsanfrage mit Vor-/Nachname und initialem Passwort</param>
    /// <returns>Verifikationsergebnis mit Benutzer-ID bei Erfolg</returns>
    /// <response code="200">Benutzer erfolgreich verifiziert</response>
    /// <response code="400">Ungültige Verifikationsdaten oder Benutzer nicht gefunden</response>
    /// <response code="500">Interner Serverfehler</response>
    /// <example>
    /// POST /api/auth/verify
    /// {
    ///   "firstName": "Max",
    ///   "lastName": "Mustermann", 
    ///   "initialPassword": "temp123456"
    /// }
    /// </example>
    [HttpPost("verify")]
    [ProducesResponseType(typeof(ApiResponse<object>), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 400)]
    [ProducesResponseType(typeof(ApiResponse<object>), 500)]
    public async Task<IActionResult> VerifyUser([FromBody] VerifyUserRequest request)
    {
        try
        {
            _logger.LogInformation("Benutzerverifikation angefordert für {FirstName} {LastName}", 
                request.FirstName, request.LastName);

            var result = await _authService.VerifyUserAsync(request.FirstName, request.LastName, request.InitialPassword);

            if (!result.IsSuccess)
            {
                return BadRequest(new ApiResponse<object>
                {
                    Success = false,
                    Message = result.ErrorMessage ?? "Verifikation fehlgeschlagen"
                });
            }

            return Ok(new ApiResponse<object>
            {
                Success = true,
                Message = "Benutzer erfolgreich verifiziert",
                Data = new { userId = result.User?.Id }
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei Benutzerverifikation");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Meldet einen Benutzer an und gibt JWT-Token zurück
    /// </summary>
    /// <param name="request">Login-Anfrage mit Vor-/Nachname und Passwort</param>
    /// <returns>JWT-Token und Benutzerinformationen bei erfolgreichem Login</returns>
    /// <response code="200">Login erfolgreich, JWT-Token zurückgegeben</response>
    /// <response code="401">Ungültige Anmeldedaten</response>
    /// <response code="500">Interner Serverfehler</response>
    /// <example>
    /// POST /api/auth/login
    /// {
    ///   "firstName": "Max",
    ///   "lastName": "Mustermann",
    ///   "password": "MeinSicheresPasswort123!"
    /// }
    /// </example>
    [HttpPost("login")]
    [ProducesResponseType(typeof(LoginResponse), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 401)]
    [ProducesResponseType(typeof(ApiResponse<object>), 500)]
    public async Task<IActionResult> Login([FromBody] UserLoginRequest request)
    {
        try
        {
            _logger.LogInformation("Login-Versuch für {FirstName} {LastName}", 
                request.FirstName, request.LastName);

            var result = await _authService.LoginAsync(request.FirstName, request.LastName, request.Password);

            if (!result.IsSuccess)
            {
                return Unauthorized(new ApiResponse<object>
                {
                    Success = false,
                    Message = result.ErrorMessage ?? "Login fehlgeschlagen"
                });
            }

            var response = new LoginResponse
            {
                Success = true,
                Token = result.Token!,
                UserId = result.User!.Id,
                FirstName = result.User.FirstName,
                LastName = result.User.LastName,
                Role = result.User.Role,
                IsAdmin = result.User.IsAdmin,
                ExpiresAt = result.ExpiresAt,
                NeedsPasswordReset = result.NeedsPasswordReset,
                Message = result.NeedsPasswordReset 
                    ? "Passwort-Setup erforderlich" 
                    : "Login erfolgreich"
            };

            return Ok(response);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei Login");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }
    
    /// <summary>
    /// Erneuert ein bestehendes JWT-Token
    /// </summary>
    /// <returns>Neues JWT-Token und Benutzerinformationen</returns>
    /// <response code="200">Token erfolgreich erneuert</response>
    /// <response code="401">Token ungültig oder Benutzer inaktiv</response>
    /// <response code="500">Interner Serverfehler</response>
    [HttpPost("refresh")]
    [Authorize]
    [ProducesResponseType(typeof(LoginResponse), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 401)]
    [ProducesResponseType(typeof(ApiResponse<object>), 500)]
    public async Task<IActionResult> Refresh()
    {
        try
        {
            // Token aus dem Authorization-Header extrahieren
            string? token = Request.Headers.Authorization.FirstOrDefault()?.Split(" ").Last();
            
            if (string.IsNullOrEmpty(token))
            {
                return Unauthorized(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Token nicht im Header gefunden"
                });
            }

            _logger.LogInformation("Token-Refresh angefordert");

            var result = await _authService.RefreshTokenAsync(token);

            if (!result.IsSuccess)
            {
                return Unauthorized(new ApiResponse<object>
                {
                    Success = false,
                    Message = result.ErrorMessage ?? "Token-Refresh fehlgeschlagen"
                });
            }

            var response = new LoginResponse
            {
                Success = true,
                Token = result.Token!,
                UserId = result.User!.Id,
                FirstName = result.User.FirstName,
                LastName = result.User.LastName,
                Role = result.User.Role,
                IsAdmin = result.User.IsAdmin,
                ExpiresAt = result.ExpiresAt,
                Message = "Sitzung erfolgreich verlängert"
            };

            return Ok(response);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei Token-Refresh");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Setzt ein neues Passwort für einen Benutzer
    /// </summary>
    /// <param name="request">Passwort-Setzungsanfrage mit Benutzer-ID und neuem Passwort</param>
    /// <returns>Erfolgsmeldung bei erfolgreicher Passwort-Setzung</returns>
    /// <response code="200">Passwort erfolgreich gesetzt</response>
    /// <response code="400">Ungültige Anfrage oder Benutzer nicht gefunden</response>
    /// <response code="500">Interner Serverfehler</response>
    /// <example>
    /// POST /api/auth/set-password
    /// {
    ///   "userId": "123e4567-e89b-12d3-a456-426614174000",
    ///   "newPassword": "MeinNeuesPasswort123!"
    /// }
    /// </example>
    [HttpPost("set-password")]
    [ProducesResponseType(typeof(ApiResponse<object>), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 400)]
    [ProducesResponseType(typeof(ApiResponse<object>), 500)]
    public async Task<IActionResult> SetPassword([FromBody] SetPasswordRequest request)
    {
        try
        {
            _logger.LogInformation("Passwort-Setzung angefordert für Benutzer {UserId}", request.UserId);

            var success = await _authService.SetPasswordAsync(request.UserId, request.NewPassword);

            if (!success)
            {
                return BadRequest(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Passwort konnte nicht gesetzt werden"
                });
            }

            return Ok(new ApiResponse<object>
            {
                Success = true,
                Message = "Passwort erfolgreich gesetzt"
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei Passwort-Setzung");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Testet die JWT-Token-Validierung (nur für authentifizierte Benutzer)
    /// </summary>
    /// <returns>Benutzerinformationen aus dem JWT-Token</returns>
    /// <response code="200">Token gültig, Benutzerinformationen zurückgegeben</response>
    /// <response code="401">Ungültiger oder fehlender JWT-Token</response>
    /// <example>
    /// GET /api/auth/test
    /// Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
    /// </example>
    [HttpGet("test")]
    [Authorize]
    [ProducesResponseType(typeof(ApiResponse<object>), 200)]
    [ProducesResponseType(401)]
    public IActionResult TestAuth()
    {
        var userId = User.FindFirst("user_id")?.Value;
        var userName = User.FindFirst(System.Security.Claims.ClaimTypes.Name)?.Value;
        var userRole = User.FindFirst(System.Security.Claims.ClaimTypes.Role)?.Value;
        var isAdmin = User.FindFirst("is_admin")?.Value;

        return Ok(new ApiResponse<object>
        {
            Success = true,
            Message = "JWT-Token ist gültig",
            Data = new
            {
                userId,
                userName,
                userRole,
                isAdmin,
                claims = User.Claims.Select(c => new { c.Type, c.Value })
            }
        });
    }

    /// <summary>
    /// Admin-Test-Endpoint (nur für Administratoren)
    /// </summary>
    /// <returns>Admin-spezifische Informationen zur Bestätigung der Admin-Berechtigung</returns>
    /// <response code="200">Admin-Zugriff bestätigt</response>
    /// <response code="401">Ungültiger oder fehlender JWT-Token</response>
    /// <response code="403">Keine Admin-Berechtigung</response>
    /// <example>
    /// GET /api/auth/admin-test
    /// Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
    /// </example>
    [HttpGet("admin-test")]
    [Authorize(Roles = "admin")]
    [ProducesResponseType(typeof(ApiResponse<object>), 200)]
    [ProducesResponseType(401)]
    [ProducesResponseType(403)]
    public IActionResult AdminTest()
    {
        var userId = User.FindFirst("user_id")?.Value;
        var userName = User.FindFirst(System.Security.Claims.ClaimTypes.Name)?.Value;

        return Ok(new ApiResponse<object>
        {
            Success = true,
            Message = "Admin-Zugriff erfolgreich",
            Data = new
            {
                userId,
                userName,
                adminAccess = true
            }
        });
    }
}