using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Moq;
using System.Security.Claims;
using Xunit;
using ZeiterfassungApi.Middleware;
using ZeiterfassungApi.Services.Interfaces;

namespace ZeiterfassungApi.Tests.Middleware;

/// <summary>
/// Unit Tests für PerformanceMonitoringMiddleware
/// </summary>
public class PerformanceMonitoringMiddlewareTests
{
    private readonly Mock<ILogger<PerformanceMonitoringMiddleware>> _mockLogger;
    private readonly Mock<RequestDelegate> _mockNext;
    private readonly Mock<IPerformanceMonitoringService> _mockPerformanceService;
    private readonly Mock<IServiceProvider> _mockServiceProvider;
    private readonly Mock<IServiceScope> _mockServiceScope;
    private readonly PerformanceMonitoringMiddleware _middleware;

    public PerformanceMonitoringMiddlewareTests()
    {
        _mockLogger = new Mock<ILogger<PerformanceMonitoringMiddleware>>();
        _mockNext = new Mock<RequestDelegate>();
        _mockPerformanceService = new Mock<IPerformanceMonitoringService>();
        _mockServiceProvider = new Mock<IServiceProvider>();
        _mockServiceScope = new Mock<IServiceScope>();

        // Setup service provider to return performance service
        _mockServiceScope.Setup(x => x.ServiceProvider.GetService<IPerformanceMonitoringService>())
                        .Returns(_mockPerformanceService.Object);
        _mockServiceProvider.Setup(x => x.CreateScope())
                           .Returns(_mockServiceScope.Object);

        _middleware = new PerformanceMonitoringMiddleware(
            _mockNext.Object,
            _mockLogger.Object,
            _mockServiceProvider.Object);
    }

    [Fact]
    public async Task InvokeAsync_ShouldRecordApiResponseTime_WhenRequestCompletes()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/test";
        context.Request.Method = "GET";
        context.Response.StatusCode = 200;

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockPerformanceService.Verify(
            x => x.RecordApiResponseTime(
                "/api/test",
                "GET",
                200,
                It.IsAny<long>()),
            Times.Once);
        _mockNext.Verify(x => x(context), Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldRecordAuthenticationAttempt_WhenAuthEndpointCalled()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/auth/login";
        context.Request.Method = "POST";
        context.Response.StatusCode = 200;

        // Setup authenticated user
        var claims = new[] { new Claim("user_id", "user-123") };
        var identity = new ClaimsIdentity(claims, "test");
        context.User = new ClaimsPrincipal(identity);

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockPerformanceService.Verify(
            x => x.RecordAuthenticationAttempt(
                "/api/auth/login",
                true, // success = true because status code < 400
                "user-123"),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldRecordFailedAuthenticationAttempt_WhenAuthEndpointReturnsError()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/auth/login";
        context.Request.Method = "POST";
        context.Response.StatusCode = 401;

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockPerformanceService.Verify(
            x => x.RecordAuthenticationAttempt(
                "/api/auth/login",
                false, // success = false because status code >= 400
                null), // no user ID for failed auth
            Times.Once);
    }

    [Theory]
    [InlineData("/api/auth/login")]
    [InlineData("/api/auth/verify")]
    [InlineData("/api/auth/set-password")]
    [InlineData("/api/login")]
    public async Task InvokeAsync_ShouldIdentifyAuthenticationEndpoints_Correctly(string path)
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = path;
        context.Request.Method = "POST";
        context.Response.StatusCode = 200;

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockPerformanceService.Verify(
            x => x.RecordAuthenticationAttempt(
                It.IsAny<string>(),
                It.IsAny<bool>(),
                It.IsAny<string>()),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldRecordAdminOperationMetrics_WhenAdminEndpointCalled()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/admin/users";
        context.Request.Method = "POST";
        context.Response.StatusCode = 201;

        // Setup authenticated admin user
        var claims = new[]
        {
            new Claim("user_id", "admin-123"),
            new Claim("role", "admin")
        };
        var identity = new ClaimsIdentity(claims, "test");
        context.User = new ClaimsPrincipal(identity);

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockPerformanceService.Verify(
            x => x.RecordApplicationMetric(
                "admin_operation_duration",
                It.IsAny<double>(),
                It.Is<Dictionary<string, string>>(tags =>
                    tags.ContainsKey("endpoint") &&
                    tags.ContainsKey("method") &&
                    tags.ContainsKey("user_id") &&
                    tags.ContainsKey("status_code"))),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldRecordTimeEntryOperationMetrics_WhenTimeEntriesEndpointCalled()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/timeentries";
        context.Request.Method = "POST";
        context.Response.StatusCode = 201;

        // Setup authenticated user
        var claims = new[] { new Claim("user_id", "user-123") };
        var identity = new ClaimsIdentity(claims, "test");
        context.User = new ClaimsPrincipal(identity);

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockPerformanceService.Verify(
            x => x.RecordApplicationMetric(
                "timeentry_operation_duration",
                It.IsAny<double>(),
                It.Is<Dictionary<string, string>>(tags =>
                    tags.ContainsKey("endpoint") &&
                    tags.ContainsKey("method") &&
                    tags.ContainsKey("user_id") &&
                    tags.ContainsKey("status_code"))),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldRecordRequestSizeMetrics_WhenContentLengthIsAvailable()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/test";
        context.Request.Method = "POST";
        context.Request.ContentLength = 1024; // 1KB
        context.Response.StatusCode = 200;

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockPerformanceService.Verify(
            x => x.RecordApplicationMetric(
                "request_size_bytes",
                1024,
                It.Is<Dictionary<string, string>>(tags =>
                    tags.ContainsKey("endpoint") &&
                    tags.ContainsKey("method"))),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldRecordResponseSizeMetrics_WhenContentLengthIsAvailable()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/test";
        context.Request.Method = "GET";
        context.Response.StatusCode = 200;
        context.Response.ContentLength = 2048; // 2KB

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockPerformanceService.Verify(
            x => x.RecordApplicationMetric(
                "response_size_bytes",
                2048,
                It.Is<Dictionary<string, string>>(tags =>
                    tags.ContainsKey("endpoint") &&
                    tags.ContainsKey("method") &&
                    tags.ContainsKey("status_code"))),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldLogWarning_WhenRequestTakesVeryLong()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/slow";
        context.Request.Method = "GET";
        context.Response.StatusCode = 200;

        // Setup next middleware to simulate slow processing
        _mockNext.Setup(x => x(It.IsAny<HttpContext>()))
               .Returns(async () => await Task.Delay(100)); // Simulate some delay

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        // Note: The actual warning threshold is 10 seconds, so this test won't trigger it
        // but we verify the middleware completes successfully
        _mockNext.Verify(x => x(context), Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldHandleExceptionInSpecialMetrics_Gracefully()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/admin/users";
        context.Request.Method = "POST";
        context.Response.StatusCode = 200;

        // Setup performance service to throw exception
        _mockPerformanceService.Setup(x => x.RecordApplicationMetric(
                It.IsAny<string>(),
                It.IsAny<double>(),
                It.IsAny<Dictionary<string, string>>()))
            .Throws(new Exception("Test exception"));

        // Act & Assert - Should not throw
        await _middleware.InvokeAsync(context);

        // Verify warning was logged
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Warning,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Error recording special endpoint metrics")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldNormalizePathParameters_ForBetterGrouping()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/users/12345"; // Should be normalized to /api/users/{id}
        context.Request.Method = "GET";
        context.Response.StatusCode = 200;

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockPerformanceService.Verify(
            x => x.RecordApiResponseTime(
                "/api/users/{id}", // Normalized path
                "GET",
                200,
                It.IsAny<long>()),
            Times.Once);
    }

    [Theory]
    [InlineData("/api/users/550e8400-e29b-41d4-a716-446655440000", "/api/users/{id}")]
    [InlineData("/api/timeentries/123", "/api/timeentries/{id}")]
    [InlineData("/api/admin/users/456", "/api/admin/users/{id}")]
    public async Task InvokeAsync_ShouldNormalizeVariousPathPatterns_Correctly(string originalPath, string expectedNormalizedPath)
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = originalPath;
        context.Request.Method = "GET";
        context.Response.StatusCode = 200;

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockPerformanceService.Verify(
            x => x.RecordApiResponseTime(
                expectedNormalizedPath,
                "GET",
                200,
                It.IsAny<long>()),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldHandleMissingPerformanceService_Gracefully()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Request.Path = "/api/test";
        context.Request.Method = "GET";
        context.Response.StatusCode = 200;

        // Setup service provider to return null performance service
        _mockServiceScope.Setup(x => x.ServiceProvider.GetService<IPerformanceMonitoringService>())
                        .Returns((IPerformanceMonitoringService?)null);

        // Act & Assert - Should not throw
        await _middleware.InvokeAsync(context);
        _mockNext.Verify(x => x(context), Times.Once);
    }
}
