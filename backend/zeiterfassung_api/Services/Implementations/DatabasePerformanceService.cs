using System.Collections.Concurrent;
using System.Diagnostics;
using ZeiterfassungApi.Services.Interfaces;

namespace ZeiterfassungApi.Services.Implementations;

/// <summary>
/// Service für Datenbank-Performance-Monitoring
/// </summary>
public class DatabasePerformanceService : IDatabasePerformanceService
{
    private readonly ILogger<DatabasePerformanceService> _logger;
    private readonly ConcurrentDictionary<string, OperationMetrics> _activeOperations = new();
    private readonly ConcurrentDictionary<string, List<double>> _operationTimes = new();
    private readonly object _statsLock = new();
    private int _totalOperations = 0;
    private int _slowQueriesCount = 0;
    private DateTime _lastResetTime = DateTime.UtcNow;
    
    // Schwellenwert für langsame Queries (in Millisekunden)
    private const double SlowQueryThresholdMs = 1000;

    public DatabasePerformanceService(ILogger<DatabasePerformanceService> logger)
    {
        _logger = logger;
    }

    public string StartOperation(string operationName)
    {
        var operationId = Guid.NewGuid().ToString();
        var metrics = new OperationMetrics
        {
            OperationName = operationName,
            StartTime = DateTime.UtcNow,
            Stopwatch = Stopwatch.StartNew()
        };
        
        _activeOperations.TryAdd(operationId, metrics);
        
        _logger.LogDebug("Datenbankoperation gestartet: {OperationName} (ID: {OperationId})", 
            operationName, operationId);
        
        return operationId;
    }

    public void EndOperation(string operationId, int recordsAffected = 0)
    {
        if (!_activeOperations.TryRemove(operationId, out var metrics))
        {
            _logger.LogWarning("Unbekannte Datenbankoperation beendet: {OperationId}", operationId);
            return;
        }

        metrics.Stopwatch.Stop();
        var duration = metrics.Stopwatch.Elapsed;
        var durationMs = duration.TotalMilliseconds;

        // Statistiken aktualisieren
        lock (_statsLock)
        {
            _totalOperations++;
            
            if (!_operationTimes.ContainsKey(metrics.OperationName))
            {
                _operationTimes[metrics.OperationName] = new List<double>();
            }
            
            _operationTimes[metrics.OperationName].Add(durationMs);
        }

        // Langsame Queries loggen
        if (durationMs > SlowQueryThresholdMs)
        {
            Interlocked.Increment(ref _slowQueriesCount);
            
            _logger.LogWarning("Langsame Datenbankoperation erkannt: {OperationName} dauerte {Duration}ms (ID: {OperationId}, Datensätze: {RecordsAffected})",
                metrics.OperationName, durationMs, operationId, recordsAffected);
        }
        else
        {
            _logger.LogDebug("Datenbankoperation abgeschlossen: {OperationName} dauerte {Duration}ms (ID: {OperationId}, Datensätze: {RecordsAffected})",
                metrics.OperationName, durationMs, operationId, recordsAffected);
        }

        // Performance-Metriken loggen
        if (_totalOperations % 100 == 0) // Alle 100 Operationen
        {
            LogPerformanceSummary();
        }
    }

    public void LogSlowQuery(string query, TimeSpan duration, object? parameters = null)
    {
        Interlocked.Increment(ref _slowQueriesCount);
        
        _logger.LogWarning("Langsame SQL-Query erkannt: {Duration}ms\nQuery: {Query}\nParameter: {Parameters}",
            duration.TotalMilliseconds, query, parameters);
    }

    public async Task<DatabasePerformanceStats> GetPerformanceStatsAsync()
    {
        await Task.CompletedTask; // Für zukünftige async-Operationen
        
        lock (_statsLock)
        {
            var stats = new DatabasePerformanceStats
            {
                TotalOperations = _totalOperations,
                SlowQueriesCount = _slowQueriesCount,
                LastResetTime = _lastResetTime,
                OperationCounts = new Dictionary<string, int>(),
                AverageExecutionTimes = new Dictionary<string, double>()
            };

            double totalTime = 0;
            int totalCount = 0;

            foreach (var kvp in _operationTimes)
            {
                var operationName = kvp.Key;
                var times = kvp.Value;
                
                if (times.Count > 0)
                {
                    stats.OperationCounts[operationName] = times.Count;
                    stats.AverageExecutionTimes[operationName] = times.Average();
                    
                    totalTime += times.Sum();
                    totalCount += times.Count;
                }
            }

            stats.AverageExecutionTimeMs = totalCount > 0 ? totalTime / totalCount : 0;
            
            return stats;
        }
    }

    private void LogPerformanceSummary()
    {
        lock (_statsLock)
        {
            var summary = new
            {
                TotalOperations = _totalOperations,
                SlowQueries = _slowQueriesCount,
                SlowQueryPercentage = _totalOperations > 0 ? (_slowQueriesCount * 100.0 / _totalOperations) : 0,
                OperationBreakdown = _operationTimes.ToDictionary(
                    kvp => kvp.Key,
                    kvp => new
                    {
                        Count = kvp.Value.Count,
                        AverageMs = kvp.Value.Count > 0 ? kvp.Value.Average() : 0,
                        MaxMs = kvp.Value.Count > 0 ? kvp.Value.Max() : 0
                    })
            };

            _logger.LogInformation("Datenbank-Performance-Zusammenfassung: {@PerformanceSummary}", summary);
        }
    }

    private class OperationMetrics
    {
        public string OperationName { get; set; } = string.Empty;
        public DateTime StartTime { get; set; }
        public Stopwatch Stopwatch { get; set; } = new();
    }
}