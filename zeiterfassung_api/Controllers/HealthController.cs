using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using Swashbuckle.AspNetCore.Annotations;

namespace ZeiterfassungApi.Controllers;

/// <summary>
/// Controller für Health Check Endpoints und Systemstatus
/// </summary>
[ApiController]
[Route("api/v{version:apiVersion}/[controller]")]
[Asp.Versioning.ApiVersion("1.0")]
[Asp.Versioning.ApiVersion("2.0")]
public class HealthController : ControllerBase
{
    private readonly HealthCheckService _healthCheckService;
    private readonly ILogger<HealthController> _logger;

    public HealthController(HealthCheckService healthCheckService, ILogger<HealthController> logger)
    {
        _healthCheckService = healthCheckService ?? throw new ArgumentNullException(nameof(healthCheckService));
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
    }

    /// <summary>
    /// Einfacher Health Check Endpoint für Load Balancer und Monitoring
    /// </summary>
    /// <returns>HTTP 200 wenn die Anwendung läuft</returns>
    /// <response code="200">Anwendung ist verfügbar</response>
    /// <response code="503">Anwendung ist nicht verfügbar</response>
    [HttpGet("ping")]
    [ProducesResponseType(200)]
    [ProducesResponseType(503)]
    public IActionResult Ping()
    {
        _logger.LogDebug("Health ping angefordert");
        
        return Ok(new
        {
            status = "healthy",
            timestamp = DateTime.UtcNow,
            message = "Zeiterfassung API ist verfügbar"
        });
    }

    /// <summary>
    /// Detaillierter Health Check mit Komponentenstatus
    /// </summary>
    /// <returns>Detaillierte Gesundheitsinformationen aller Systemkomponenten</returns>
    /// <response code="200">Alle Komponenten sind gesund</response>
    /// <response code="503">Eine oder mehrere Komponenten sind ungesund</response>
    [HttpGet("detailed")]
    [ProducesResponseType(typeof(object), 200)]
    [ProducesResponseType(typeof(object), 503)]
    public async Task<IActionResult> GetDetailedHealth()
    {
        try
        {
            _logger.LogDebug("Detaillierter Health Check angefordert");

            var healthReport = await _healthCheckService.CheckHealthAsync();
            
            var response = new
            {
                status = healthReport.Status.ToString().ToLower(),
                totalDuration = healthReport.TotalDuration.TotalMilliseconds,
                timestamp = DateTime.UtcNow,
                checks = healthReport.Entries.Select(entry => new
                {
                    name = entry.Key,
                    status = entry.Value.Status.ToString().ToLower(),
                    description = entry.Value.Description,
                    duration = entry.Value.Duration.TotalMilliseconds,
                    data = entry.Value.Data,
                    exception = entry.Value.Exception?.Message,
                    tags = entry.Value.Tags
                }).ToList()
            };

            var statusCode = healthReport.Status == HealthStatus.Healthy ? 200 : 503;
            
            _logger.LogInformation("Health Check abgeschlossen: Status={Status}, Dauer={Duration}ms, Checks={CheckCount}", 
                healthReport.Status, healthReport.TotalDuration.TotalMilliseconds, healthReport.Entries.Count);

            return StatusCode(statusCode, response);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Ausführen des detaillierten Health Checks");
            
            return StatusCode(503, new
            {
                status = "unhealthy",
                timestamp = DateTime.UtcNow,
                error = "Health Check konnte nicht ausgeführt werden",
                message = ex.Message
            });
        }
    }

    /// <summary>
    /// Health Check nur für die Datenbank
    /// </summary>
    /// <returns>Datenbankverbindungsstatus</returns>
    /// <response code="200">Datenbank ist verfügbar</response>
    /// <response code="503">Datenbank ist nicht verfügbar</response>
    [HttpGet("database")]
    [ProducesResponseType(typeof(object), 200)]
    [ProducesResponseType(typeof(object), 503)]
    public async Task<IActionResult> GetDatabaseHealth()
    {
        try
        {
            _logger.LogDebug("Datenbank Health Check angefordert");

            var healthReport = await _healthCheckService.CheckHealthAsync(check => 
                check.Tags.Contains("database"));
            
            var dbCheck = healthReport.Entries.FirstOrDefault();
            
            if (dbCheck.Key == null)
            {
                return StatusCode(503, new
                {
                    status = "unhealthy",
                    timestamp = DateTime.UtcNow,
                    message = "Datenbank Health Check nicht konfiguriert"
                });
            }

            var response = new
            {
                status = dbCheck.Value.Status.ToString().ToLower(),
                description = dbCheck.Value.Description,
                duration = dbCheck.Value.Duration.TotalMilliseconds,
                timestamp = DateTime.UtcNow,
                data = dbCheck.Value.Data,
                exception = dbCheck.Value.Exception?.Message
            };

            var statusCode = dbCheck.Value.Status == HealthStatus.Healthy ? 200 : 503;
            
            _logger.LogInformation("Datenbank Health Check abgeschlossen: Status={Status}, Dauer={Duration}ms", 
                dbCheck.Value.Status, dbCheck.Value.Duration.TotalMilliseconds);

            return StatusCode(statusCode, response);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Ausführen des Datenbank Health Checks");
            
            return StatusCode(503, new
            {
                status = "unhealthy",
                timestamp = DateTime.UtcNow,
                error = "Datenbank Health Check fehlgeschlagen",
                message = ex.Message
            });
        }
    }

    /// <summary>
    /// Readiness Check für Kubernetes/Container-Orchestrierung
    /// </summary>
    /// <returns>Bereitschaftsstatus der Anwendung</returns>
    /// <response code="200">Anwendung ist bereit, Traffic zu empfangen</response>
    /// <response code="503">Anwendung ist noch nicht bereit</response>
    [HttpGet("ready")]
    [ProducesResponseType(200)]
    [ProducesResponseType(503)]
    public async Task<IActionResult> GetReadiness()
    {
        try
        {
            _logger.LogDebug("Readiness Check angefordert");

            // Prüfe kritische Komponenten für Readiness
            var healthReport = await _healthCheckService.CheckHealthAsync(check => 
                check.Tags.Contains("ready"));
            
            var isReady = healthReport.Status == HealthStatus.Healthy;
            var statusCode = isReady ? 200 : 503;

            var response = new
            {
                status = isReady ? "ready" : "not_ready",
                timestamp = DateTime.UtcNow,
                checks = healthReport.Entries.Count,
                message = isReady ? "Anwendung ist bereit" : "Anwendung ist noch nicht bereit"
            };

            _logger.LogInformation("Readiness Check abgeschlossen: Status={Status}", isReady ? "ready" : "not_ready");

            return StatusCode(statusCode, response);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Ausführen des Readiness Checks");
            
            return StatusCode(503, new
            {
                status = "not_ready",
                timestamp = DateTime.UtcNow,
                error = "Readiness Check fehlgeschlagen",
                message = ex.Message
            });
        }
    }

    /// <summary>
    /// Liveness Check für Kubernetes/Container-Orchestrierung
    /// </summary>
    /// <returns>Lebensstatus der Anwendung</returns>
    /// <response code="200">Anwendung läuft</response>
    /// <response code="503">Anwendung sollte neu gestartet werden</response>
    [HttpGet("live")]
    [ProducesResponseType(200)]
    [ProducesResponseType(503)]
    public IActionResult GetLiveness()
    {
        try
        {
            _logger.LogDebug("Liveness Check angefordert");

            // Einfacher Check ob die Anwendung noch reagiert
            var response = new
            {
                status = "alive",
                timestamp = DateTime.UtcNow,
                uptime = DateTime.UtcNow - System.Diagnostics.Process.GetCurrentProcess().StartTime,
                message = "Anwendung läuft"
            };

            return Ok(response);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Ausführen des Liveness Checks");
            
            return StatusCode(503, new
            {
                status = "dead",
                timestamp = DateTime.UtcNow,
                error = "Liveness Check fehlgeschlagen",
                message = ex.Message
            });
        }
    }
}