using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ZeiterfassungApi.DTOs;

namespace ZeiterfassungApi.Controllers;

/// <summary>
/// Test-Controller zur Demonstration der JWT-Token-Validierung und rollenbasierten Autorisierung
/// </summary>
[ApiController]
[Route("api/[controller]")]
public class TestController : ControllerBase
{
    private readonly ILogger<TestController> _logger;

    public TestController(ILogger<TestController> logger)
    {
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
    }

    /// <summary>
    /// Öffentlicher Endpoint - keine Authentifizierung erforderlich
    /// </summary>
    [HttpGet("public")]
    public IActionResult GetPublic()
    {
        return Ok(new ApiResponse<object>
        {
            Success = true,
            Message = "Öffentlicher Zugriff erfolgreich",
            Data = new
            {
                timestamp = DateTime.UtcNow,
                endpoint = "public",
                authRequired = false
            }
        });
    }

    /// <summary>
    /// Geschützter Endpoint - JWT-Token erforderlich
    /// </summary>
    [HttpGet("protected")]
    [Authorize]
    public IActionResult GetProtected()
    {
        var userId = User.FindFirst("user_id")?.Value;
        var userName = User.FindFirst(System.Security.Claims.ClaimTypes.Name)?.Value;
        var userRole = User.FindFirst(System.Security.Claims.ClaimTypes.Role)?.Value;

        _logger.LogInformation("Geschützter Zugriff von Benutzer {UserName} ({UserId})", userName, userId);

        return Ok(new ApiResponse<object>
        {
            Success = true,
            Message = "Geschützter Zugriff erfolgreich",
            Data = new
            {
                userId,
                userName,
                userRole,
                timestamp = DateTime.UtcNow,
                endpoint = "protected",
                authRequired = true
            }
        });
    }

    /// <summary>
    /// Admin-Endpoint - nur für Benutzer mit Admin-Rolle
    /// </summary>
    [HttpGet("admin")]
    [Authorize(Roles = "admin")]
    public IActionResult GetAdmin()
    {
        var userId = User.FindFirst("user_id")?.Value;
        var userName = User.FindFirst(System.Security.Claims.ClaimTypes.Name)?.Value;
        var isAdmin = User.FindFirst("is_admin")?.Value;

        _logger.LogInformation("Admin-Zugriff von {UserName} ({UserId})", userName, userId);

        return Ok(new ApiResponse<object>
        {
            Success = true,
            Message = "Admin-Zugriff erfolgreich",
            Data = new
            {
                userId,
                userName,
                isAdmin,
                timestamp = DateTime.UtcNow,
                endpoint = "admin",
                roleRequired = "admin"
            }
        });
    }

    /// <summary>
    /// User-Endpoint - nur für Benutzer mit User-Rolle
    /// </summary>
    [HttpGet("user")]
    [Authorize(Roles = "user")]
    public IActionResult GetUser()
    {
        var userId = User.FindFirst("user_id")?.Value;
        var userName = User.FindFirst(System.Security.Claims.ClaimTypes.Name)?.Value;
        var userRole = User.FindFirst(System.Security.Claims.ClaimTypes.Role)?.Value;

        _logger.LogInformation("User-Zugriff von {UserName} ({UserId})", userName, userId);

        return Ok(new ApiResponse<object>
        {
            Success = true,
            Message = "User-Zugriff erfolgreich",
            Data = new
            {
                userId,
                userName,
                userRole,
                timestamp = DateTime.UtcNow,
                endpoint = "user",
                roleRequired = "user"
            }
        });
    }

    /// <summary>
    /// Policy-basierter Endpoint - verwendet Custom Policy
    /// </summary>
    [HttpGet("admin-access")]
    [Authorize(Policy = "AdminAccess")]
    public IActionResult GetAdminAccess()
    {
        var userId = User.FindFirst("user_id")?.Value;
        var userName = User.FindFirst(System.Security.Claims.ClaimTypes.Name)?.Value;
        var adminAccess = User.FindFirst("admin_access")?.Value;

        _logger.LogInformation("Admin-Access-Policy-Zugriff von {UserName} ({UserId})", userName, userId);

        return Ok(new ApiResponse<object>
        {
            Success = true,
            Message = "Admin-Access-Policy erfolgreich",
            Data = new
            {
                userId,
                userName,
                adminAccess,
                timestamp = DateTime.UtcNow,
                endpoint = "admin-access",
                policyRequired = "AdminAccess"
            }
        });
    }

    /// <summary>
    /// Aktivierte Benutzer Endpoint - verwendet Custom Policy
    /// </summary>
    [HttpGet("activated")]
    [Authorize(Policy = "RequireActivatedUser")]
    public IActionResult GetActivated()
    {
        var userId = User.FindFirst("user_id")?.Value;
        var userName = User.FindFirst(System.Security.Claims.ClaimTypes.Name)?.Value;
        var isActivated = User.FindFirst("is_activated")?.Value;

        _logger.LogInformation("Activated-User-Policy-Zugriff von {UserName} ({UserId})", userName, userId);

        return Ok(new ApiResponse<object>
        {
            Success = true,
            Message = "Activated-User-Policy erfolgreich",
            Data = new
            {
                userId,
                userName,
                isActivated,
                timestamp = DateTime.UtcNow,
                endpoint = "activated",
                policyRequired = "RequireActivatedUser"
            }
        });
    }

    /// <summary>
    /// Token-Informationen anzeigen - zeigt alle Claims im JWT-Token
    /// </summary>
    [HttpGet("token-info")]
    [Authorize]
    public IActionResult GetTokenInfo()
    {
        var claims = User.Claims.Select(c => new { c.Type, c.Value }).ToList();
        var userId = User.FindFirst("user_id")?.Value;
        var userName = User.FindFirst(System.Security.Claims.ClaimTypes.Name)?.Value;

        _logger.LogInformation("Token-Info-Zugriff von {UserName} ({UserId})", userName, userId);

        return Ok(new ApiResponse<object>
        {
            Success = true,
            Message = "Token-Informationen erfolgreich abgerufen",
            Data = new
            {
                userId,
                userName,
                claims,
                claimCount = claims.Count,
                timestamp = DateTime.UtcNow,
                endpoint = "token-info"
            }
        });
    }
}