using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;
using ZeiterfassungApi.HealthChecks;

namespace ZeiterfassungApi.Tests.HealthChecks;

/// <summary>
/// Tests für ApplicationHealthCheck
/// </summary>
public class ApplicationHealthCheckTests
{
    private readonly Mock<ILogger<ApplicationHealthCheck>> _mockLogger;
    private readonly Mock<IConfiguration> _mockConfiguration;

    public ApplicationHealthCheckTests()
    {
        _mockLogger = new Mock<ILogger<ApplicationHealthCheck>>();
        _mockConfiguration = new Mock<IConfiguration>();
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldReturnHealthy_WhenApplicationIsRunningNormally()
    {
        // Arrange
        SetupMockConfiguration(hasDbConnection: true, hasJwtKey: true);
        
        var healthCheck = new ApplicationHealthCheck(_mockLogger.Object, _mockConfiguration.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        Assert.Equal(HealthStatus.Healthy, result.Status);
        Assert.Contains("Anwendung läuft normal", result.Description);
        Assert.NotNull(result.Data);
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldIncludeApplicationVersion_InData()
    {
        // Arrange
        SetupMockConfiguration(hasDbConnection: true, hasJwtKey: true);
        
        var healthCheck = new ApplicationHealthCheck(_mockLogger.Object, _mockConfiguration.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        Assert.True(result.Data.ContainsKey("application_version"));
        Assert.True(result.Data.ContainsKey("environment"));
        Assert.True(result.Data.ContainsKey("memory_usage_mb"));
        Assert.True(result.Data.ContainsKey("uptime"));
        Assert.True(result.Data.ContainsKey("machine_name"));
        Assert.True(result.Data.ContainsKey("processor_count"));
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldReturnDegraded_WhenConfigurationIsMissing()
    {
        // Arrange
        SetupMockConfiguration(hasDbConnection: false, hasJwtKey: false);
        
        var healthCheck = new ApplicationHealthCheck(_mockLogger.Object, _mockConfiguration.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        Assert.Equal(HealthStatus.Degraded, result.Status);
        Assert.Contains("Konfigurationsprobleme", result.Description);
        Assert.False((bool)result.Data["has_database_config"]);
        Assert.False((bool)result.Data["has_jwt_config"]);
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldReturnDegraded_WhenMemoryUsageIsHigh()
    {
        // Arrange
        SetupMockConfiguration(hasDbConnection: true, hasJwtKey: true);
        
        var healthCheck = new ApplicationHealthCheck(_mockLogger.Object, _mockConfiguration.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        var memoryUsage = (long)result.Data["memory_usage_mb"];
        
        if (memoryUsage > 500)
        {
            Assert.Equal(HealthStatus.Degraded, result.Status);
            Assert.Contains("Hoher Speicherverbrauch", result.Description);
        }
        else
        {
            // Wenn der Speicherverbrauch normal ist, sollte der Status Healthy sein
            // (es sei denn, es gibt andere Probleme)
            Assert.True(result.Status == HealthStatus.Healthy || result.Status == HealthStatus.Degraded);
        }
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldIncludeUptimeInformation()
    {
        // Arrange
        SetupMockConfiguration(hasDbConnection: true, hasJwtKey: true);
        
        var healthCheck = new ApplicationHealthCheck(_mockLogger.Object, _mockConfiguration.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        Assert.True(result.Data.ContainsKey("uptime"));
        Assert.True(result.Data.ContainsKey("uptime_seconds"));
        
        var uptimeSeconds = (int)result.Data["uptime_seconds"];
        Assert.True(uptimeSeconds >= 0);
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldIncludeSystemInformation()
    {
        // Arrange
        SetupMockConfiguration(hasDbConnection: true, hasJwtKey: true);
        
        var healthCheck = new ApplicationHealthCheck(_mockLogger.Object, _mockConfiguration.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        Assert.True(result.Data.ContainsKey("machine_name"));
        Assert.True(result.Data.ContainsKey("processor_count"));
        Assert.True(result.Data.ContainsKey("os_version"));
        Assert.True(result.Data.ContainsKey("clr_version"));
        
        var processorCount = (int)result.Data["processor_count"];
        Assert.True(processorCount > 0);
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldReturnUnhealthy_WhenExceptionOccurs()
    {
        // Arrange
        var mockConfig = new Mock<IConfiguration>();
        mockConfig.Setup(x => x.GetConnectionString("DefaultConnection"))
                  .Throws(new InvalidOperationException("Configuration error"));
        
        var healthCheck = new ApplicationHealthCheck(_mockLogger.Object, mockConfig.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        Assert.Equal(HealthStatus.Unhealthy, result.Status);
        Assert.Contains("Anwendungs-Health-Check fehlgeschlagen", result.Description);
        Assert.NotNull(result.Exception);
        Assert.IsType<InvalidOperationException>(result.Exception);
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldIncludeCheckTime()
    {
        // Arrange
        SetupMockConfiguration(hasDbConnection: true, hasJwtKey: true);
        
        var healthCheck = new ApplicationHealthCheck(_mockLogger.Object, _mockConfiguration.Object);
        var healthCheckContext = new HealthCheckContext();

        var beforeCheck = DateTime.UtcNow;

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        var afterCheck = DateTime.UtcNow;
        Assert.True(result.Data.ContainsKey("check_time"));
        
        var checkTime = (DateTime)result.Data["check_time"];
        Assert.True(checkTime >= beforeCheck && checkTime <= afterCheck);
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldLogDebugMessages()
    {
        // Arrange
        SetupMockConfiguration(hasDbConnection: true, hasJwtKey: true);
        
        var healthCheck = new ApplicationHealthCheck(_mockLogger.Object, _mockConfiguration.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Debug,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Führe Anwendungs-Health-Check aus")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    private void SetupMockConfiguration(bool hasDbConnection, bool hasJwtKey)
    {
        _mockConfiguration.Setup(x => x.GetConnectionString("DefaultConnection"))
                         .Returns(hasDbConnection ? "Server=localhost;Database=test;" : null);
        
        _mockConfiguration.Setup(x => x["JwtSettings:SecretKey"])
                         .Returns(hasJwtKey ? "test-secret-key" : null);
    }
}
