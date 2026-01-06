using Microsoft.Extensions.Logging;
using Moq;
using Xunit;
using ZeiterfassungApi.Services.Implementations;
using ZeiterfassungApi.Services.Interfaces;

namespace ZeiterfassungApi.Tests.Services;

/// <summary>
/// Unit Tests für PerformanceMonitoringService
/// </summary>
public class PerformanceMonitoringServiceTests
{
    private readonly Mock<ILogger<PerformanceMonitoringService>> _mockLogger;
    private readonly PerformanceMonitoringService _performanceService;

    public PerformanceMonitoringServiceTests()
    {
        _mockLogger = new Mock<ILogger<PerformanceMonitoringService>>();
        _performanceService = new PerformanceMonitoringService(_mockLogger.Object);
    }

    [Fact]
    public void RecordApiResponseTime_ShouldRecordMetric_WhenValidDataProvided()
    {
        // Arrange
        var endpoint = "/api/auth/login";
        var method = "POST";
        var statusCode = 200;
        var elapsedMilliseconds = 150L;

        // Act
        _performanceService.RecordApiResponseTime(endpoint, method, statusCode, elapsedMilliseconds);

        // Assert - Verify no exceptions thrown and method completes
        Assert.True(true); // If we reach here, the method executed successfully
    }

    [Fact]
    public void RecordApiResponseTime_ShouldLogWarning_WhenResponseTimeIsSlow()
    {
        // Arrange
        var endpoint = "/api/timeentries";
        var method = "GET";
        var statusCode = 200;
        var elapsedMilliseconds = 3000L; // 3 seconds - should trigger slow response warning

        // Act
        _performanceService.RecordApiResponseTime(endpoint, method, statusCode, elapsedMilliseconds);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Warning,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Slow API Response")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public void RecordApiResponseTime_ShouldLogError_WhenStatusCodeIsServerError()
    {
        // Arrange
        var endpoint = "/api/users";
        var method = "POST";
        var statusCode = 500;
        var elapsedMilliseconds = 100L;

        // Act
        _performanceService.RecordApiResponseTime(endpoint, method, statusCode, elapsedMilliseconds);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Error,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("API Error Response")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public void RecordAuthenticationAttempt_ShouldRecordSuccessfulAttempt_WhenAuthenticationSucceeds()
    {
        // Arrange
        var endpoint = "/api/auth/login";
        var userId = "user-123";

        // Act
        _performanceService.RecordAuthenticationAttempt(endpoint, true, userId);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Information,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Authentication Success")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public void RecordAuthenticationAttempt_ShouldRecordFailedAttempt_WhenAuthenticationFails()
    {
        // Arrange
        var endpoint = "/api/auth/login";
        var userId = "user-123";

        // Act
        _performanceService.RecordAuthenticationAttempt(endpoint, false, userId);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Warning,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Authentication Failed")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public void RecordDatabaseQueryPerformance_ShouldRecordMetric_WhenQueryExecutes()
    {
        // Arrange
        var operation = "GetUserById";
        var elapsedMilliseconds = 50L;
        var success = true;

        // Act
        _performanceService.RecordDatabaseQueryPerformance(operation, elapsedMilliseconds, success);

        // Assert - Verify no exceptions thrown
        Assert.True(true);
    }

    [Fact]
    public void RecordDatabaseQueryPerformance_ShouldLogWarning_WhenQueryIsSlow()
    {
        // Arrange
        var operation = "GetAllTimeEntries";
        var elapsedMilliseconds = 1500L; // 1.5 seconds - should trigger slow query warning
        var success = true;

        // Act
        _performanceService.RecordDatabaseQueryPerformance(operation, elapsedMilliseconds, success);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Warning,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Slow Database Query")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public void RecordDatabaseQueryPerformance_ShouldLogError_WhenQueryFails()
    {
        // Arrange
        var operation = "CreateUser";
        var elapsedMilliseconds = 100L;
        var success = false;

        // Act
        _performanceService.RecordDatabaseQueryPerformance(operation, elapsedMilliseconds, success);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Error,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Database Query Failed")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public void RecordApplicationMetric_ShouldRecordMetric_WhenValidDataProvided()
    {
        // Arrange
        var metricName = "active_users";
        var value = 25.0;
        var tags = new Dictionary<string, string>
        {
            ["environment"] = "test",
            ["version"] = "1.0.0"
        };

        // Act
        _performanceService.RecordApplicationMetric(metricName, value, tags);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Debug,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Application Metric")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public async Task GetPerformanceStatisticsAsync_ShouldReturnStatistics_WhenCalled()
    {
        // Arrange
        // Record some test metrics first
        _performanceService.RecordApiResponseTime("/api/test", "GET", 200, 100);
        _performanceService.RecordAuthenticationAttempt("/api/auth/login", true, "user-123");
        _performanceService.RecordDatabaseQueryPerformance("TestQuery", 50, true);

        // Act
        var statistics = await _performanceService.GetPerformanceStatisticsAsync();

        // Assert
        Assert.NotNull(statistics);
        Assert.NotNull(statistics.ApiMetrics);
        Assert.NotNull(statistics.AuthMetrics);
        Assert.NotNull(statistics.DatabaseMetrics);
        Assert.NotNull(statistics.SystemMetrics);
        Assert.True(statistics.Timestamp <= DateTime.UtcNow);
    }

    [Fact]
    public async Task GetPerformanceStatisticsAsync_ShouldCalculateCorrectApiMetrics_WhenMultipleRequestsRecorded()
    {
        // Arrange
        _performanceService.RecordApiResponseTime("/api/test", "GET", 200, 100);
        _performanceService.RecordApiResponseTime("/api/test", "GET", 200, 200);
        _performanceService.RecordApiResponseTime("/api/test", "GET", 500, 150);

        // Act
        var statistics = await _performanceService.GetPerformanceStatisticsAsync();

        // Assert
        Assert.Equal(3, statistics.ApiMetrics.TotalRequests);
        Assert.Equal(1, statistics.ApiMetrics.ErrorCount);
        Assert.Equal(1.0/3.0, statistics.ApiMetrics.ErrorRate, 2);
        Assert.True(statistics.ApiMetrics.AverageResponseTime > 0);
    }

    [Fact]
    public async Task GetPerformanceStatisticsAsync_ShouldCalculateCorrectAuthMetrics_WhenMultipleAttemptsRecorded()
    {
        // Arrange
        _performanceService.RecordAuthenticationAttempt("/api/auth/login", true, "user-1");
        _performanceService.RecordAuthenticationAttempt("/api/auth/login", true, "user-2");
        _performanceService.RecordAuthenticationAttempt("/api/auth/login", false, "user-3");

        // Act
        var statistics = await _performanceService.GetPerformanceStatisticsAsync();

        // Assert
        Assert.Equal(3, statistics.AuthMetrics.TotalAttempts);
        Assert.Equal(2, statistics.AuthMetrics.SuccessfulAttempts);
        Assert.Equal(1, statistics.AuthMetrics.FailedAttempts);
        Assert.Equal(2.0/3.0, statistics.AuthMetrics.SuccessRate, 2);
    }

    [Fact]
    public async Task CheckErrorRateThresholdAsync_ShouldReturnFalse_WhenErrorRateIsBelowThreshold()
    {
        // Arrange
        var timeWindow = TimeSpan.FromMinutes(15);
        
        // Record mostly successful requests
        for (int i = 0; i < 100; i++)
        {
            _performanceService.RecordApiResponseTime("/api/test", "GET", 200, 100);
        }
        // Only 2 errors out of 102 requests = ~2% error rate (below 5% threshold)
        _performanceService.RecordApiResponseTime("/api/test", "GET", 500, 100);
        _performanceService.RecordApiResponseTime("/api/test", "GET", 400, 100);

        // Act
        var thresholdExceeded = await _performanceService.CheckErrorRateThresholdAsync(timeWindow);

        // Assert
        Assert.False(thresholdExceeded);
    }

    [Fact]
    public async Task CheckErrorRateThresholdAsync_ShouldReturnTrue_WhenErrorRateExceedsThreshold()
    {
        // Arrange
        var timeWindow = TimeSpan.FromMinutes(15);
        
        // Record high error rate (>5%)
        for (int i = 0; i < 10; i++)
        {
            _performanceService.RecordApiResponseTime("/api/test", "GET", 200, 100);
        }
        for (int i = 0; i < 2; i++)
        {
            _performanceService.RecordApiResponseTime("/api/test", "GET", 500, 100);
        }
        // 2 errors out of 12 requests = ~17% error rate (above 5% threshold)

        // Act
        var thresholdExceeded = await _performanceService.CheckErrorRateThresholdAsync(timeWindow);

        // Assert
        Assert.True(thresholdExceeded);
    }

    [Fact]
    public async Task CheckErrorRateThresholdAsync_ShouldLogWarning_WhenThresholdExceeded()
    {
        // Arrange
        var timeWindow = TimeSpan.FromMinutes(15);
        
        // Record high error rate
        _performanceService.RecordApiResponseTime("/api/test", "GET", 500, 100);
        _performanceService.RecordApiResponseTime("/api/test", "GET", 500, 100);

        // Act
        await _performanceService.CheckErrorRateThresholdAsync(timeWindow);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Warning,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Error Rate Threshold Exceeded")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Theory]
    [InlineData("/api/auth/login", "POST", 200, 100)]
    [InlineData("/api/timeentries", "GET", 200, 50)]
    [InlineData("/api/admin/users", "POST", 201, 200)]
    public void RecordApiResponseTime_ShouldHandleVariousEndpoints_WithoutErrors(
        string endpoint, string method, int statusCode, long elapsedMs)
    {
        // Act & Assert - Should not throw exceptions
        _performanceService.RecordApiResponseTime(endpoint, method, statusCode, elapsedMs);
        Assert.True(true);
    }

    [Fact]
    public void RecordApplicationMetric_ShouldHandleNullTags_WithoutErrors()
    {
        // Arrange
        var metricName = "test_metric";
        var value = 42.0;

        // Act & Assert - Should not throw exceptions
        _performanceService.RecordApplicationMetric(metricName, value, null);
        Assert.True(true);
    }
}
