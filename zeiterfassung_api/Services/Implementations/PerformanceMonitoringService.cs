using System.Collections.Concurrent;
using System.Diagnostics;
using ZeiterfassungApi.Services.Interfaces;

namespace ZeiterfassungApi.Services.Implementations;

/// <summary>
/// Service für Performance-Monitoring und Metriken-Sammlung
/// </summary>
public class PerformanceMonitoringService : IPerformanceMonitoringService
{
    private readonly ILogger<PerformanceMonitoringService> _logger;
    private readonly ConcurrentDictionary<string, List<ResponseTimeMetric>> _responseTimeMetrics = new();
    private readonly ConcurrentDictionary<string, AuthMetric> _authMetrics = new();
    private readonly ConcurrentDictionary<string, List<DatabaseMetric>> _databaseMetrics = new();
    private readonly ConcurrentDictionary<string, ApplicationMetric> _applicationMetrics = new();
    private readonly DateTime _startTime = DateTime.UtcNow;

    // Konfiguration für Schwellenwerte
    private const double ErrorRateThreshold = 0.05; // 5% Fehlerrate
    private const long SlowResponseThreshold = 2000; // 2 Sekunden
    private const long SlowQueryThreshold = 1000; // 1 Sekunde
    private const int MetricRetentionMinutes = 60; // 1 Stunde

    public PerformanceMonitoringService(ILogger<PerformanceMonitoringService> logger)
    {
        _logger = logger;
        
        // Cleanup-Task für alte Metriken starten
        _ = Task.Run(async () => await CleanupOldMetricsAsync());
    }

    public void RecordApiResponseTime(string endpoint, string method, int statusCode, long elapsedMilliseconds)
    {
        var key = $"{method}:{endpoint}";
        var metric = new ResponseTimeMetric
        {
            Timestamp = DateTime.UtcNow,
            ElapsedMilliseconds = elapsedMilliseconds,
            StatusCode = statusCode,
            IsError = statusCode >= 400
        };

        _responseTimeMetrics.AddOrUpdate(key, 
            new List<ResponseTimeMetric> { metric },
            (_, existing) =>
            {
                lock (existing)
                {
                    existing.Add(metric);
                    // Nur die letzten 1000 Einträge behalten
                    if (existing.Count > 1000)
                    {
                        existing.RemoveRange(0, existing.Count - 1000);
                    }
                }
                return existing;
            });

        // Warnung bei langsamen Responses
        if (elapsedMilliseconds > SlowResponseThreshold)
        {
            _logger.LogWarning(
                "Slow API Response: {Method} {Endpoint} took {ElapsedMs}ms (Status: {StatusCode})",
                method, endpoint, elapsedMilliseconds, statusCode);
        }

        // Fehler-Logging
        if (statusCode >= 500)
        {
            _logger.LogError(
                "API Error Response: {Method} {Endpoint} returned {StatusCode} in {ElapsedMs}ms",
                method, endpoint, statusCode, elapsedMilliseconds);
        }
    }

    public void RecordAuthenticationAttempt(string endpoint, bool success, string? userId = null)
    {
        var key = endpoint;
        var timestamp = DateTime.UtcNow;

        _authMetrics.AddOrUpdate(key,
            new AuthMetric
            {
                TotalAttempts = 1,
                SuccessfulAttempts = success ? 1 : 0,
                FailedAttempts = success ? 0 : 1,
                LastAttempt = timestamp,
                UniqueUsers = !string.IsNullOrEmpty(userId) ? new HashSet<string> { userId } : new HashSet<string>()
            },
            (_, existing) =>
            {
                lock (existing)
                {
                    existing.TotalAttempts++;
                    if (success)
                        existing.SuccessfulAttempts++;
                    else
                        existing.FailedAttempts++;
                    
                    existing.LastAttempt = timestamp;
                    
                    if (!string.IsNullOrEmpty(userId))
                        existing.UniqueUsers.Add(userId);
                }
                return existing;
            });

        // Logging für Authentifizierungsversuche
        if (success)
        {
            _logger.LogInformation(
                "Authentication Success: {Endpoint} for user {UserId}",
                endpoint, userId ?? "Unknown");
        }
        else
        {
            _logger.LogWarning(
                "Authentication Failed: {Endpoint} for user {UserId}",
                endpoint, userId ?? "Unknown");
        }
    }

    public void RecordDatabaseQueryPerformance(string operation, long elapsedMilliseconds, bool success)
    {
        var metric = new DatabaseMetric
        {
            Timestamp = DateTime.UtcNow,
            Operation = operation,
            ElapsedMilliseconds = elapsedMilliseconds,
            Success = success
        };

        _databaseMetrics.AddOrUpdate(operation,
            new List<DatabaseMetric> { metric },
            (_, existing) =>
            {
                lock (existing)
                {
                    existing.Add(metric);
                    // Nur die letzten 500 Einträge behalten
                    if (existing.Count > 500)
                    {
                        existing.RemoveRange(0, existing.Count - 500);
                    }
                }
                return existing;
            });

        // Warnung bei langsamen Queries
        if (elapsedMilliseconds > SlowQueryThreshold)
        {
            _logger.LogWarning(
                "Slow Database Query: {Operation} took {ElapsedMs}ms (Success: {Success})",
                operation, elapsedMilliseconds, success);
        }

        // Fehler-Logging
        if (!success)
        {
            _logger.LogError(
                "Database Query Failed: {Operation} failed after {ElapsedMs}ms",
                operation, elapsedMilliseconds);
        }
    }

    public void RecordApplicationMetric(string metricName, double value, Dictionary<string, string>? tags = null)
    {
        var metric = new ApplicationMetric
        {
            Name = metricName,
            Value = value,
            Timestamp = DateTime.UtcNow,
            Tags = tags ?? new Dictionary<string, string>()
        };

        _applicationMetrics.AddOrUpdate(metricName, metric, (_, _) => metric);

        _logger.LogDebug(
            "Application Metric: {MetricName} = {Value} {@Tags}",
            metricName, value, tags);
    }

    public async Task<PerformanceStatistics> GetPerformanceStatisticsAsync()
    {
        return await Task.Run(() =>
        {
            var stats = new PerformanceStatistics
            {
                ApiMetrics = CalculateApiMetrics(),
                AuthMetrics = CalculateAuthMetrics(),
                DatabaseMetrics = CalculateDatabaseMetrics(),
                SystemMetrics = CalculateSystemMetrics()
            };

            return stats;
        });
    }

    public async Task<bool> CheckErrorRateThresholdAsync(TimeSpan timeWindow)
    {
        return await Task.Run(() =>
        {
            var cutoffTime = DateTime.UtcNow - timeWindow;
            var totalRequests = 0;
            var errorRequests = 0;

            foreach (var kvp in _responseTimeMetrics)
            {
                lock (kvp.Value)
                {
                    var recentMetrics = kvp.Value.Where(m => m.Timestamp >= cutoffTime).ToList();
                    totalRequests += recentMetrics.Count;
                    errorRequests += recentMetrics.Count(m => m.IsError);
                }
            }

            if (totalRequests == 0) return false;

            var errorRate = (double)errorRequests / totalRequests;
            var thresholdExceeded = errorRate > ErrorRateThreshold;

            if (thresholdExceeded)
            {
                _logger.LogWarning(
                    "Error Rate Threshold Exceeded: {ErrorRate:P2} > {Threshold:P2} in the last {TimeWindow}",
                    errorRate, ErrorRateThreshold, timeWindow);
            }

            return thresholdExceeded;
        });
    }

    private ApiMetrics CalculateApiMetrics()
    {
        var allMetrics = new List<ResponseTimeMetric>();
        var endpointMetrics = new Dictionary<string, EndpointMetrics>();

        foreach (var kvp in _responseTimeMetrics)
        {
            List<ResponseTimeMetric> metrics;
            lock (kvp.Value)
            {
                metrics = kvp.Value.ToList();
            }

            allMetrics.AddRange(metrics);

            var errorCount = metrics.Count(m => m.IsError);
            var avgResponseTime = metrics.Any() ? metrics.Average(m => m.ElapsedMilliseconds) : 0;

            endpointMetrics[kvp.Key] = new EndpointMetrics
            {
                Endpoint = kvp.Key,
                RequestCount = metrics.Count,
                AverageResponseTime = avgResponseTime,
                ErrorCount = errorCount,
                ErrorRate = metrics.Count > 0 ? (double)errorCount / metrics.Count : 0
            };
        }

        var responseTimes = allMetrics.Select(m => (double)m.ElapsedMilliseconds).OrderBy(x => x).ToArray();

        return new ApiMetrics
        {
            TotalRequests = allMetrics.Count,
            AverageResponseTime = responseTimes.Any() ? responseTimes.Average() : 0,
            MedianResponseTime = CalculatePercentile(responseTimes, 0.5),
            P95ResponseTime = CalculatePercentile(responseTimes, 0.95),
            P99ResponseTime = CalculatePercentile(responseTimes, 0.99),
            ErrorCount = allMetrics.Count(m => m.IsError),
            ErrorRate = allMetrics.Count > 0 ? (double)allMetrics.Count(m => m.IsError) / allMetrics.Count : 0,
            EndpointMetrics = endpointMetrics
        };
    }

    private AuthenticationMetrics CalculateAuthMetrics()
    {
        var totalAttempts = 0;
        var successfulAttempts = 0;
        var failedAttempts = 0;
        var uniqueUsers = new HashSet<string>();

        foreach (var kvp in _authMetrics)
        {
            lock (kvp.Value)
            {
                totalAttempts += kvp.Value.TotalAttempts;
                successfulAttempts += kvp.Value.SuccessfulAttempts;
                failedAttempts += kvp.Value.FailedAttempts;
                foreach (var user in kvp.Value.UniqueUsers)
                {
                    uniqueUsers.Add(user);
                }
            }
        }

        return new AuthenticationMetrics
        {
            TotalAttempts = totalAttempts,
            SuccessfulAttempts = successfulAttempts,
            FailedAttempts = failedAttempts,
            SuccessRate = totalAttempts > 0 ? (double)successfulAttempts / totalAttempts : 0,
            UniqueUsers = uniqueUsers.Count
        };
    }

    private DatabaseMetrics CalculateDatabaseMetrics()
    {
        var allMetrics = new List<DatabaseMetric>();
        var operationTimes = new Dictionary<string, double>();

        foreach (var kvp in _databaseMetrics)
        {
            List<DatabaseMetric> metrics;
            lock (kvp.Value)
            {
                metrics = kvp.Value.ToList();
            }

            allMetrics.AddRange(metrics);
            
            if (metrics.Any())
            {
                operationTimes[kvp.Key] = metrics.Average(m => m.ElapsedMilliseconds);
            }
        }

        return new DatabaseMetrics
        {
            TotalQueries = allMetrics.Count,
            AverageQueryTime = allMetrics.Any() ? allMetrics.Average(m => m.ElapsedMilliseconds) : 0,
            SlowQueries = allMetrics.Count(m => m.ElapsedMilliseconds > SlowQueryThreshold),
            FailedQueries = allMetrics.Count(m => !m.Success),
            FailureRate = allMetrics.Count > 0 ? (double)allMetrics.Count(m => !m.Success) / allMetrics.Count : 0,
            OperationTimes = operationTimes
        };
    }

    private SystemMetrics CalculateSystemMetrics()
    {
        var process = Process.GetCurrentProcess();
        
        return new SystemMetrics
        {
            CpuUsage = 0, // CPU-Usage ist komplex zu berechnen, hier vereinfacht
            MemoryUsage = process.WorkingSet64,
            ActiveConnections = 0, // Würde echte Connection-Pool-Metriken benötigen
            Uptime = DateTime.UtcNow - _startTime
        };
    }

    private static double CalculatePercentile(double[] sortedValues, double percentile)
    {
        if (!sortedValues.Any()) return 0;
        
        var index = percentile * (sortedValues.Length - 1);
        var lower = (int)Math.Floor(index);
        var upper = (int)Math.Ceiling(index);
        
        if (lower == upper) return sortedValues[lower];
        
        var weight = index - lower;
        return sortedValues[lower] * (1 - weight) + sortedValues[upper] * weight;
    }

    private async Task CleanupOldMetricsAsync()
    {
        while (true)
        {
            try
            {
                await Task.Delay(TimeSpan.FromMinutes(10)); // Alle 10 Minuten aufräumen
                
                var cutoffTime = DateTime.UtcNow - TimeSpan.FromMinutes(MetricRetentionMinutes);
                
                // Response-Time-Metriken aufräumen
                foreach (var kvp in _responseTimeMetrics.ToList())
                {
                    lock (kvp.Value)
                    {
                        kvp.Value.RemoveAll(m => m.Timestamp < cutoffTime);
                        if (!kvp.Value.Any())
                        {
                            _responseTimeMetrics.TryRemove(kvp.Key, out _);
                        }
                    }
                }
                
                // Datenbank-Metriken aufräumen
                foreach (var kvp in _databaseMetrics.ToList())
                {
                    lock (kvp.Value)
                    {
                        kvp.Value.RemoveAll(m => m.Timestamp < cutoffTime);
                        if (!kvp.Value.Any())
                        {
                            _databaseMetrics.TryRemove(kvp.Key, out _);
                        }
                    }
                }
                
                _logger.LogDebug("Performance metrics cleanup completed");
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error during performance metrics cleanup");
            }
        }
    }
}

// Hilfsklassen für interne Metriken
internal class ResponseTimeMetric
{
    public DateTime Timestamp { get; set; }
    public long ElapsedMilliseconds { get; set; }
    public int StatusCode { get; set; }
    public bool IsError { get; set; }
}

internal class AuthMetric
{
    public int TotalAttempts { get; set; }
    public int SuccessfulAttempts { get; set; }
    public int FailedAttempts { get; set; }
    public DateTime LastAttempt { get; set; }
    public HashSet<string> UniqueUsers { get; set; } = new();
}

internal class DatabaseMetric
{
    public DateTime Timestamp { get; set; }
    public string Operation { get; set; } = string.Empty;
    public long ElapsedMilliseconds { get; set; }
    public bool Success { get; set; }
}

internal class ApplicationMetric
{
    public string Name { get; set; } = string.Empty;
    public double Value { get; set; }
    public DateTime Timestamp { get; set; }
    public Dictionary<string, string> Tags { get; set; } = new();
}