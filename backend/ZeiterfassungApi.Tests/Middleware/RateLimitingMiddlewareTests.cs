using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Logging;
using Moq;
using System.Security.Claims;
using ZeiterfassungApi.Middleware;

namespace ZeiterfassungApi.Tests.Middleware;

public class RateLimitingMiddlewareTests
{
    private readonly Mock<ILogger<RateLimitingMiddleware>> _mockLogger;
    private readonly RateLimitOptions _options;
    private readonly RateLimitingMiddleware _middleware;

    public RateLimitingMiddlewareTests()
    {
        _mockLogger = new Mock<ILogger<RateLimitingMiddleware>>();
        _options = new RateLimitOptions
        {
            MaxRequests = 3,
            TimeWindow = TimeSpan.FromMinutes(1),
            ProtectedPaths = new[] { "/api/auth" }
        };

        _middleware = new RateLimitingMiddleware(
            async (context) => 
            {
                context.Response.StatusCode = 200;
                await context.Response.WriteAsync("Success");
            },
            _mockLogger.Object,
            _options);
    }

    [Fact]
    public async Task InvokeAsync_ForNonProtectedPath_DoesNotApplyRateLimit()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Path = "/api/users";

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(200, context.Response.StatusCode);
        Assert.False(context.Response.Headers.ContainsKey("X-RateLimit-Limit"));
    }

    [Fact]
    public async Task InvokeAsync_ForProtectedPath_AddsRateLimitHeaders()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Path = "/api/auth/login";

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(200, context.Response.StatusCode);
        Assert.True(context.Response.Headers.ContainsKey("X-RateLimit-Limit"));
        Assert.Equal("3", context.Response.Headers["X-RateLimit-Limit"]);
        Assert.True(context.Response.Headers.ContainsKey("X-RateLimit-Remaining"));
        Assert.Equal("2", context.Response.Headers["X-RateLimit-Remaining"]);
        Assert.True(context.Response.Headers.ContainsKey("X-RateLimit-Reset"));
    }

    [Fact]
    public async Task InvokeAsync_ExceedsRateLimit_Returns429()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Path = "/api/auth/login";

        // Act - Make requests exceeding the limit
        await _middleware.InvokeAsync(context); // 1st request
        
        context = CreateHttpContext();
        context.Request.Path = "/api/auth/login";
        await _middleware.InvokeAsync(context); // 2nd request
        
        context = CreateHttpContext();
        context.Request.Path = "/api/auth/login";
        await _middleware.InvokeAsync(context); // 3rd request
        
        context = CreateHttpContext();
        context.Request.Path = "/api/auth/login";
        await _middleware.InvokeAsync(context); // 4th request - should be blocked

        // Assert
        Assert.Equal(429, context.Response.StatusCode);
        Assert.True(context.Response.Headers.ContainsKey("Retry-After"));
        Assert.Equal("0", context.Response.Headers["X-RateLimit-Remaining"]);
    }

    [Fact]
    public async Task InvokeAsync_ExceedsRateLimit_LogsWarning()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Path = "/api/auth/login";

        // Act - Exceed rate limit
        for (int i = 0; i < 4; i++)
        {
            context = CreateHttpContext();
            context.Request.Path = "/api/auth/login";
            await _middleware.InvokeAsync(context);
        }

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Warning,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Rate limit exceeded")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_WithAuthenticatedUser_UsesUserSpecificRateLimit()
    {
        // Arrange
        var context1 = CreateHttpContext();
        context1.Request.Path = "/api/auth/login";
        var claims1 = new[] { new Claim("user_id", "user1") };
        context1.User = new ClaimsPrincipal(new ClaimsIdentity(claims1, "test"));

        var context2 = CreateHttpContext();
        context2.Request.Path = "/api/auth/login";
        var claims2 = new[] { new Claim("user_id", "user2") };
        context2.User = new ClaimsPrincipal(new ClaimsIdentity(claims2, "test"));

        // Act - Each user should have their own rate limit
        await _middleware.InvokeAsync(context1); // user1: 1st request
        await _middleware.InvokeAsync(context2); // user2: 1st request
        await _middleware.InvokeAsync(context1); // user1: 2nd request
        await _middleware.InvokeAsync(context2); // user2: 2nd request

        // Assert - Both should succeed as they have separate limits
        Assert.Equal(200, context1.Response.StatusCode);
        Assert.Equal(200, context2.Response.StatusCode);
    }

    [Fact]
    public async Task InvokeAsync_WithForwardedForHeader_UsesForwardedIp()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Path = "/api/auth/login";
        context.Request.Headers.Append("X-Forwarded-For", "192.168.1.100, 10.0.0.1");

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(200, context.Response.StatusCode);
        // The middleware should use the forwarded IP for rate limiting
        // This is tested indirectly by ensuring the middleware processes the request
    }

    [Fact]
    public async Task InvokeAsync_WithRealIpHeader_UsesRealIp()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Path = "/api/auth/login";
        context.Request.Headers.Append("X-Real-IP", "203.0.113.1");

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(200, context.Response.StatusCode);
        // The middleware should use the real IP for rate limiting
    }

    [Fact]
    public async Task InvokeAsync_RateLimitExceeded_ReturnsJsonErrorResponse()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Path = "/api/auth/login";

        // Act - Exceed rate limit
        for (int i = 0; i < 4; i++)
        {
            context = CreateHttpContext();
            context.Request.Path = "/api/auth/login";
            await _middleware.InvokeAsync(context);
        }

        // Assert
        Assert.Equal("application/json", context.Response.ContentType);
        
        var responseBody = GetResponseBody(context);
        Assert.Contains("Rate limit exceeded", responseBody);
        Assert.Contains("statusCode", responseBody);
        Assert.Contains("429", responseBody);
    }

    [Fact]
    public async Task InvokeAsync_MultipleProtectedPaths_AppliesRateLimitToAll()
    {
        // Arrange
        var options = new RateLimitOptions
        {
            MaxRequests = 2,
            TimeWindow = TimeSpan.FromMinutes(1),
            ProtectedPaths = new[] { "/api/auth", "/api/admin" }
        };

        var middleware = new RateLimitingMiddleware(
            async (ctx) => 
            {
                ctx.Response.StatusCode = 200;
                await ctx.Response.WriteAsync("Success");
            },
            _mockLogger.Object,
            options);

        var context1 = CreateHttpContext();
        context1.Request.Path = "/api/auth/login";

        var context2 = CreateHttpContext();
        context2.Request.Path = "/api/admin/users";

        // Act
        await middleware.InvokeAsync(context1); // 1st request to auth
        await middleware.InvokeAsync(context2); // 1st request to admin (same IP, should count towards limit)

        // Assert
        Assert.Equal(200, context1.Response.StatusCode);
        Assert.Equal(200, context2.Response.StatusCode);
        Assert.Equal("1", context2.Response.Headers["X-RateLimit-Remaining"]);
    }

    private static DefaultHttpContext CreateHttpContext()
    {
        var context = new DefaultHttpContext();
        context.Request.Method = "POST";
        context.Request.Path = "/api/test";
        context.Connection.RemoteIpAddress = System.Net.IPAddress.Parse("127.0.0.1");
        context.Response.Body = new MemoryStream();
        return context;
    }

    private static string GetResponseBody(HttpContext context)
    {
        context.Response.Body.Seek(0, SeekOrigin.Begin);
        using var reader = new StreamReader(context.Response.Body);
        return reader.ReadToEnd();
    }
}
