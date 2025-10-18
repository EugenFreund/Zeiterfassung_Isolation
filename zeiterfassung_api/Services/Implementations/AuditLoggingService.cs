using System.Collections.Concurrent;
using System.Diagnostics;
using System.Text.Json;
using Serilog;
using ZeiterfassungApi.Services.Interfaces;

namespace ZeiterfassungApi.Services.Implementations;

/// <summary>
/// Service für Audit-Logging und Compliance-Protokollierung
/// </summary>
public class AuditLoggingService : IAuditLoggingService
{
    private readonly ILogger<AuditLoggingService> _logger;
    private readonly IConfiguration _configuration;
    private readonly ConcurrentQueue<AuditLogEntry> _auditLogQueue = new();
    private readonly Timer _flushTimer;
    
    // Konfiguration für Aufbewahrungsrichtlinien
    private readonly int _retentionDays;
    private readonly int _maxLogEntries;
    private readonly bool _enableDetailedLogging;

    public AuditLoggingService(
        ILogger<AuditLoggingService> logger,
        IConfiguration configuration)
    {
        _logger = logger;
        _configuration = configuration;
        
        // Konfiguration laden
        _retentionDays = _configuration.GetValue<int>("AuditLogging:RetentionDays", 90);
        _maxLogEntries = _configuration.GetValue<int>("AuditLogging:MaxLogEntries", 10000);
        _enableDetailedLogging = _configuration.GetValue<bool>("AuditLogging:EnableDetailedLogging", true);
        
        // Timer für periodisches Leeren der Queue
        _flushTimer = new Timer(FlushAuditLogs, null, TimeSpan.FromMinutes(1), TimeSpan.FromMinutes(1));
        
        // Cleanup-Task starten
        _ = Task.Run(async () => await PeriodicCleanupAsync());
    }

    public async Task LogAdminOperationAsync(string operation, string adminUserId, string adminUserName, object? details = null, string? targetUserId = null)
    {
        var auditEntry = new AuditLogEntry
        {
            EventType = AuditEventTypes.AdminOperation,
            Operation = operation,
            AdminUserId = adminUserId,
            AdminUserName = adminUserName,
            TargetUserId = targetUserId,
            Success = true,
            Details = details != null ? JsonSerializer.Serialize(details) : null,
            CorrelationId = GetCorrelationId()
        };

        await LogAuditEntryAsync(auditEntry);

        // Strukturiertes Logging für Serilog
        using var enricher = Serilog.Context.LogContext.PushProperty("AuditLog", true);
        using var operationEnricher = Serilog.Context.LogContext.PushProperty("AuditOperation", operation);
        using var adminEnricher = Serilog.Context.LogContext.PushProperty("AdminUserId", adminUserId);

        Log.Information(
            "AUDIT: Admin Operation - {AdminUserName} ({AdminUserId}) performed {Operation} on target user {TargetUserId}",
            adminUserName, adminUserId, operation, targetUserId ?? "N/A");
    }

    public async Task LogAuthenticationEventAsync(string eventType, string? userId, string? userName, bool success, string? ipAddress = null, string? userAgent = null, string? failureReason = null)
    {
        var auditEntry = new AuditLogEntry
        {
            EventType = AuditEventTypes.Authentication,
            Operation = eventType,
            UserId = userId,
            UserName = userName,
            Success = success,
            IpAddress = ipAddress,
            UserAgent = userAgent,
            FailureReason = failureReason,
            CorrelationId = GetCorrelationId()
        };

        await LogAuditEntryAsync(auditEntry);

        // Strukturiertes Logging
        using var enricher = Serilog.Context.LogContext.PushProperty("AuditLog", true);
        using var eventEnricher = Serilog.Context.LogContext.PushProperty("AuthEvent", eventType);
        using var userEnricher = Serilog.Context.LogContext.PushProperty("UserId", userId);

        if (success)
        {
            Log.Information(
                "AUDIT: Authentication Success - {UserName} ({UserId}) {EventType} from {IpAddress}",
                userName ?? "Unknown", userId ?? "Unknown", eventType, ipAddress ?? "Unknown");
        }
        else
        {
            Log.Warning(
                "AUDIT: Authentication Failed - {UserName} ({UserId}) {EventType} from {IpAddress} - Reason: {FailureReason}",
                userName ?? "Unknown", userId ?? "Unknown", eventType, ipAddress ?? "Unknown", failureReason ?? "Unknown");
        }
    }

    public async Task LogDataAccessAsync(string operation, string userId, string userName, string dataType, string? recordId = null, object? details = null)
    {
        var auditEntry = new AuditLogEntry
        {
            EventType = AuditEventTypes.DataAccess,
            Operation = operation,
            UserId = userId,
            UserName = userName,
            DataType = dataType,
            RecordId = recordId,
            Success = true,
            Details = details != null ? JsonSerializer.Serialize(details) : null,
            CorrelationId = GetCorrelationId()
        };

        await LogAuditEntryAsync(auditEntry);

        // Strukturiertes Logging nur für kritische Datenoperationen
        if (operation is AuditOperations.DataCreated or AuditOperations.DataUpdated or AuditOperations.DataDeleted)
        {
            using var enricher = Serilog.Context.LogContext.PushProperty("AuditLog", true);
            using var operationEnricher = Serilog.Context.LogContext.PushProperty("DataOperation", operation);
            using var userEnricher = Serilog.Context.LogContext.PushProperty("UserId", userId);

            Log.Information(
                "AUDIT: Data Access - {UserName} ({UserId}) performed {Operation} on {DataType} {RecordId}",
                userName, userId, operation, dataType, recordId ?? "N/A");
        }
    }

    public async Task LogPasswordOperationAsync(string operation, string userId, string? adminUserId = null, string? ipAddress = null)
    {
        var auditEntry = new AuditLogEntry
        {
            EventType = AuditEventTypes.PasswordOperation,
            Operation = operation,
            UserId = userId,
            AdminUserId = adminUserId,
            Success = true,
            IpAddress = ipAddress,
            CorrelationId = GetCorrelationId()
        };

        await LogAuditEntryAsync(auditEntry);

        // Strukturiertes Logging für Passwort-Operationen
        using var enricher = Serilog.Context.LogContext.PushProperty("AuditLog", true);
        using var operationEnricher = Serilog.Context.LogContext.PushProperty("PasswordOperation", operation);
        using var userEnricher = Serilog.Context.LogContext.PushProperty("UserId", userId);

        if (!string.IsNullOrEmpty(adminUserId))
        {
            Log.Warning(
                "AUDIT: Password Operation - Admin {AdminUserId} performed {Operation} for user {UserId} from {IpAddress}",
                adminUserId, operation, userId, ipAddress ?? "Unknown");
        }
        else
        {
            Log.Information(
                "AUDIT: Password Operation - User {UserId} performed {Operation} from {IpAddress}",
                userId, operation, ipAddress ?? "Unknown");
        }
    }

    public async Task LogSystemEventAsync(string eventType, string description, object? details = null)
    {
        var auditEntry = new AuditLogEntry
        {
            EventType = AuditEventTypes.SystemEvent,
            Operation = eventType,
            Success = true,
            Details = details != null ? JsonSerializer.Serialize(details) : null,
            CorrelationId = GetCorrelationId()
        };

        // Beschreibung in Details speichern, falls nicht bereits vorhanden
        if (string.IsNullOrEmpty(auditEntry.Details))
        {
            auditEntry.Details = JsonSerializer.Serialize(new { description });
        }

        await LogAuditEntryAsync(auditEntry);

        // Strukturiertes Logging für System-Events
        using var enricher = Serilog.Context.LogContext.PushProperty("AuditLog", true);
        using var eventEnricher = Serilog.Context.LogContext.PushProperty("SystemEvent", eventType);

        Log.Information("AUDIT: System Event - {EventType}: {Description}", eventType, description);
    }

    public async Task<IEnumerable<AuditLogEntry>> GetAuditLogsAsync(DateTime? fromDate = null, DateTime? toDate = null, string? userId = null, string? operation = null, int maxResults = 1000)
    {
        // In einer echten Implementierung würde man hier eine Datenbank abfragen
        // Für diese Demo verwenden wir die In-Memory-Queue
        await Task.CompletedTask;

        var logs = _auditLogQueue.ToArray().AsEnumerable();

        // Filter anwenden
        if (fromDate.HasValue)
            logs = logs.Where(l => l.Timestamp >= fromDate.Value);

        if (toDate.HasValue)
            logs = logs.Where(l => l.Timestamp <= toDate.Value);

        if (!string.IsNullOrEmpty(userId))
            logs = logs.Where(l => l.UserId == userId || l.AdminUserId == userId || l.TargetUserId == userId);

        if (!string.IsNullOrEmpty(operation))
            logs = logs.Where(l => l.Operation.Contains(operation, StringComparison.OrdinalIgnoreCase));

        return logs
            .OrderByDescending(l => l.Timestamp)
            .Take(Math.Min(maxResults, 1000))
            .ToList();
    }

    public async Task CleanupOldAuditLogsAsync()
    {
        var cutoffDate = DateTime.UtcNow.AddDays(-_retentionDays);
        var removedCount = 0;

        // In einer echten Implementierung würde man hier alte Einträge aus der Datenbank löschen
        // Für diese Demo simulieren wir die Bereinigung
        var logsToRemove = _auditLogQueue.Where(l => l.Timestamp < cutoffDate).ToList();
        removedCount = logsToRemove.Count;

        await Task.CompletedTask;

        if (removedCount > 0)
        {
            _logger.LogInformation(
                "Audit log cleanup completed: {RemovedCount} entries older than {CutoffDate} were removed",
                removedCount, cutoffDate);

            await LogSystemEventAsync(
                AuditOperations.SystemEvent,
                $"Audit log cleanup completed: {removedCount} entries removed",
                new { removedCount, cutoffDate, retentionDays = _retentionDays });
        }
    }

    private async Task LogAuditEntryAsync(AuditLogEntry entry)
    {
        // Zur Queue hinzufügen
        _auditLogQueue.Enqueue(entry);

        // Queue-Größe begrenzen
        while (_auditLogQueue.Count > _maxLogEntries)
        {
            _auditLogQueue.TryDequeue(out _);
        }

        // Sofortiges Logging für kritische Events
        if (IsCriticalEvent(entry))
        {
            await FlushCriticalAuditEntry(entry);
        }
    }

    private static bool IsCriticalEvent(AuditLogEntry entry)
    {
        return entry.EventType == AuditEventTypes.AdminOperation ||
               entry.EventType == AuditEventTypes.PasswordOperation ||
               entry.EventType == AuditEventTypes.SecurityEvent ||
               (entry.EventType == AuditEventTypes.Authentication && !entry.Success);
    }

    private async Task FlushCriticalAuditEntry(AuditLogEntry entry)
    {
        try
        {
            // Kritische Audit-Einträge sofort in separates Log schreiben
            using var enricher = Serilog.Context.LogContext.PushProperty("CriticalAudit", true);
            using var correlationEnricher = Serilog.Context.LogContext.PushProperty("CorrelationId", entry.CorrelationId);

            Log.Warning(
                "CRITICAL AUDIT: {EventType} - {Operation} by {UserName} ({UserId}) at {Timestamp}",
                entry.EventType, entry.Operation, entry.UserName ?? entry.AdminUserName ?? "System",
                entry.UserId ?? entry.AdminUserId ?? "System", entry.Timestamp);

            await Task.CompletedTask;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error flushing critical audit entry");
        }
    }

    private void FlushAuditLogs(object? state)
    {
        try
        {
            var logCount = _auditLogQueue.Count;
            if (logCount > 0)
            {
                _logger.LogDebug("Flushing {LogCount} audit log entries", logCount);
                
                // In einer echten Implementierung würde man hier die Logs in eine Datenbank schreiben
                // Für diese Demo loggen wir nur die Anzahl
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error during audit log flush");
        }
    }

    private async Task PeriodicCleanupAsync()
    {
        while (true)
        {
            try
            {
                await Task.Delay(TimeSpan.FromHours(24)); // Täglich aufräumen
                await CleanupOldAuditLogsAsync();
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error during periodic audit log cleanup");
            }
        }
    }

    private static string? GetCorrelationId()
    {
        // Versuche Correlation ID aus dem aktuellen HTTP-Context zu holen
        // In einer echten Implementierung würde man hier den HttpContext verwenden
        return Activity.Current?.Id ?? Guid.NewGuid().ToString("N")[..8];
    }

    public void Dispose()
    {
        _flushTimer?.Dispose();
    }
}