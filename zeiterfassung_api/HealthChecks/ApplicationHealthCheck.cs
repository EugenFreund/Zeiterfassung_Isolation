using Microsoft.Extensions.Diagnostics.HealthChecks;
using System.Reflection;

namespace ZeiterfassungApi.HealthChecks;

/// <summary>
/// Health Check für allgemeine Anwendungsgesundheit und Systemressourcen
/// </summary>
public class ApplicationHealthCheck : IHealthCheck
{
    private readonly ILogger<ApplicationHealthCheck> _logger;
    private readonly IConfiguration _configuration;

    public ApplicationHealthCheck(ILogger<ApplicationHealthCheck> logger, IConfiguration configuration)
    {
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
        _configuration = configuration ?? throw new ArgumentNullException(nameof(configuration));
    }

    public Task<HealthCheckResult> CheckHealthAsync(
        HealthCheckContext context, 
        CancellationToken cancellationToken = default)
    {
        try
        {
            _logger.LogDebug("Führe Anwendungs-Health-Check aus...");

            var assembly = Assembly.GetExecutingAssembly();
            var version = assembly.GetName().Version?.ToString() ?? "Unknown";
            
            // Speicher-Check
            var workingSet = Environment.WorkingSet;
            var memoryMB = workingSet / (1024 * 1024);
            
            // Uptime berechnen
            var processStartTime = System.Diagnostics.Process.GetCurrentProcess().StartTime;
            var uptime = DateTime.Now - processStartTime;

            // Konfiguration prüfen
            var hasDbConnection = !string.IsNullOrEmpty(_configuration.GetConnectionString("DefaultConnection"));
            var hasJwtKey = !string.IsNullOrEmpty(_configuration["JwtSettings:SecretKey"]);

            var data = new Dictionary<string, object>
            {
                ["application_version"] = version,
                ["environment"] = Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT") ?? "Unknown",
                ["memory_usage_mb"] = memoryMB,
                ["uptime"] = uptime.ToString(@"dd\.hh\:mm\:ss"),
                ["uptime_seconds"] = (int)uptime.TotalSeconds,
                ["machine_name"] = Environment.MachineName,
                ["processor_count"] = Environment.ProcessorCount,
                ["os_version"] = Environment.OSVersion.ToString(),
                ["clr_version"] = Environment.Version.ToString(),
                ["has_database_config"] = hasDbConnection,
                ["has_jwt_config"] = hasJwtKey,
                ["check_time"] = DateTime.UtcNow
            };

            // Warnungen bei hohem Speicherverbrauch
            var status = HealthStatus.Healthy;
            var description = "Anwendung läuft normal";

            if (memoryMB > 500) // Warnung bei über 500MB
            {
                status = HealthStatus.Degraded;
                description = $"Hoher Speicherverbrauch: {memoryMB}MB";
                _logger.LogWarning("Hoher Speicherverbrauch erkannt: {MemoryMB}MB", memoryMB);
            }

            if (!hasDbConnection || !hasJwtKey)
            {
                status = HealthStatus.Degraded;
                description = "Konfigurationsprobleme erkannt";
                _logger.LogWarning("Konfigurationsprobleme: DB={HasDb}, JWT={HasJwt}", hasDbConnection, hasJwtKey);
            }

            _logger.LogDebug("Anwendungs-Health-Check abgeschlossen: {Status}, Speicher: {MemoryMB}MB, Uptime: {Uptime}", 
                status, memoryMB, uptime);

            return Task.FromResult(new HealthCheckResult(status, description, data: data));
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Anwendungs-Health-Check fehlgeschlagen");
            
            return Task.FromResult(HealthCheckResult.Unhealthy(
                "Anwendungs-Health-Check fehlgeschlagen", 
                ex, 
                new Dictionary<string, object>
                {
                    ["error"] = ex.Message,
                    ["check_time"] = DateTime.UtcNow
                }));
        }
    }
}