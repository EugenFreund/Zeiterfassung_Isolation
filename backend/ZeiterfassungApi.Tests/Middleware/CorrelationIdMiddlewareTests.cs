using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Logging;
using Moq;
using System.Security.Claims;
using Xunit;
using ZeiterfassungApi.Middleware;

namespace ZeiterfassungApi.Tests.Middleware;

/// <summary>
/// Unit Tests für CorrelationIdMiddleware
/// </summary>
public class CorrelationIdMiddlewareTests
{
    private readonly Mock<ILogger<CorrelationIdMiddleware>> _mockLogger;
    private readonly Mock<RequestDelegate> _mockNext;
    private readonly CorrelationIdMiddleware _middleware;

    public CorrelationIdMiddlewareTests()
    {
        _mockLogger = new Mock<ILogger<CorrelationIdMiddleware>>();
        _mockNext = new Mock<RequestDelegate>();
        _middleware = new CorrelationIdMiddleware(_mockNext.Object, _mockLogger.Object);
    }

    [Fact]
    public async Task InvokeAsync_ShouldAddCorrelationIdToResponse_WhenNotProvidedInRequest()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Response.Body = new MemoryStream();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.True(context.Response.Headers.ContainsKey("X-Correlation-ID"));
        Assert.NotNull(context.Response.Headers["X-Correlation-ID"].ToString());
        _mockNext.Verify(x => x(context), Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldUseProvidedCorrelationId_WhenPresentInRequest()
    {
        // Arrange
        var expectedCorrelationId = "test-correlation-123";
        var context = new DefaultHttpContext();
        context.Request.Headers.Append("X-Correlation-ID", expectedCorrelationId);
        context.Response.Body = new MemoryStream();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(expectedCorrelationId, context.Response.Headers["X-Correlation-ID"].ToString());
        _mockNext.Verify(x => x(context), Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldUseTraceIdentifier_WhenNoCorrelationIdProvided()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.TraceIdentifier = "trace-123";
        context.Response.Body = new MemoryStream();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        Assert.Equal("trace-123", context.Response.Headers["X-Correlation-ID"].ToString());
        _mockNext.Verify(x => x(context), Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldLogDebugMessage_WhenProcessingRequest()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Response.Body = new MemoryStream();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Debug,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Processing request with CorrelationId")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldIncludeUserContext_WhenUserIsAuthenticated()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Response.Body = new MemoryStream();
        
        // Setup authenticated user
        var claims = new[]
        {
            new Claim("user_id", "user-123"),
            new Claim("name", "John Doe"),
            new Claim("role", "user")
        };
        var identity = new ClaimsIdentity(claims, "test");
        context.User = new ClaimsPrincipal(identity);

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockNext.Verify(x => x(context), Times.Once);
        // Verify that the middleware completed without errors
        Assert.True(context.Response.Headers.ContainsKey("X-Correlation-ID"));
    }

    [Fact]
    public async Task InvokeAsync_ShouldHandleAnonymousUser_WithoutErrors()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Response.Body = new MemoryStream();
        // No user claims set - anonymous user

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockNext.Verify(x => x(context), Times.Once);
        Assert.True(context.Response.Headers.ContainsKey("X-Correlation-ID"));
    }

    [Fact]
    public async Task InvokeAsync_ShouldCallNextMiddleware_InAllScenarios()
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Response.Body = new MemoryStream();

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockNext.Verify(x => x(context), Times.Once);
    }

    [Fact]
    public async Task InvokeAsync_ShouldPreserveCorrelationId_ThroughoutRequestPipeline()
    {
        // Arrange
        var expectedCorrelationId = "preserve-test-123";
        var context = new DefaultHttpContext();
        context.Request.Headers.Append("X-Correlation-ID", expectedCorrelationId);
        context.Response.Body = new MemoryStream();

        // Setup next middleware to verify correlation ID is available
        _mockNext.Setup(x => x(It.IsAny<HttpContext>()))
               .Callback<HttpContext>(ctx =>
               {
                   // Verify correlation ID is in response headers during pipeline execution
                   Assert.Equal(expectedCorrelationId, ctx.Response.Headers["X-Correlation-ID"].ToString());
               });

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        _mockNext.Verify(x => x(context), Times.Once);
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    [InlineData(null)]
    public async Task InvokeAsync_ShouldGenerateNewCorrelationId_WhenRequestHeaderIsEmptyOrWhitespace(string? correlationId)
    {
        // Arrange
        var context = new DefaultHttpContext();
        context.Response.Body = new MemoryStream();
        
        if (correlationId != null)
        {
            context.Request.Headers.Append("X-Correlation-ID", correlationId);
        }

        // Act
        await _middleware.InvokeAsync(context);

        // Assert
        var responseCorrelationId = context.Response.Headers["X-Correlation-ID"].ToString();
        Assert.NotNull(responseCorrelationId);
        Assert.NotEmpty(responseCorrelationId);
        Assert.NotEqual(correlationId, responseCorrelationId);
        _mockNext.Verify(x => x(context), Times.Once);
    }
}
