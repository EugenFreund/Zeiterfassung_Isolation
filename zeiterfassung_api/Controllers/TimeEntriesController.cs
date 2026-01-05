using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;
using Swashbuckle.AspNetCore.Annotations;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Interfaces.Services;
using AutoMapper;

namespace ZeiterfassungApi.Controllers;

/// <summary>
/// Controller für Zeiterfassungsoperationen
/// </summary>
[ApiController]
[Route("api/v{version:apiVersion}/[controller]")]
[Asp.Versioning.ApiVersion("1.0")]
[Authorize]
public class TimeEntriesController : ControllerBase
{
    private readonly ITimeEntryService _timeEntryService;
    private readonly IMapper _mapper;
    private readonly ILogger<TimeEntriesController> _logger;

    public TimeEntriesController(
        ITimeEntryService timeEntryService,
        IMapper mapper,
        ILogger<TimeEntriesController> logger)
    {
        _timeEntryService = timeEntryService ?? throw new ArgumentNullException(nameof(timeEntryService));
        _mapper = mapper ?? throw new ArgumentNullException(nameof(mapper));
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
    }

    /// <summary>
    /// Erstellt einen neuen Zeiterfassungseintrag
    /// </summary>
    /// <param name="request">Zeiterfassungsanfrage mit Typ, Zeitstempel, GPS-Daten und optionalen Notizen</param>
    /// <returns>Erstellter Zeiterfassungseintrag mit ID und Bestätigung</returns>
    /// <response code="200">Zeiterfassungseintrag erfolgreich erstellt</response>
    /// <response code="400">Ungültige Eingabedaten oder Sequenzfehler</response>
    /// <response code="401">Nicht authentifiziert</response>
    /// <response code="500">Interner Serverfehler</response>
    /// <example>
    /// POST /api/timeentries
    /// {
    ///   "entryType": "start",
    ///   "timestamp": "2024-01-15T08:00:00Z",
    ///   "notes": "Arbeitsbeginn",
    ///   "locationInfo": {
    ///     "latitude": 52.520008,
    ///     "longitude": 13.404954,
    ///     "accuracy": 5.0
    ///   },
    ///   "deviceInfo": "iPhone 15 Pro"
    /// }
    /// </example>
    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<TimeEntryResponse>), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 400)]
    [ProducesResponseType(typeof(ApiResponse<object>), 401)]
    [ProducesResponseType(typeof(ApiResponse<object>), 500)]
    public async Task<IActionResult> CreateTimeEntry([FromBody] CreateTimeEntryRequest request)
    {
        try
        {
            var userId = GetCurrentUserId();
            if (string.IsNullOrEmpty(userId))
            {
                return Unauthorized(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Benutzer-ID konnte nicht aus dem Token extrahiert werden"
                });
            }

            _logger.LogInformation("Zeiterfassungseintrag wird erstellt für Benutzer {UserId}, Typ: {EntryType}", 
                userId, request.EntryType);

            // Validierung der Zeiterfassungssequenz
            var validationResult = await _timeEntryService.ValidateTimeEntrySequenceAsync(
                userId, request.EntryType, request.Timestamp);

            if (!validationResult.IsValid)
            {
                return BadRequest(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Zeiterfassungssequenz ist ungültig",
                    ErrorMessage = validationResult.ErrorMessage
                });
            }

            var timeEntry = await _timeEntryService.CreateTimeEntryAsync(request, userId);
            var response = _mapper.Map<TimeEntryResponse>(timeEntry);

            return Ok(new ApiResponse<TimeEntryResponse>
            {
                Success = true,
                Message = "Zeiterfassungseintrag erfolgreich erstellt",
                Data = response
            });
        }
        catch (ArgumentException ex)
        {
            _logger.LogWarning(ex, "Ungültige Eingabedaten für Zeiterfassungseintrag");
            return BadRequest(new ApiResponse<object>
            {
                Success = false,
                Message = "Ungültige Eingabedaten",
                ErrorMessage = ex.Message
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Erstellen des Zeiterfassungseintrags");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Ruft Zeiterfassungseinträge des aktuellen Benutzers ab
    /// </summary>
    /// <param name="startDate">Startdatum für Filterung (optional, Format: YYYY-MM-DD)</param>
    /// <param name="endDate">Enddatum für Filterung (optional, Format: YYYY-MM-DD)</param>
    /// <returns>Liste der Zeiterfassungseinträge im angegebenen Zeitraum</returns>
    /// <response code="200">Zeiterfassungseinträge erfolgreich abgerufen</response>
    /// <response code="401">Nicht authentifiziert</response>
    /// <response code="500">Interner Serverfehler</response>
    /// <example>
    /// GET /api/timeentries?startDate=2024-01-01&amp;endDate=2024-01-31
    /// </example>
    [HttpGet]
    [ProducesResponseType(typeof(TimeEntriesResponse), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 401)]
    [ProducesResponseType(typeof(ApiResponse<object>), 500)]
    public async Task<IActionResult> GetTimeEntries(
        [FromQuery] DateTime? startDate = null,
        [FromQuery] DateTime? endDate = null)
    {
        try
        {
            var userId = GetCurrentUserId();
            if (string.IsNullOrEmpty(userId))
            {
                return Unauthorized(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Benutzer-ID konnte nicht aus dem Token extrahiert werden"
                });
            }

            // DateTime zu UTC konvertieren für PostgreSQL
            DateTime? startDateUtc = startDate.HasValue 
                ? DateTime.SpecifyKind(startDate.Value, DateTimeKind.Utc) 
                : null;
            DateTime? endDateUtc = endDate.HasValue 
                ? DateTime.SpecifyKind(endDate.Value, DateTimeKind.Utc) 
                : null;

            _logger.LogInformation("Zeiterfassungseinträge werden abgerufen für Benutzer {UserId}, Zeitraum: {StartDate} - {EndDate}", 
                userId, startDateUtc, endDateUtc);

            var timeEntries = await _timeEntryService.GetUserTimeEntriesAsync(userId, startDateUtc, endDateUtc);
            var responses = _mapper.Map<List<TimeEntryResponse>>(timeEntries);

            return Ok(new TimeEntriesResponse
            {
                Success = true,
                TimeEntries = responses,
                TotalCount = responses.Count,
                Message = $"{responses.Count} Zeiterfassungseinträge gefunden"
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen der Zeiterfassungseinträge");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Ruft einen spezifischen Zeiterfassungseintrag ab
    /// </summary>
    /// <param name="id">Eindeutige ID des Zeiterfassungseintrags (GUID)</param>
    /// <returns>Zeiterfassungseintrag mit allen Details</returns>
    /// <response code="200">Zeiterfassungseintrag erfolgreich abgerufen</response>
    /// <response code="401">Nicht authentifiziert</response>
    /// <response code="404">Zeiterfassungseintrag nicht gefunden</response>
    /// <response code="500">Interner Serverfehler</response>
    /// <example>
    /// GET /api/timeentries/123e4567-e89b-12d3-a456-426614174000
    /// </example>
    [HttpGet("{id}")]
    [ProducesResponseType(typeof(ApiResponse<TimeEntryResponse>), 200)]
    [ProducesResponseType(typeof(ApiResponse<object>), 401)]
    [ProducesResponseType(typeof(ApiResponse<object>), 404)]
    [ProducesResponseType(typeof(ApiResponse<object>), 500)]
    public async Task<IActionResult> GetTimeEntry(string id)
    {
        try
        {
            var userId = GetCurrentUserId();
            if (string.IsNullOrEmpty(userId))
            {
                return Unauthorized(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Benutzer-ID konnte nicht aus dem Token extrahiert werden"
                });
            }

            _logger.LogInformation("Zeiterfassungseintrag {EntryId} wird abgerufen für Benutzer {UserId}", id, userId);

            var timeEntry = await _timeEntryService.GetTimeEntryByIdAsync(id, userId);
            if (timeEntry == null)
            {
                return NotFound(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Zeiterfassungseintrag nicht gefunden"
                });
            }

            var response = _mapper.Map<TimeEntryResponse>(timeEntry);

            return Ok(new ApiResponse<TimeEntryResponse>
            {
                Success = true,
                Message = "Zeiterfassungseintrag erfolgreich abgerufen",
                Data = response
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen des Zeiterfassungseintrags {EntryId}", id);
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Ruft den letzten Zeiterfassungseintrag des aktuellen Benutzers ab
    /// </summary>
    /// <param name="workDate">Arbeitstag (optional, Standard: heute)</param>
    /// <returns>Letzter Zeiterfassungseintrag</returns>
    [HttpGet("last")]
    public async Task<IActionResult> GetLastTimeEntry([FromQuery] DateTime? workDate = null)
    {
        try
        {
            var userId = GetCurrentUserId();
            if (string.IsNullOrEmpty(userId))
            {
                return Unauthorized(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Benutzer-ID konnte nicht aus dem Token extrahiert werden"
                });
            }

            // DateTime zu UTC konvertieren für PostgreSQL
            DateTime? workDateUtc = workDate.HasValue 
                ? DateTime.SpecifyKind(workDate.Value, DateTimeKind.Utc) 
                : null;

            _logger.LogInformation("Letzter Zeiterfassungseintrag wird abgerufen für Benutzer {UserId}, Arbeitstag: {WorkDate}", 
                userId, workDateUtc);

            var timeEntry = await _timeEntryService.GetLastTimeEntryAsync(userId, workDateUtc);
            if (timeEntry == null)
            {
                return Ok(new ApiResponse<TimeEntryResponse?>
                {
                    Success = true,
                    Message = "Kein Zeiterfassungseintrag gefunden",
                    Data = null
                });
            }

            var response = _mapper.Map<TimeEntryResponse>(timeEntry);

            return Ok(new ApiResponse<TimeEntryResponse>
            {
                Success = true,
                Message = "Letzter Zeiterfassungseintrag erfolgreich abgerufen",
                Data = response
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen des letzten Zeiterfassungseintrags");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Ruft Zeiterfassungsstatistiken für den aktuellen Benutzer ab
    /// </summary>
    /// <param name="startDate">Startdatum</param>
    /// <param name="endDate">Enddatum</param>
    /// <returns>Zeiterfassungsstatistiken</returns>
    [HttpGet("statistics")]
    public async Task<IActionResult> GetTimeEntryStatistics(
        [FromQuery] DateTime startDate,
        [FromQuery] DateTime endDate)
    {
        try
        {
            var userId = GetCurrentUserId();
            if (string.IsNullOrEmpty(userId))
            {
                return Unauthorized(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Benutzer-ID konnte nicht aus dem Token extrahiert werden"
                });
            }

            // DateTime zu UTC konvertieren für PostgreSQL
            var startDateUtc = DateTime.SpecifyKind(startDate, DateTimeKind.Utc);
            var endDateUtc = DateTime.SpecifyKind(endDate, DateTimeKind.Utc);

            if (startDateUtc >= endDateUtc)
            {
                return BadRequest(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Startdatum muss vor dem Enddatum liegen"
                });
            }

            _logger.LogInformation("Zeiterfassungsstatistiken werden abgerufen für Benutzer {UserId}, Zeitraum: {StartDate} - {EndDate}", 
                userId, startDateUtc, endDateUtc);

            var statistics = await _timeEntryService.GetTimeEntryStatisticsAsync(userId, startDateUtc, endDateUtc);

            return Ok(new ApiResponse<TimeEntryStatistics>
            {
                Success = true,
                Message = "Zeiterfassungsstatistiken erfolgreich abgerufen",
                Data = statistics
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen der Zeiterfassungsstatistiken");
            return StatusCode(500, new ApiResponse<object>
            {
                Success = false,
                Message = "Ein interner Fehler ist aufgetreten",
                ErrorMessage = ex.Message
            });
        }
    }

    /// <summary>
    /// Validiert eine Zeiterfassungssequenz ohne Eintrag zu erstellen
    /// </summary>
    /// <param name="entryType">Typ des geplanten Eintrags</param>
    /// <param name="timestamp">Zeitstempel des geplanten Eintrags</param>
    /// <returns>Validierungsergebnis</returns>
    [HttpPost("validate")]
    public async Task<IActionResult> ValidateTimeEntrySequence(
        [FromQuery] string entryType,
        [FromQuery] DateTime timestamp)
    {
        try
        {
            var userId = GetCurrentUserId();
            if (string.IsNullOrEmpty(userId))
            {
                return Unauthorized(new ApiResponse<object>
                {
                    Success = false,
                    Message = "Benutzer-ID konnte nicht aus dem Token extrahiert werden"
                });
            }

            // DateTime zu UTC konvertieren für PostgreSQL
            var timestampUtc = DateTime.SpecifyKind(timestamp, DateTimeKind.Utc);

            _logger.LogInformation("Zeiterfassungssequenz wird validiert für Benutzer {UserId}, Typ: {EntryType}", 
                userId, entryType);

            var validationResult = await _timeEntryService.ValidateTimeEntrySequenceAsync(userId, entryType, timestampUtc);

            return Ok(new ApiResponse<object>
            {
                Success = validationResult.IsValid,
                Message = validationResult.IsValid ? "Zeiterfassungssequenz ist gültig" : "Zeiterfassungssequenz ist ungültig",
                ErrorMessage = validationResult.IsValid ? null : validationResult.ErrorMessage,
                Data = new
                {
                    isValid = validationResult.IsValid,
                    errors = validationResult.Errors,
                    warnings = validationResult.Warnings,
                    expectedNextEntryType = validationResult.ExpectedNextEntryType,
                    lastEntry = validationResult.LastEntry != null ? _mapper.Map<TimeEntryResponse>(validationResult.LastEntry) : null
                }
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler bei der Validierung der Zeiterfassungssequenz");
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
    private string? GetCurrentUserId()
    {
        return User.FindFirst("user_id")?.Value ?? User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
    }
}