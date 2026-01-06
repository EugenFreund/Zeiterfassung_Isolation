using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;
using ZeiterfassungApi.Services.Implementations;
using ZeiterfassungApi.Services.Interfaces;

namespace ZeiterfassungApi.Tests.Services;

/// <summary>
/// Unit Tests für AuditLoggingService
/// </summary>
public class AuditLoggingServiceTests
{
    private readonly Mock<ILogger<AuditLoggingService>> _mockLogger;
    private readonly Mock<IConfiguration> _mockConfiguration;
    private readonly AuditLoggingService _auditService;

    public AuditLoggingServiceTests()
    {
        _mockLogger = new Mock<ILogger<AuditLoggingService>>();
        _mockConfiguration = new Mock<IConfiguration>();

        // Standard-Konfiguration für Tests
        _mockConfiguration.Setup(c => c.GetValue<int>("AuditLogging:RetentionDays", 90)).Returns(90);
        _mockConfiguration.Setup(c => c.GetValue<int>("AuditLogging:MaxLogEntries", 10000)).Returns(10000);
        _mockConfiguration.Setup(c => c.GetValue<bool>("AuditLogging:EnableDetailedLogging", true)).Returns(true);

        _auditService = new AuditLoggingService(_mockLogger.Object, _mockConfiguration.Object);
    }

    [Fact]
    public async Task LogAdminOperationAsync_ShouldLogAdminOperation_WhenValidDataProvided()
    {
        // Arrange
        var operation = AuditOperations.UserCreated;
        var adminUserId = "admin-123";
        var adminUserName = "Admin User";
        var targetUserId = "user-456";
        var details = new { firstName = "John", lastName = "Doe" };

        // Act
        await _auditService.LogAdminOperationAsync(operation, adminUserId, adminUserName, details, targetUserId);

        // Assert
        var auditLogs = await _auditService.GetAuditLogsAsync();
        var logEntry = auditLogs.FirstOrDefault();

        Assert.NotNull(logEntry);
        Assert.Equal(AuditEventTypes.AdminOperation, logEntry.EventType);
        Assert.Equal(operation, logEntry.Operation);
        Assert.Equal(adminUserId, logEntry.AdminUserId);
        Assert.Equal(adminUserName, logEntry.AdminUserName);
        Assert.Equal(targetUserId, logEntry.TargetUserId);
        Assert.True(logEntry.Success);
        Assert.NotNull(logEntry.Details);
    }

    [Fact]
    public async Task LogAuthenticationEventAsync_ShouldLogSuccessfulAuthentication_WhenUserLoginSucceeds()
    {
        // Arrange
        var eventType = AuditOperations.Login;
        var userId = "user-123";
        var userName = "John Doe";
        var ipAddress = "192.168.1.1";
        var userAgent = "Mozilla/5.0";

        // Act
        await _auditService.LogAuthenticationEventAsync(eventType, userId, userName, true, ipAddress, userAgent);

        // Assert
        var auditLogs = await _auditService.GetAuditLogsAsync();
        var logEntry = auditLogs.FirstOrDefault();

        Assert.NotNull(logEntry);
        Assert.Equal(AuditEventTypes.Authentication, logEntry.EventType);
        Assert.Equal(eventType, logEntry.Operation);
        Assert.Equal(userId, logEntry.UserId);
        Assert.Equal(userName, logEntry.UserName);
        Assert.Equal(ipAddress, logEntry.IpAddress);
        Assert.Equal(userAgent, logEntry.UserAgent);
        Assert.True(logEntry.Success);
        Assert.Null(logEntry.FailureReason);
    }

    [Fact]
    public async Task LogAuthenticationEventAsync_ShouldLogFailedAuthentication_WhenUserLoginFails()
    {
        // Arrange
        var eventType = AuditOperations.LoginFailed;
        var userId = "user-123";
        var userName = "John Doe";
        var ipAddress = "192.168.1.1";
        var failureReason = "Invalid password";

        // Act
        await _auditService.LogAuthenticationEventAsync(eventType, userId, userName, false, ipAddress, failureReason: failureReason);

        // Assert
        var auditLogs = await _auditService.GetAuditLogsAsync();
        var logEntry = auditLogs.FirstOrDefault();

        Assert.NotNull(logEntry);
        Assert.Equal(AuditEventTypes.Authentication, logEntry.EventType);
        Assert.Equal(eventType, logEntry.Operation);
        Assert.Equal(userId, logEntry.UserId);
        Assert.Equal(userName, logEntry.UserName);
        Assert.Equal(ipAddress, logEntry.IpAddress);
        Assert.False(logEntry.Success);
        Assert.Equal(failureReason, logEntry.FailureReason);
    }

    [Fact]
    public async Task LogDataAccessAsync_ShouldLogDataAccess_WhenUserAccessesData()
    {
        // Arrange
        var operation = AuditOperations.DataRead;
        var userId = "user-123";
        var userName = "John Doe";
        var dataType = "TimeEntries";
        var recordId = "entry-456";
        var details = new { dateRange = "2024-01-01 to 2024-01-31" };

        // Act
        await _auditService.LogDataAccessAsync(operation, userId, userName, dataType, recordId, details);

        // Assert
        var auditLogs = await _auditService.GetAuditLogsAsync();
        var logEntry = auditLogs.FirstOrDefault();

        Assert.NotNull(logEntry);
        Assert.Equal(AuditEventTypes.DataAccess, logEntry.EventType);
        Assert.Equal(operation, logEntry.Operation);
        Assert.Equal(userId, logEntry.UserId);
        Assert.Equal(userName, logEntry.UserName);
        Assert.Equal(dataType, logEntry.DataType);
        Assert.Equal(recordId, logEntry.RecordId);
        Assert.True(logEntry.Success);
        Assert.NotNull(logEntry.Details);
    }

    [Fact]
    public async Task LogPasswordOperationAsync_ShouldLogPasswordOperation_WhenPasswordIsChanged()
    {
        // Arrange
        var operation = AuditOperations.PasswordSet;
        var userId = "user-123";
        var ipAddress = "192.168.1.1";

        // Act
        await _auditService.LogPasswordOperationAsync(operation, userId, ipAddress: ipAddress);

        // Assert
        var auditLogs = await _auditService.GetAuditLogsAsync();
        var logEntry = auditLogs.FirstOrDefault();

        Assert.NotNull(logEntry);
        Assert.Equal(AuditEventTypes.PasswordOperation, logEntry.EventType);
        Assert.Equal(operation, logEntry.Operation);
        Assert.Equal(userId, logEntry.UserId);
        Assert.Equal(ipAddress, logEntry.IpAddress);
        Assert.True(logEntry.Success);
    }

    [Fact]
    public async Task LogPasswordOperationAsync_ShouldLogAdminPasswordReset_WhenAdminResetsUserPassword()
    {
        // Arrange
        var operation = AuditOperations.PasswordReset;
        var userId = "user-123";
        var adminUserId = "admin-456";
        var ipAddress = "192.168.1.1";

        // Act
        await _auditService.LogPasswordOperationAsync(operation, userId, adminUserId, ipAddress);

        // Assert
        var auditLogs = await _auditService.GetAuditLogsAsync();
        var logEntry = auditLogs.FirstOrDefault();

        Assert.NotNull(logEntry);
        Assert.Equal(AuditEventTypes.PasswordOperation, logEntry.EventType);
        Assert.Equal(operation, logEntry.Operation);
        Assert.Equal(userId, logEntry.UserId);
        Assert.Equal(adminUserId, logEntry.AdminUserId);
        Assert.Equal(ipAddress, logEntry.IpAddress);
        Assert.True(logEntry.Success);
    }

    [Fact]
    public async Task LogSystemEventAsync_ShouldLogSystemEvent_WhenSystemEventOccurs()
    {
        // Arrange
        var eventType = AuditOperations.SystemStartup;
        var description = "Application started successfully";
        var details = new { version = "1.0.0", environment = "Production" };

        // Act
        await _auditService.LogSystemEventAsync(eventType, description, details);

        // Assert
        var auditLogs = await _auditService.GetAuditLogsAsync();
        var logEntry = auditLogs.FirstOrDefault();

        Assert.NotNull(logEntry);
        Assert.Equal(AuditEventTypes.SystemEvent, logEntry.EventType);
        Assert.Equal(eventType, logEntry.Operation);
        Assert.True(logEntry.Success);
        Assert.NotNull(logEntry.Details);
    }

    [Fact]
    public async Task GetAuditLogsAsync_ShouldReturnFilteredLogs_WhenFiltersApplied()
    {
        // Arrange
        var userId1 = "user-123";
        var userId2 = "user-456";
        var operation1 = AuditOperations.Login;
        var operation2 = AuditOperations.DataRead;

        // Mehrere Audit-Einträge erstellen
        await _auditService.LogAuthenticationEventAsync(operation1, userId1, "User 1", true);
        await _auditService.LogAuthenticationEventAsync(operation1, userId2, "User 2", true);
        await _auditService.LogDataAccessAsync(operation2, userId1, "User 1", "TimeEntries");

        // Act - Filter nach userId1
        var filteredLogs = await _auditService.GetAuditLogsAsync(userId: userId1);

        // Assert
        Assert.Equal(2, filteredLogs.Count()); // Login und DataRead für userId1
        Assert.All(filteredLogs, log => Assert.Equal(userId1, log.UserId));
    }

    [Fact]
    public async Task GetAuditLogsAsync_ShouldReturnLogsInDateRange_WhenDateFiltersApplied()
    {
        // Arrange
        var fromDate = DateTime.UtcNow.AddDays(-1);
        var toDate = DateTime.UtcNow.AddHours(1);

        await _auditService.LogSystemEventAsync("TestEvent", "Test event");

        // Act
        var logsInRange = await _auditService.GetAuditLogsAsync(fromDate, toDate);
        var logsOutOfRange = await _auditService.GetAuditLogsAsync(DateTime.UtcNow.AddDays(-10), DateTime.UtcNow.AddDays(-5));

        // Assert
        Assert.NotEmpty(logsInRange);
        Assert.Empty(logsOutOfRange);
    }

    [Fact]
    public async Task GetAuditLogsAsync_ShouldLimitResults_WhenMaxResultsSpecified()
    {
        // Arrange
        var maxResults = 2;

        // Mehrere Einträge erstellen
        for (int i = 0; i < 5; i++)
        {
            await _auditService.LogSystemEventAsync($"Event{i}", $"Test event {i}");
        }

        // Act
        var limitedLogs = await _auditService.GetAuditLogsAsync(maxResults: maxResults);

        // Assert
        Assert.Equal(maxResults, limitedLogs.Count());
    }

    [Theory]
    [InlineData(AuditOperations.Login, true)]
    [InlineData(AuditOperations.LoginFailed, false)]
    [InlineData(AuditOperations.UserVerification, true)]
    public async Task LogAuthenticationEventAsync_ShouldSetCorrectSuccessFlag_BasedOnEventType(string eventType, bool expectedSuccess)
    {
        // Arrange & Act
        await _auditService.LogAuthenticationEventAsync(eventType, "user-123", "Test User", expectedSuccess);

        // Assert
        var auditLogs = await _auditService.GetAuditLogsAsync();
        var logEntry = auditLogs.FirstOrDefault();

        Assert.NotNull(logEntry);
        Assert.Equal(expectedSuccess, logEntry.Success);
    }

    [Fact]
    public async Task CleanupOldAuditLogsAsync_ShouldCompleteSuccessfully()
    {
        // Arrange
        await _auditService.LogSystemEventAsync("TestEvent", "Test event for cleanup");

        // Act & Assert - Should not throw
        await _auditService.CleanupOldAuditLogsAsync();

        // Verify cleanup was logged
        var auditLogs = await _auditService.GetAuditLogsAsync();
        Assert.Contains(auditLogs, log => log.Operation.Contains("cleanup", StringComparison.OrdinalIgnoreCase));
    }
}
