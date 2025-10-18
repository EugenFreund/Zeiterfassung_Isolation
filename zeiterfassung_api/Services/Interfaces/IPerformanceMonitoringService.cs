namespace ZeiterfassungApi.Services.Interfaces;

/// <summary>
/// Service für Performance-Monitoring und Metriken-Sammlung
/// </summary>
public interface IPerformanceMonitoringService
{
    /// <summary>
    /// Erfasst API-Response-Zeit-Metriken
    /// </summary>
    void RecordApiResponseTime(string endpoint, string method, int statusCode, long elapsedMilliseconds);

    /// <summary>
    /// Erfasst Authentifizierungsversuche
    /// </summary>
    void RecordAuthenticationAttempt(string endpoint, bool success, string? userId = null);

    /// <summary>
    /// Erfasst Datenbankabfrage-Performance
    /// </summary>
    void RecordDatabaseQueryPerformance(string operation, long elapsedMilliseconds, bool success);

    /// <summary>
    /// Erfasst allgemeine Anwendungsmetriken
    /// </summary>
    void RecordApplicationMetric(string metricName, double value, Dictionary<string, string>? tags = null);

    /// <summary>
    /// Gibt aktuelle Performance-Statistiken zurück
    /// </summary>
    Task<PerformanceStatistics> GetPerformanceStatisticsAsync();

    /// <summary>
    /// Prüft, ob Fehlerrate-Schwellenwerte überschritten wurden
    /// </summary>
    Task<bool> CheckErrorRateThresholdAsync(TimeSpan timeWindow);
}

/// <summary>
/// Performance-Statistiken für Monitoring
/// </summary>
public class PerformanceStatistics
{
    public DateTime Timestamp { get; set; } = DateTime.UtcNow;
    public ApiMetrics ApiMetrics { get; set; } = new();
    public AuthenticationMetrics AuthMetrics { get; set; } = new();
    public DatabaseMetrics DatabaseMetrics { get; set; } = new();
    public SystemMetrics SystemMetrics { get; set; } = new();
}

public class ApiMetrics
{
    public int TotalRequests { get; set; }
    public double AverageResponseTime { get; set; }
    public double MedianResponseTime { get; set; }
    public double P95ResponseTime { get; set; }
    public double P99ResponseTime { get; set; }
    public int ErrorCount { get; set; }
    public double ErrorRate { get; set; }
    public Dictionary<string, EndpointMetrics> EndpointMetrics { get; set; } = new();
}

public class EndpointMetrics
{
    public string Endpoint { get; set; } = string.Empty;
    public int RequestCount { get; set; }
    public double AverageResponseTime { get; set; }
    public int ErrorCount { get; set; }
    public double ErrorRate { get; set; }
}

public class AuthenticationMetrics
{
    public int TotalAttempts { get; set; }
    public int SuccessfulAttempts { get; set; }
    public int FailedAttempts { get; set; }
    public double SuccessRate { get; set; }
    public int UniqueUsers { get; set; }
    public Dictionary<string, int> FailureReasons { get; set; } = new();
}

public class DatabaseMetrics
{
    public int TotalQueries { get; set; }
    public double AverageQueryTime { get; set; }
    public int SlowQueries { get; set; }
    public int FailedQueries { get; set; }
    public double FailureRate { get; set; }
    public Dictionary<string, double> OperationTimes { get; set; } = new();
}

public class SystemMetrics
{
    public double CpuUsage { get; set; }
    public long MemoryUsage { get; set; }
    public int ActiveConnections { get; set; }
    public TimeSpan Uptime { get; set; }
}