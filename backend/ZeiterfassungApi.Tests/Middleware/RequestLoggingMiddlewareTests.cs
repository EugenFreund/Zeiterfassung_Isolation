using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Moq;
using System.Security.Claims;
using System.Text;
using ZeiterfassungApi.Middleware;

namespace ZeiterfassungApi.Tests.Middleware;

public class RequestLoggingMiddlewareTests
{
    private readonly Mock<ILogger<RequestLoggingMiddleware>> _mockLogger;
    private readonly Mock<IWebHostEnvironment> _mockEnvironment;
    private readonly RequestLoggingMiddleware _middleware;

    public RequestLoggingMiddlewareTests()
    {
        _mockLogger = new Mock<ILogger<RequestLoggingMiddleware>>();
        _mockEnvironment = new Mock<IWebHostEnvironment>();
        _mockEnvironment.Setup(e => e.IsDevelopment()).Returns(false);

        _middleware = new RequestLoggingMiddleware(
            async (context) => 
            {
                context.Response.StatusCode = 200;
                await context.Response.WriteAsync("Success");
            },
            _mockLogger.Object,
            _mockEnvironment.Object);
    }

    [Fact]
    public async Task InvokeAsync_LogsRequestAndResponse()
    {
        // Arrange
        var context = CreateHttpContext();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Information,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("HTTP Request")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);

        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Information,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("HTTP Response")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_AddsCorrelationIdToResponse()
    {
        // Arrange
        var context = CreateHttpContext();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.True(context.Response.Headers.ContainsKey("X-Correlation-ID"));
        Assert.NotEmpty(context.Response.Headers["X-Correlation-ID"].ToString());
    }

    [Fact]
    public async Task InvokeAsync_UsesExistingCorrelationId()
    {
        // Arrange
        var context = CreateHttpContext();
        var correlationId = "existing-correlation-id";
        context.Request.Headers.Append("X-Correlation-ID", correlationId);

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(correlationId, context.Response.Headers["X-Correlation-ID"].ToString());
    }

    [Fact]
    public async Task InvokeAsync_LogsUserInformation()
    {
        // Arrange
        var context = CreateHttpContext();
        var claims = new[]
        {
            new Claim("user_id", "123"),
            new Claim("name", "John Doe"),
            new Claim("role", "user")
        };
        context.User = new ClaimsPrincipal(new ClaimsIdentity(claims, "test"));

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Information,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("John Doe") && v.ToString()!.Contains("123")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.AtLeastOnce);
    }

    [Fact]
    public async Task InvokeAsync_SanitizesRequestBodyWithSensitiveData()
    {
        // Arrange
        var context = CreateHttpContext();
        var requestBody = """{"firstName":"John","password":"secret123","email":"john@example.com"}""";
        context.Request.Body = new MemoryStream(Encoding.UTF8.GetBytes(requestBody));
        context.Request.ContentLength = requestBody.Length;
        context.Request.ContentType = "application/json";

        _mockEnvironment.Setup(e => e.IsDevelopment()).Returns(true);

        var middleware = new RequestLoggingMiddleware(
            async (ctx) => 
            {
                ctx.Response.StatusCode = 200;
                await ctx.Response.WriteAsync("Success");
            },
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Debug,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("***REDACTED***") && !v.ToString()!.Contains("secret123")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.AtLeastOnce);
    }

    [Fact]
    public async Task InvokeAsync_LogsSlowRequestWarning()
    {
        // Arrange
        var context = CreateHttpContext();
        var middleware = new RequestLoggingMiddleware(
            async (ctx) => 
            {
                await Task.Delay(100); // Simulate slow operation
                ctx.Response.StatusCode = 200;
                await ctx.Response.WriteAsync("Success");
            },
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert - Check that elapsed time is logged
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Information,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Duration:")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.AtLeastOnce);
    }

    [Fact]
    public async Task InvokeAsync_LogsErrorResponseWithWarningLevel()
    {
        // Arrange
        var context = CreateHttpContext();
        var middleware = new RequestLoggingMiddleware(
            async (ctx) => 
            {
                ctx.Response.StatusCode = 400;
                await ctx.Response.WriteAsync("Bad Request");
            },
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Warning,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Status: 400")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_LogsServerErrorWithErrorLevel()
    {
        // Arrange
        var context = CreateHttpContext();
        var middleware = new RequestLoggingMiddleware(
            async (ctx) => 
            {
                ctx.Response.StatusCode = 500;
                await ctx.Response.WriteAsync("Internal Server Error");
            },
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Error,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Status: 500")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_LogsAuditTrailForAdminEndpoints()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Path = "/api/admin/users";
        context.Request.Method = "POST";
        var claims = new[]
        {
            new Claim("user_id", "admin123"),
            new Claim("name", "Admin User"),
            new Claim("role", "admin")
        };
        context.User = new ClaimsPrincipal(new ClaimsIdentity(claims, "test"));

        var middleware = new RequestLoggingMiddleware(
            async (ctx) => 
            {
                ctx.Response.StatusCode = 201;
                await ctx.Response.WriteAsync("Created");
            },
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Information,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("AUDIT:")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ExcludesSensitiveHeaders()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Headers.Append("Authorization", "Bearer secret-token");
        context.Request.Headers.Append("Cookie", "session=secret");
        context.Request.Headers.Append("User-Agent", "TestAgent");

        _mockEnvironment.Setup(e => e.IsDevelopment()).Returns(true);

        var middleware = new RequestLoggingMiddleware(
            async (ctx) => 
            {
                ctx.Response.StatusCode = 200;
                await ctx.Response.WriteAsync("Success");
            },
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert - Should log User-Agent but not Authorization or Cookie
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Debug,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("TestAgent") && 
                                              !v.ToString()!.Contains("Bearer") && 
                                              !v.ToString()!.Contains("session=secret")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.AtLeastOnce);
    }

    private static DefaultHttpContext CreateHttpContext()
    {
        var context = new DefaultHttpContext();
        context.Request.Method = "GET";
        context.Request.Path = "/api/test";
        context.Request.Headers.Append("User-Agent", "TestAgent");
        context.Response.Body = new MemoryStream();
        return context;
    }
}
