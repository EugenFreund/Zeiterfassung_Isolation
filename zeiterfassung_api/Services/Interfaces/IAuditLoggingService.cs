namespace ZeiterfassungApi.Services.Interfaces;

/// <summary>
/// Service für Audit-Logging und Compliance-Protokollierung
/// </summary>
public interface IAuditLoggingService
{
    /// <summary>
    /// Protokolliert Admin-Operationen
    /// </summary>
    Task LogAdminOperationAsync(string operation, string adminUserId, string adminUserName, object? details = null, string? targetUserId = null);

    /// <summary>
    /// Protokolliert Benutzerauthentifizierung
    /// </summary>
    Task LogAuthenticationEventAsync(string eventType, string? userId, string? userName, bool success, string? ipAddress = null, string? userAgent = null, string? failureReason = null);

    /// <summary>
    /// Protokolliert Datenzugriff
    /// </summary>
    Task LogDataAccessAsync(string operation, string userId, string userName, string dataType, string? recordId = null, object? details = null);

    /// <summary>
    /// Protokolliert Passwort-Operationen
    /// </summary>
    Task LogPasswordOperationAsync(string operation, string userId, string? adminUserId = null, string? ipAddress = null);

    /// <summary>
    /// Protokolliert Systemereignisse
    /// </summary>
    Task LogSystemEventAsync(string eventType, string description, object? details = null);

    /// <summary>
    /// Ruft Audit-Logs für einen bestimmten Zeitraum ab
    /// </summary>
    Task<IEnumerable<AuditLogEntry>> GetAuditLogsAsync(DateTime? fromDate = null, DateTime? toDate = null, string? userId = null, string? operation = null, int maxResults = 1000);

    /// <summary>
    /// Bereinigt alte Audit-Logs basierend auf Aufbewahrungsrichtlinien
    /// </summary>
    Task CleanupOldAuditLogsAsync();
}

/// <summary>
/// Audit-Log-Eintrag
/// </summary>
public class AuditLogEntry
{
    public string Id { get; set; } = Guid.NewGuid().ToString();
    public DateTime Timestamp { get; set; } = DateTime.UtcNow;
    public string EventType { get; set; } = string.Empty;
    public string Operation { get; set; } = string.Empty;
    public string? UserId { get; set; }
    public string? UserName { get; set; }
    public string? AdminUserId { get; set; }
    public string? AdminUserName { get; set; }
    public string? TargetUserId { get; set; }
    public string? IpAddress { get; set; }
    public string? UserAgent { get; set; }
    public bool Success { get; set; }
    public string? FailureReason { get; set; }
    public string? DataType { get; set; }
    public string? RecordId { get; set; }
    public string? Details { get; set; }
    public string? CorrelationId { get; set; }
}

/// <summary>
/// Audit-Event-Typen
/// </summary>
public static class AuditEventTypes
{
    public const string Authentication = "Authentication";
    public const string Authorization = "Authorization";
    public const string DataAccess = "DataAccess";
    public const string DataModification = "DataModification";
    public const string AdminOperation = "AdminOperation";
    public const string PasswordOperation = "PasswordOperation";
    public const string SystemEvent = "SystemEvent";
    public const string SecurityEvent = "SecurityEvent";
}

/// <summary>
/// Audit-Operationen
/// </summary>
public static class AuditOperations
{
    // Authentifizierung
    public const string Login = "Login";
    public const string LoginFailed = "LoginFailed";
    public const string Logout = "Logout";
    public const string PasswordSet = "PasswordSet";
    public const string PasswordReset = "PasswordReset";
    public const string UserVerification = "UserVerification";

    // Admin-Operationen
    public const string UserCreated = "UserCreated";
    public const string UserDeleted = "UserDeleted";
    public const string UserModified = "UserModified";
    public const string PasswordResetByAdmin = "PasswordResetByAdmin";
    public const string RoleChanged = "RoleChanged";

    // Datenzugriff
    public const string DataRead = "DataRead";
    public const string DataCreated = "DataCreated";
    public const string DataUpdated = "DataUpdated";
    public const string DataDeleted = "DataDeleted";

    // System
    public const string SystemStartup = "SystemStartup";
    public const string SystemShutdown = "SystemShutdown";
    public const string SystemEvent = "SystemEvent";
    public const string ConfigurationChanged = "ConfigurationChanged";
}