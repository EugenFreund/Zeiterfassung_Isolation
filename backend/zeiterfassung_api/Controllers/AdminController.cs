using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Interfaces.Services;
using ZeiterfassungApi.Services.Interfaces;
using AutoMapper;

namespace ZeiterfassungApi.Controllers;

/// <summary>
/// Controller für administrative Funktionen (nur für Administratoren)
/// </summary>
[ApiController]
[Route("api/v{version:apiVersion}/[controller]")]
[Asp.Versioning.ApiVersion("1.0")]
[Authorize(Roles = "admin")]
public class AdminController : ControllerBase
{
    private readonly IUserService _userService;
    private readonly ITimeEntryService _timeEntryService;
    private readonly IMapper _mapper;
    private readonly ILogger<AdminController> _logger;
    private readonly IAuditLoggingService _auditService;

    public AdminController(
        IUserService userService,
        ITimeEntryService timeEntryService,
        IMapper mapper,
        ILogger<AdminController> logger,
        IAuditLoggingService auditService)
    {
        _userService = userService ?? throw new ArgumentNullException(nameof(userService));
        _timeEntryService = timeEntryService ?? throw new ArgumentNullException(nameof(timeEntryService));
        _mapper = mapper ?? throw new ArgumentNullException(nameof(mapper));
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
        _auditService = auditService ?? throw new ArgumentNullException(nameof(auditService));
    }

    /// <summary>
    /// Ruft alle Benutzer für die Admin-Ansicht ab
    /// </summary>
    /// <param name="includeDeleted">Gelöschte Benutzer einschließen (Standard: false)</param>
    /// <returns>Liste aller Benutzer mit Admin-Informationen</returns>
    [HttpGet("users")]
    public async Task<IActionResult> GetAllUsers([FromQuery] bool includeDeleted = false)
    {
        try
        {
            var adminUserId = GetCurrentUserId();
            var adminUserName = GetCurrentUserName();
            _logger.LogInformation("Admin {AdminUserId} ruft alle Benutzer ab (includeDeleted: {IncludeDeleted})", adminUserId, includeDeleted);

            // Audit-Log für Datenzugriff
            await _auditService.LogDataAccessAsync(
                AuditOperations.DataRead,
                adminUserId,
                adminUserName,
                "Users",
                details: new { operation = "GetAllUsers", includeDeleted });

            var users = await _userService.GetAllUsersAsync(includeDeleted);
            var responses = _mapper.Map<List<AdminUserResponse>>(users);

            return Ok(new AdminUsersResponse
            {
                Success = true,
                Users = responses,
                TotalCount = responses.Count,
                Message = $"{responses.Count} Benutzer gefunden"
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen aller Benutzer");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Erstellt einen neuen Benutzer
    /// </summary>
    /// <param name="request">Benutzer-Erstellungsanfrage</param>
    /// <returns>Erstellter Benutzer mit temporärem Passwort</returns>
    [HttpPost("users")]
    public async Task<IActionResult> CreateUser([FromBody] CreateUserRequest request)
    {
        try
        {
            var adminUserId = GetCurrentUserId();
            _logger.LogInformation("Admin {AdminUserId} erstellt neuen Benutzer: {FirstName} {LastName}", 
                adminUserId, request.FirstName, request.LastName);

            // Prüfen ob Benutzer bereits existiert
            var userExists = await _userService.UserExistsAsync(request.FirstName, request.LastName);
            if (userExists)
            {
                return Conflict(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Ein Benutzer mit diesem Namen existiert bereits"
                });
            }

            var response = await _userService.CreateUserAsync(request);

            // Audit-Log für Benutzer-Erstellung
            await _auditService.LogAdminOperationAsync(
                AuditOperations.UserCreated,
                adminUserId,
                GetCurrentUserName(),
                new { firstName = request.FirstName, lastName = request.LastName, role = request.Role },
                response.UserId);

            _logger.LogInformation("Benutzer {UserId} erfolgreich erstellt von Admin {AdminUserId}", 
                response.UserId, adminUserId);

            return CreatedAtAction(
                nameof(GetUser),
                new { id = response.UserId },
                new ApiResponse<CreateUserResponse>
                {
                    Success = true,
                    Message = "Benutzer erfolgreich erstellt",
                    Data = response
                });
        }
        catch (ArgumentException ex)
        {
            _logger.LogWarning(ex, "Ungültige Eingabedaten für Benutzer-Erstellung");
            return BadRequest(new ApiResponse<object>
            {
                Success = false,
                Message = "Ungültige Eingabedaten",
                ErrorMessage = ex.Message
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Erstellen des Benutzers");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Ruft einen spezifischen Benutzer ab
    /// </summary>
    /// <param name="id">Benutzer-ID</param>
    /// <returns>Benutzerinformationen</returns>
    [HttpGet("users/{id}")]
    public async Task<IActionResult> GetUser(string id)
    {
        try
        {
            var adminUserId = GetCurrentUserId();
            _logger.LogInformation("Admin {AdminUserId} ruft Benutzer {UserId} ab", adminUserId, id);

            var user = await _userService.GetUserByIdAsync(id);
            if (user == null)
            {
                return NotFound(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Benutzer nicht gefunden"
                });
            }

            var response = _mapper.Map<AdminUserResponse>(user);

            return Ok(new ApiResponse<AdminUserResponse>
            {
                Success = true,
                Message = "Benutzer erfolgreich abgerufen",
                Data = response
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen des Benutzers {UserId}", id);
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Aktualisiert einen Benutzer
    /// </summary>
    /// <param name="id">Benutzer-ID</param>
    /// <param name="request">Update-Anfrage</param>
    /// <returns>Aktualisierter Benutzer</returns>
    [HttpPut("users/{id}")]
    public async Task<IActionResult> UpdateUser(string id, [FromBody] UpdateUserRequest request)
    {
        try
        {
            var adminUserId = GetCurrentUserId();
            _logger.LogInformation("Admin {AdminUserId} aktualisiert Benutzer {UserId}", adminUserId, id);

            // Sicherstellen, dass die ID in der Anfrage mit der URL übereinstimmt
            request.UserId = id;

            var updatedUser = await _userService.UpdateUserAsync(request);
            if (updatedUser == null)
            {
                return NotFound(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Benutzer nicht gefunden"
                });
            }

            var response = _mapper.Map<AdminUserResponse>(updatedUser);

            return Ok(new ApiResponse<AdminUserResponse>
            {
                Success = true,
                Message = "Benutzer erfolgreich aktualisiert",
                Data = response
            });
        }
        catch (ArgumentException ex)
        {
            _logger.LogWarning(ex, "Ungültige Eingabedaten für Benutzer-Update");
            return BadRequest(new ApiResponse<object>
            {
                Success = false,
                Message = "Ungültige Eingabedaten",
                ErrorMessage = ex.Message
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Aktualisieren des Benutzers {UserId}", id);
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Setzt das Passwort eines Benutzers zurück
    /// </summary>
    /// <param name="id">Benutzer-ID</param>
    /// <returns>Neues temporäres Passwort</returns>
    [HttpPost("users/{id}/reset-password")]
    public async Task<IActionResult> ResetUserPassword(string id)
    {
        try
        {
            var adminUserId = GetCurrentUserId();
            _logger.LogInformation("Admin {AdminUserId} setzt Passwort für Benutzer {UserId} zurück", 
                adminUserId, id);

            var response = await _userService.ResetUserPasswordAsync(id);

            // Audit-Log für Passwort-Reset durch Admin
            await _auditService.LogAdminOperationAsync(
                AuditOperations.PasswordResetByAdmin,
                adminUserId,
                GetCurrentUserName(),
                new { resetAt = response.ResetAt },
                id);

            await _auditService.LogPasswordOperationAsync(
                AuditOperations.PasswordReset,
                id,
                adminUserId,
                HttpContext.Connection.RemoteIpAddress?.ToString());

            _logger.LogInformation("Passwort für Benutzer {UserId} erfolgreich zurückgesetzt von Admin {AdminUserId}", 
                id, adminUserId);

            return Ok(new ApiResponse<ResetPasswordResponse>
            {
                Success = true,
                Message = "Passwort erfolgreich zurückgesetzt",
                Data = response
            });
        }
        catch (ArgumentException ex)
        {
            _logger.LogWarning(ex, "Benutzer {UserId} nicht gefunden für Passwort-Reset", id);
            return NotFound(new ApiResponse<object>
            {
                Success = false,
                Message = "Benutzer nicht gefunden",
                ErrorMessage = ex.Message
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Zurücksetzen des Passworts für Benutzer {UserId}", id);
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Ruft alle Zeiterfassungseinträge für Admin-Ansicht ab
    /// </summary>
    /// <param name="userId">Spezifischer Benutzer (optional)</param>
    /// <param name="startDate">Startdatum (optional)</param>
    /// <param name="endDate">Enddatum (optional)</param>
    /// <param name="entryType">Eintragstyp (optional)</param>
    /// <param name="page">Seitennummer (Standard: 1)</param>
    /// <param name="pageSize">Seitengröße (Standard: 50)</param>
    /// <returns>Liste aller Zeiterfassungseinträge mit Paginierung</returns>
    [HttpGet("timeentries")]
    public async Task<IActionResult> GetAllTimeEntries(
        [FromQuery] string? userId = null,
        [FromQuery] DateTime? startDate = null,
        [FromQuery] DateTime? endDate = null,
        [FromQuery] string? entryType = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 50)
    {
        try
        {
            var adminUserId = GetCurrentUserId();
            
            // DateTime zu UTC konvertieren für PostgreSQL
            DateTime? startDateUtc = startDate.HasValue 
                ? DateTime.SpecifyKind(startDate.Value, DateTimeKind.Utc) 
                : null;
            DateTime? endDateUtc = endDate.HasValue 
                ? DateTime.SpecifyKind(endDate.Value, DateTimeKind.Utc) 
                : null;
            
            _logger.LogInformation("Admin {AdminUserId} ruft Zeiterfassungseinträge ab - Benutzer: {UserId}, Zeitraum: {StartDate} - {EndDate}", 
                adminUserId, userId, startDateUtc, endDateUtc);

            if (page < 1) page = 1;
            if (pageSize < 1 || pageSize > 100) pageSize = 50;

            var timeEntries = await _timeEntryService.GetAllTimeEntriesAsync(startDateUtc, endDateUtc, userId);
            
            // Filter nach Eintragstyp wenn angegeben
            if (!string.IsNullOrEmpty(entryType))
            {
                timeEntries = timeEntries.Where(te => te.EntryType.Equals(entryType, StringComparison.OrdinalIgnoreCase));
            }

            var totalCount = timeEntries.Count();
            var totalPages = (int)Math.Ceiling((double)totalCount / pageSize);
            
            // Paginierung anwenden
            var pagedEntries = timeEntries
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .ToList();

            var responses = _mapper.Map<List<TimeEntryResponse>>(pagedEntries);

            return Ok(new AdminTimeEntriesResponse
            {
                Success = true,
                TimeEntries = responses,
                TotalCount = totalCount,
                Page = page,
                PageSize = pageSize,
                TotalPages = totalPages,
                Message = $"{responses.Count} von {totalCount} Zeiterfassungseinträgen auf Seite {page} von {totalPages}"
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen der Zeiterfassungseinträge für Admin");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Ruft Dashboard-Statistiken für Administratoren ab
    /// </summary>
    /// <returns>Dashboard-Statistiken</returns>
    [HttpGet("dashboard")]
    public async Task<IActionResult> GetDashboardStatistics()
    {
        try
        {
            var adminUserId = GetCurrentUserId();
            _logger.LogInformation("Admin {AdminUserId} ruft Dashboard-Statistiken ab", adminUserId);

            var users = await _userService.GetAllUsersAsync();
            var usersList = users.ToList();
            
            var today = DateTime.UtcNow.Date;
            var todayTimeEntries = await _timeEntryService.GetAllTimeEntriesAsync(today, today.AddDays(1));
            var allTimeEntries = await _timeEntryService.GetAllTimeEntriesAsync();

            var dashboard = new AdminDashboardResponse
            {
                TotalUsers = usersList.Count,
                ActiveUsers = usersList.Count(u => u.IsActivated),
                TotalTimeEntries = allTimeEntries.Count(),
                TodayTimeEntries = todayTimeEntries.Count(),
                UsersNeedingPasswordReset = usersList.Count(u => u.PasswordResetRequired),
                RecentActivity = new List<RecentActivityItem>()
            };

            // Füge kürzliche Aktivitäten hinzu (letzte 10 Zeiterfassungseinträge)
            var recentEntries = allTimeEntries
                .OrderByDescending(te => te.CreatedAt)
                .Take(10)
                .ToList();

            foreach (var entry in recentEntries)
            {
                var user = usersList.FirstOrDefault(u => u.Id == entry.UserId);
                if (user != null)
                {
                    dashboard.RecentActivity.Add(new RecentActivityItem
                    {
                        Type = "time_entry",
                        UserId = entry.UserId,
                        UserName = $"{user.FirstName} {user.LastName}",
                        Description = $"Zeiterfassung: {entry.EntryType}",
                        Timestamp = entry.CreatedAt
                    });
                }
            }

            return Ok(new ApiResponse<AdminDashboardResponse>
            {
                Success = true,
                Message = "Dashboard-Statistiken erfolgreich abgerufen",
                Data = dashboard
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen der Dashboard-Statistiken");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Ruft Zeiterfassungsstatistiken für einen spezifischen Benutzer ab
    /// </summary>
    /// <param name="userId">Benutzer-ID</param>
    /// <param name="startDate">Startdatum</param>
    /// <param name="endDate">Enddatum</param>
    /// <returns>Zeiterfassungsstatistiken</returns>
    [HttpGet("users/{userId}/statistics")]
    public async Task<IActionResult> GetUserStatistics(
        string userId,
        [FromQuery] DateTime startDate,
        [FromQuery] DateTime endDate)
    {
        try
        {
            var adminUserId = GetCurrentUserId();
            
            // DateTime zu UTC konvertieren für PostgreSQL
            var startDateUtc = DateTime.SpecifyKind(startDate, DateTimeKind.Utc);
            var endDateUtc = DateTime.SpecifyKind(endDate, DateTimeKind.Utc);
            
            _logger.LogInformation("Admin {AdminUserId} ruft Statistiken für Benutzer {UserId} ab, Zeitraum: {StartDate} - {EndDate}", 
                adminUserId, userId, startDateUtc, endDateUtc);

            if (startDateUtc >= endDateUtc)
            {
                return BadRequest(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Startdatum muss vor dem Enddatum liegen"
                });
            }

            // Prüfen ob Benutzer existiert
            var user = await _userService.GetUserByIdAsync(userId);
            if (user == null)
            {
                return NotFound(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Benutzer nicht gefunden"
                });
            }

            var statistics = await _timeEntryService.GetTimeEntryStatisticsAsync(userId, startDateUtc, endDateUtc);

            return Ok(new ApiResponse<TimeEntryStatistics>
            {
                Success = true,
                Message = $"Zeiterfassungsstatistiken für {user.FirstName} {user.LastName} erfolgreich abgerufen",
                Data = statistics
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen der Benutzerstatistiken für {UserId}", userId);
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Löscht einen Benutzer (Soft-Delete)
    /// </summary>
    /// <param name="id">Benutzer-ID</param>
    /// <returns>Erfolgs- oder Fehlermeldung</returns>
    [HttpDelete("users/{id}")]
    public async Task<IActionResult> DeleteUser(string id)
    {
        try
        {
            var adminUserId = GetCurrentUserId();
            var adminUserName = GetCurrentUserName();
            _logger.LogInformation("Admin {AdminUserId} versucht Benutzer {UserId} zu löschen", adminUserId, id);

            // Selbst-Löschung verhindern
            if (id == adminUserId)
            {
                _logger.LogWarning("Admin {AdminUserId} versuchte sich selbst zu löschen", adminUserId);
                return BadRequest(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Sie können sich nicht selbst löschen"
                });
            }

            await _userService.SoftDeleteUserAsync(id, adminUserId);

            _logger.LogInformation("Benutzer {UserId} erfolgreich gelöscht von Admin {AdminUserId}", id, adminUserId);

            return Ok(new ApiResponse<object>
            {
                Success = true,
                Message = "Benutzer erfolgreich gelöscht"
            });
        }
        catch (KeyNotFoundException)
        {
            return NotFound(new ApiResponse<object>
            {
                Success = false,
                Message = "Benutzer nicht gefunden"
            });
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new ApiResponse<object>
            {
                Success = false,
                Message = ex.Message
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Löschen des Benutzers {UserId}", id);
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Extrahiert die Benutzer-ID aus dem JWT-Token
    /// </summary>
    /// <returns>Benutzer-ID oder null</returns>
    private string GetCurrentUserId()
    {
        return User.FindFirst("user_id")?.Value ?? User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? "Unknown";
    }

    /// <summary>
    /// Extrahiert den Benutzernamen aus dem JWT-Token
    /// </summary>
    /// <returns>Benutzername oder "Unknown"</returns>
    private string GetCurrentUserName()
    {
        return User.FindFirst("name")?.Value ?? User.FindFirst(ClaimTypes.Name)?.Value ?? "Unknown";
    }
}