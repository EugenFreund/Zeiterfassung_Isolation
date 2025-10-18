namespace ZeiterfassungApi.Services.Interfaces;

/// <summary>
/// Service für Datenbank-Performance-Monitoring
/// </summary>
public interface IDatabasePerformanceService
{
    /// <summary>
    /// Startet die Messung einer Datenbankoperation
    /// </summary>
    /// <param name="operationName">Name der Operation</param>
    /// <returns>Eindeutige ID für die Operation</returns>
    string StartOperation(string operationName);
    
    /// <summary>
    /// Beendet die Messung einer Datenbankoperation
    /// </summary>
    /// <param name="operationId">ID der Operation</param>
    /// <param name="recordsAffected">Anzahl betroffener Datensätze</param>
    void EndOperation(string operationId, int recordsAffected = 0);
    
    /// <summary>
    /// Loggt eine langsame Query
    /// </summary>
    /// <param name="query">Die SQL-Query</param>
    /// <param name="duration">Ausführungsdauer</param>
    /// <param name="parameters">Query-Parameter</param>
    void LogSlowQuery(string query, TimeSpan duration, object? parameters = null);
    
    /// <summary>
    /// Ruft Performance-Statistiken ab
    /// </summary>
    /// <returns>Performance-Statistiken</returns>
    Task<DatabasePerformanceStats> GetPerformanceStatsAsync();
}

/// <summary>
/// Datenbank-Performance-Statistiken
/// </summary>
public class DatabasePerformanceStats
{
    public int TotalOperations { get; set; }
    public double AverageExecutionTimeMs { get; set; }
    public int SlowQueriesCount { get; set; }
    public DateTime LastResetTime { get; set; }
    public Dictionary<string, int> OperationCounts { get; set; } = new();
    public Dictionary<string, double> AverageExecutionTimes { get; set; } = new();
}