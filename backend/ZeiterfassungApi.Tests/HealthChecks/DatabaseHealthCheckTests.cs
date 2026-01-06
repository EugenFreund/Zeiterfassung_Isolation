using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.HealthChecks;

namespace ZeiterfassungApi.Tests.HealthChecks;

/// <summary>
/// Tests für DatabaseHealthCheck
/// </summary>
public class DatabaseHealthCheckTests
{
    private readonly Mock<ILogger<DatabaseHealthCheck>> _mockLogger;

    public DatabaseHealthCheckTests()
    {
        _mockLogger = new Mock<ILogger<DatabaseHealthCheck>>();
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldReturnHealthy_WhenDatabaseIsAvailable()
    {
        // Arrange
        var options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;

        using var context = new ZeiterfassungDbContext(options);
        var healthCheck = new DatabaseHealthCheck(context, _mockLogger.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        Assert.Equal(HealthStatus.Healthy, result.Status);
        Assert.Contains("Datenbank ist verfügbar", result.Description);
        Assert.NotNull(result.Data);
        Assert.True(result.Data.ContainsKey("database_connection"));
        Assert.Equal("OK", result.Data["database_connection"]);
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldReturnUnhealthy_WhenDatabaseThrowsException()
    {
        // Arrange
        var mockContext = new Mock<ZeiterfassungDbContext>();
        mockContext.Setup(x => x.Database.CanConnectAsync(It.IsAny<CancellationToken>()))
                   .ThrowsAsync(new InvalidOperationException("Database connection failed"));

        var healthCheck = new DatabaseHealthCheck(mockContext.Object, _mockLogger.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        Assert.Equal(HealthStatus.Unhealthy, result.Status);
        Assert.Contains("Datenbank-Health-Check fehlgeschlagen", result.Description);
        Assert.NotNull(result.Exception);
        Assert.IsType<InvalidOperationException>(result.Exception);
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldIncludeUserAndTimeEntryCount_WhenDatabaseIsHealthy()
    {
        // Arrange
        var options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;

        using var context = new ZeiterfassungDbContext(options);
        
        // Füge Testdaten hinzu
        context.Users.Add(new ZeiterfassungApi.Models.User 
        { 
            Id = Guid.NewGuid().ToString(),
            FirstName = "Test", 
            LastName = "User",
            PasswordHash = "hash"
        });
        await context.SaveChangesAsync();

        var healthCheck = new DatabaseHealthCheck(context, _mockLogger.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        var result = await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        Assert.Equal(HealthStatus.Healthy, result.Status);
        Assert.True(result.Data.ContainsKey("user_count"));
        Assert.True(result.Data.ContainsKey("time_entry_count"));
        Assert.Equal(1, result.Data["user_count"]);
        Assert.Equal(0, result.Data["time_entry_count"]);
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldLogDebugMessages_WhenExecuted()
    {
        // Arrange
        var options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;

        using var context = new ZeiterfassungDbContext(options);
        var healthCheck = new DatabaseHealthCheck(context, _mockLogger.Object);
        var healthCheckContext = new HealthCheckContext();

        // Act
        await healthCheck.CheckHealthAsync(healthCheckContext);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Debug,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Führe Datenbank-Health-Check aus")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public async Task CheckHealthAsync_ShouldIncludeCheckTime_InData()
    {
        // Arrange
        var options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;

        using var context = new ZeiterfassungDbContext(options);
        var healthCheck = new DatabaseHealthCheck(context, _mockLogger.Object);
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
}
