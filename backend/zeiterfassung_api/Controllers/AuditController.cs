using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ZeiterfassungApi.Services.Interfaces;

namespace ZeiterfassungApi.Controllers;

/// <summary>
/// Controller für Audit-Logs und Compliance-Berichte
/// </summary>
[ApiController]
[Route("api/v{version:apiVersion}/[controller]")]
[Asp.Versioning.ApiVersion("1.0")]
[Authorize(Roles = "admin")]
public class AuditController : ControllerBase
{
    private readonly IAuditLoggingService _auditService;
    private readonly ILogger<AuditController> _logger;

    public AuditController(
        IAuditLoggingService auditService,
        ILogger<AuditController> logger)
    {
        _auditService = auditService;
        _logger = logger;
    }

    /// <summary>
    /// Ruft Audit-Logs für einen bestimmten Zeitraum ab
    /// </summary>
    /// <param name="fromDate">Startdatum (optional)</param>
    /// <param name="toDate">Enddatum (optional)</param>
    /// <param name="userId">Benutzer-ID Filter (optional)</param>
    /// <param name="operation">Operation Filter (optional)</param>
    /// <param name="maxResults">Maximale Anzahl Ergebnisse (Standard: 100)</param>
    /// <returns>Liste der Audit-Log-Einträge</returns>
    [HttpGet("logs")]
    public async Task<ActionResult<IEnumerable<AuditLogEntry>>> GetAuditLogs(
        [FromQuery] DateTime? fromDate = null,
        [FromQuery] DateTime? toDate = null,
        [FromQuery] string? userId = null,
        [FromQuery] string? operation = null,
        [FromQuery] int maxResults = 100)
    {
        try
        {
            var adminUserId = User.FindFirst("user_id")?.Value;
            var adminUserName = User.FindFirst("name")?.Value;

            // Audit-Log für den Zugriff auf Audit-Logs
            await _auditService.LogDataAccessAsync(
                AuditOperations.DataRead,
                adminUserId ?? "Unknown",
                adminUserName ?? "Unknown",
                "AuditLogs",
                details: new { fromDate, toDate, userId, operation, maxResults });

            var auditLogs = await _auditService.GetAuditLogsAsync(
                fromDate, toDate, userId, operation, Math.Min(maxResults, 1000));

            _logger.LogInformation(
                "Audit logs retrieved by admin {AdminUserId}: {Count} entries",
                adminUserId, auditLogs.Count());

            return Ok(auditLogs);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error retrieving audit logs");
            return StatusCode(500, new { message = "Fehler beim Abrufen der Audit-Logs" });
        }
    }

    /// <summary>
    /// Ruft Audit-Statistiken ab
    /// </summary>
    /// <param name="days">Anzahl Tage für Statistiken (Standard: 30)</param>
    /// <returns>Audit-Statistiken</returns>
    [HttpGet("statistics")]
    public async Task<ActionResult<AuditStatistics>> GetAuditStatistics([FromQuery] int days = 30)
    {
        try
        {
            var adminUserId = User.FindFirst("user_id")?.Value;
            var adminUserName = User.FindFirst("name")?.Value;

            var fromDate = DateTime.UtcNow.AddDays(-days);
            var auditLogs = await _auditService.GetAuditLogsAsync(fromDate);

            var statistics = new AuditStatistics
            {
                TotalEvents = auditLogs.Count(),
                AuthenticationEvents = auditLogs.Count(l => l.EventType == AuditEventTypes.Authentication),
                AdminOperations = auditLogs.Count(l => l.EventType == AuditEventTypes.AdminOperation),
                DataAccessEvents = auditLogs.Count(l => l.EventType == AuditEventTypes.DataAccess),
                PasswordOperations = auditLogs.Count(l => l.EventType == AuditEventTypes.PasswordOperation),
                FailedEvents = auditLogs.Count(l => !l.Success),
                UniqueUsers = auditLogs.Where(l => !string.IsNullOrEmpty(l.UserId))
                                     .Select(l => l.UserId)
                                     .Distinct()
                                     .Count(),
                EventsByType = auditLogs.GroupBy(l => l.EventType)
                                       .ToDictionary(g => g.Key, g => g.Count()),
                EventsByDay = auditLogs.GroupBy(l => l.Timestamp.Date)
                                      .ToDictionary(g => g.Key, g => g.Count()),
                GeneratedAt = DateTime.UtcNow,
                PeriodDays = days
            };

            // Audit-Log für Statistik-Zugriff
            await _auditService.LogDataAccessAsync(
                AuditOperations.DataRead,
                adminUserId ?? "Unknown",
                adminUserName ?? "Unknown",
                "AuditStatistics",
                details: new { days, totalEvents = statistics.TotalEvents });

            _logger.LogInformation(
                "Audit statistics retrieved by admin {AdminUserId} for {Days} days",
                adminUserId, days);

            return Ok(statistics);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error retrieving audit statistics");
            return StatusCode(500, new { message = "Fehler beim Abrufen der Audit-Statistiken" });
        }
    }

    /// <summary>
    /// Startet manuelle Bereinigung alter Audit-Logs
    /// </summary>
    /// <returns>Bestätigung der Bereinigung</returns>
    [HttpPost("cleanup")]
    public async Task<ActionResult> CleanupAuditLogs()
    {
        try
        {
            var adminUserId = User.FindFirst("user_id")?.Value;
            var adminUserName = User.FindFirst("name")?.Value;

            // Audit-Log für Cleanup-Operation
            await _auditService.LogAdminOperationAsync(
                "AuditLogCleanup",
                adminUserId ?? "Unknown",
                adminUserName ?? "Unknown",
                new { triggeredManually = true });

            await _auditService.CleanupOldAuditLogsAsync();

            _logger.LogInformation(
                "Manual audit log cleanup triggered by admin {AdminUserId}",
                adminUserId);

            return Ok(new { message = "Audit-Log-Bereinigung erfolgreich gestartet" });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error during manual audit log cleanup");
            return StatusCode(500, new { message = "Fehler bei der Audit-Log-Bereinigung" });
        }
    }
}

/// <summary>
/// Audit-Statistiken für Compliance-Berichte
/// </summary>
public class AuditStatistics
{
    public int TotalEvents { get; set; }
    public int AuthenticationEvents { get; set; }
    public int AdminOperations { get; set; }
    public int DataAccessEvents { get; set; }
    public int PasswordOperations { get; set; }
    public int FailedEvents { get; set; }
    public int UniqueUsers { get; set; }
    public Dictionary<string, int> EventsByType { get; set; } = new();
    public Dictionary<DateTime, int> EventsByDay { get; set; } = new();
    public DateTime GeneratedAt { get; set; }
    public int PeriodDays { get; set; }
}