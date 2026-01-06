using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Moq;
using ZeiterfassungApi.Middleware;

namespace ZeiterfassungApi.Tests.Middleware;

public class SecurityHeadersMiddlewareTests
{
    private readonly Mock<ILogger<SecurityHeadersMiddleware>> _mockLogger;
    private readonly Mock<IWebHostEnvironment> _mockEnvironment;
    private readonly SecurityHeadersMiddleware _middleware;

    public SecurityHeadersMiddlewareTests()
    {
        _mockLogger = new Mock<ILogger<SecurityHeadersMiddleware>>();
        _mockEnvironment = new Mock<IWebHostEnvironment>();
        _mockEnvironment.Setup(e => e.IsDevelopment()).Returns(false);

        _middleware = new SecurityHeadersMiddleware(
            async (context) => 
            {
                context.Response.StatusCode = 200;
                await context.Response.WriteAsync("Success");
            },
            _mockLogger.Object,
            _mockEnvironment.Object);
    }

    [Fact]
    public async Task InvokeAsync_AddsSecurityHeaders()
    {
        // Arrange
        var context = CreateHttpContext();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.True(context.Response.Headers.ContainsKey("X-Content-Type-Options"));
        Assert.Equal("nosniff", context.Response.Headers["X-Content-Type-Options"]);

        Assert.True(context.Response.Headers.ContainsKey("X-Frame-Options"));
        Assert.Equal("DENY", context.Response.Headers["X-Frame-Options"]);

        Assert.True(context.Response.Headers.ContainsKey("X-XSS-Protection"));
        Assert.Equal("1; mode=block", context.Response.Headers["X-XSS-Protection"]);

        Assert.True(context.Response.Headers.ContainsKey("Referrer-Policy"));
        Assert.Equal("strict-origin-when-cross-origin", context.Response.Headers["Referrer-Policy"]);
    }

    [Fact]
    public async Task InvokeAsync_AddsContentSecurityPolicy()
    {
        // Arrange
        var context = CreateHttpContext();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.True(context.Response.Headers.ContainsKey("Content-Security-Policy"));
        var csp = context.Response.Headers["Content-Security-Policy"].ToString();
        Assert.Contains("default-src 'self'", csp);
        Assert.Contains("object-src 'none'", csp);
    }

    [Fact]
    public async Task InvokeAsync_InDevelopment_UsesRelaxedCSP()
    {
        // Arrange
        _mockEnvironment.Setup(e => e.IsDevelopment()).Returns(true);
        var context = CreateHttpContext();

        var middleware = new SecurityHeadersMiddleware(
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
        var csp = context.Response.Headers["Content-Security-Policy"].ToString();
        Assert.Contains("'unsafe-inline'", csp);
        Assert.Contains("'unsafe-eval'", csp);
    }

    [Fact]
    public async Task InvokeAsync_AddsPermissionsPolicy()
    {
        // Arrange
        var context = CreateHttpContext();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.True(context.Response.Headers.ContainsKey("Permissions-Policy"));
        var permissionsPolicy = context.Response.Headers["Permissions-Policy"].ToString();
        Assert.Contains("camera=()", permissionsPolicy);
        Assert.Contains("microphone=()", permissionsPolicy);
        Assert.Contains("geolocation=(self)", permissionsPolicy);
    }

    [Fact]
    public async Task InvokeAsync_InProduction_AddsHSTSHeader()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.IsHttps = true;
        _mockEnvironment.Setup(e => e.IsDevelopment()).Returns(false);

        var middleware = new SecurityHeadersMiddleware(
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
        Assert.True(context.Response.Headers.ContainsKey("Strict-Transport-Security"));
        var hsts = context.Response.Headers["Strict-Transport-Security"].ToString();
        Assert.Contains("max-age=31536000", hsts);
        Assert.Contains("includeSubDomains", hsts);
        Assert.Contains("preload", hsts);
    }

    [Fact]
    public async Task InvokeAsync_InDevelopment_DoesNotAddHSTSHeader()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.IsHttps = true;
        _mockEnvironment.Setup(e => e.IsDevelopment()).Returns(true);

        var middleware = new SecurityHeadersMiddleware(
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
        Assert.False(context.Response.Headers.ContainsKey("Strict-Transport-Security"));
    }

    [Fact]
    public async Task InvokeAsync_RemovesServerHeaders()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Response.Headers.Append("Server", "Microsoft-IIS/10.0");
        context.Response.Headers.Append("X-Powered-By", "ASP.NET");

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.False(context.Response.Headers.ContainsKey("Server"));
        Assert.False(context.Response.Headers.ContainsKey("X-Powered-By"));
    }

    [Fact]
    public async Task InvokeAsync_ForApiEndpoints_AddsCacheControlHeaders()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Path = "/api/users";

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.True(context.Response.Headers.ContainsKey("Cache-Control"));
        Assert.Equal("no-cache, no-store, must-revalidate", context.Response.Headers["Cache-Control"]);
        
        Assert.True(context.Response.Headers.ContainsKey("Pragma"));
        Assert.Equal("no-cache", context.Response.Headers["Pragma"]);
        
        Assert.True(context.Response.Headers.ContainsKey("Expires"));
        Assert.Equal("0", context.Response.Headers["Expires"]);
    }

    [Fact]
    public async Task InvokeAsync_DoesNotOverrideExistingHeaders()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Response.Headers.Append("X-Content-Type-Options", "existing-value");

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.Equal("existing-value", context.Response.Headers["X-Content-Type-Options"]);
    }

    [Fact]
    public async Task InvokeAsync_LogsSecurityHeadersAdded()
    {
        // Arrange
        var context = CreateHttpContext();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Debug,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Security headers added")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    private static DefaultHttpContext CreateHttpContext()
    {
        var context = new DefaultHttpContext();
        context.Request.Method = "GET";
        context.Request.Path = "/test";
        context.Response.Body = new MemoryStream();
        return context;
    }
}
