using Microsoft.Extensions.Diagnostics.HealthChecks;
using Microsoft.EntityFrameworkCore;
using ZeiterfassungApi.Data;

namespace ZeiterfassungApi.HealthChecks;

/// <summary>
/// Health Check für Datenbankverbindung und -verfügbarkeit
/// </summary>
public class DatabaseHealthCheck : IHealthCheck
{
    private readonly ZeiterfassungDbContext _context;
    private readonly ILogger<DatabaseHealthCheck> _logger;

    public DatabaseHealthCheck(ZeiterfassungDbContext context, ILogger<DatabaseHealthCheck> logger)
    {
        _context = context ?? throw new ArgumentNullException(nameof(context));
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
    }

    public async Task<HealthCheckResult> CheckHealthAsync(
        HealthCheckContext context, 
        CancellationToken cancellationToken = default)
    {
        try
        {
            _logger.LogDebug("Führe Datenbank-Health-Check aus...");

            // Teste Datenbankverbindung
            var canConnect = await _context.Database.CanConnectAsync(cancellationToken);
            
            if (!canConnect)
            {
                _logger.LogWarning("Datenbankverbindung fehlgeschlagen");
                return HealthCheckResult.Unhealthy("Kann keine Verbindung zur Datenbank herstellen");
            }

            // Teste einfache Abfrage
            var userCount = await _context.Users.CountAsync(cancellationToken);
            var timeEntryCount = await _context.TimeEntries.CountAsync(cancellationToken);

            var data = new Dictionary<string, object>
            {
                ["database_connection"] = "OK",
                ["user_count"] = userCount,
                ["time_entry_count"] = timeEntryCount,
                ["check_time"] = DateTime.UtcNow
            };

            _logger.LogDebug("Datenbank-Health-Check erfolgreich: {UserCount} Benutzer, {TimeEntryCount} Zeiteinträge", 
                userCount, timeEntryCount);

            return HealthCheckResult.Healthy("Datenbank ist verfügbar und funktionsfähig", data);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Datenbank-Health-Check fehlgeschlagen");
            
            return HealthCheckResult.Unhealthy(
                "Datenbank-Health-Check fehlgeschlagen", 
                ex, 
                new Dictionary<string, object>
                {
                    ["error"] = ex.Message,
                    ["check_time"] = DateTime.UtcNow
                });
        }
    }
}