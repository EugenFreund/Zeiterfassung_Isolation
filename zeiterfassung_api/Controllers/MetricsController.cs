using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ZeiterfassungApi.Services.Interfaces;

namespace ZeiterfassungApi.Controllers;

/// <summary>
/// Controller für Performance-Metriken und Monitoring
/// </summary>
[ApiController]
[Route("api/v{version:apiVersion}/[controller]")]
[Asp.Versioning.ApiVersion("1.0")]
[Authorize(Roles = "admin")]
public class MetricsController : ControllerBase
{
    private readonly IPerformanceMonitoringService _performanceService;
    private readonly ILogger<MetricsController> _logger;

    public MetricsController(
        IPerformanceMonitoringService performanceService,
        ILogger<MetricsController> logger)
    {
        _performanceService = performanceService;
        _logger = logger;
    }

    /// <summary>
    /// Ruft aktuelle Performance-Statistiken ab
    /// </summary>
    /// <returns>Performance-Statistiken</returns>
    [HttpGet("performance")]
    public async Task<ActionResult<PerformanceStatistics>> GetPerformanceStatistics()
    {
        try
        {
            var statistics = await _performanceService.GetPerformanceStatisticsAsync();
            
            _logger.LogInformation(
                "Performance statistics requested by admin user {UserId}",
                User.FindFirst("user_id")?.Value);
            
            return Ok(statistics);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error retrieving performance statistics");
            return StatusCode(500, new { message = "Fehler beim Abrufen der Performance-Statistiken" });
        }
    }

    /// <summary>
    /// Prüft, ob Fehlerrate-Schwellenwerte überschritten wurden
    /// </summary>
    /// <param name="timeWindowMinutes">Zeitfenster in Minuten (Standard: 15)</param>
    /// <returns>True, wenn Schwellenwerte überschritten wurden</returns>
    [HttpGet("error-rate-check")]
    public async Task<ActionResult<ErrorRateCheckResult>> CheckErrorRateThreshold([FromQuery] int timeWindowMinutes = 15)
    {
        try
        {
            var timeWindow = TimeSpan.FromMinutes(timeWindowMinutes);
            var thresholdExceeded = await _performanceService.CheckErrorRateThresholdAsync(timeWindow);
            
            var result = new ErrorRateCheckResult
            {
                ThresholdExceeded = thresholdExceeded,
                TimeWindowMinutes = timeWindowMinutes,
                CheckedAt = DateTime.UtcNow
            };
            
            _logger.LogInformation(
                "Error rate threshold check: {ThresholdExceeded} for {TimeWindow} minutes by admin user {UserId}",
                thresholdExceeded, timeWindowMinutes, User.FindFirst("user_id")?.Value);
            
            return Ok(result);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error checking error rate threshold");
            return StatusCode(500, new { message = "Fehler beim Prüfen der Fehlerrate-Schwellenwerte" });
        }
    }

    /// <summary>
    /// Erfasst eine benutzerdefinierte Anwendungsmetrik
    /// </summary>
    /// <param name="request">Metrik-Daten</param>
    /// <returns>Bestätigung</returns>
    [HttpPost("custom")]
    public ActionResult RecordCustomMetric([FromBody] CustomMetricRequest request)
    {
        try
        {
            if (string.IsNullOrWhiteSpace(request.Name))
            {
                return BadRequest(new { message = "Metrik-Name ist erforderlich" });
            }

            _performanceService.RecordApplicationMetric(request.Name, request.Value, request.Tags);
            
            _logger.LogInformation(
                "Custom metric recorded: {MetricName} = {Value} by admin user {UserId}",
                request.Name, request.Value, User.FindFirst("user_id")?.Value);
            
            return Ok(new { message = "Metrik erfolgreich erfasst" });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error recording custom metric {MetricName}", request.Name);
            return StatusCode(500, new { message = "Fehler beim Erfassen der benutzerdefinierten Metrik" });
        }
    }

    /// <summary>
    /// Ruft eine Zusammenfassung der wichtigsten Metriken ab
    /// </summary>
    /// <returns>Metriken-Zusammenfassung</returns>
    [HttpGet("summary")]
    public async Task<ActionResult<MetricsSummary>> GetMetricsSummary()
    {
        try
        {
            var statistics = await _performanceService.GetPerformanceStatisticsAsync();
            var errorRateExceeded = await _performanceService.CheckErrorRateThresholdAsync(TimeSpan.FromMinutes(15));
            
            var summary = new MetricsSummary
            {
                TotalRequests = statistics.ApiMetrics.TotalRequests,
                AverageResponseTime = statistics.ApiMetrics.AverageResponseTime,
                ErrorRate = statistics.ApiMetrics.ErrorRate,
                ErrorRateThresholdExceeded = errorRateExceeded,
                AuthenticationSuccessRate = statistics.AuthMetrics.SuccessRate,
                DatabaseAverageQueryTime = statistics.DatabaseMetrics.AverageQueryTime,
                SystemMemoryUsage = statistics.SystemMetrics.MemoryUsage,
                SystemUptime = statistics.SystemMetrics.Uptime,
                GeneratedAt = DateTime.UtcNow
            };
            
            _logger.LogInformation(
                "Metrics summary requested by admin user {UserId}",
                User.FindFirst("user_id")?.Value);
            
            return Ok(summary);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error retrieving metrics summary");
            return StatusCode(500, new { message = "Fehler beim Abrufen der Metriken-Zusammenfassung" });
        }
    }
}

/// <summary>
/// Request-Modell für benutzerdefinierte Metriken
/// </summary>
public class CustomMetricRequest
{
    public string Name { get; set; } = string.Empty;
    public double Value { get; set; }
    public Dictionary<string, string>? Tags { get; set; }
}

/// <summary>
/// Ergebnis der Fehlerrate-Prüfung
/// </summary>
public class ErrorRateCheckResult
{
    public bool ThresholdExceeded { get; set; }
    public int TimeWindowMinutes { get; set; }
    public DateTime CheckedAt { get; set; }
}

/// <summary>
/// Zusammenfassung der wichtigsten Metriken
/// </summary>
public class MetricsSummary
{
    public int TotalRequests { get; set; }
    public double AverageResponseTime { get; set; }
    public double ErrorRate { get; set; }
    public bool ErrorRateThresholdExceeded { get; set; }
    public double AuthenticationSuccessRate { get; set; }
    public double DatabaseAverageQueryTime { get; set; }
    public long SystemMemoryUsage { get; set; }
    public TimeSpan SystemUptime { get; set; }
    public DateTime GeneratedAt { get; set; }
}