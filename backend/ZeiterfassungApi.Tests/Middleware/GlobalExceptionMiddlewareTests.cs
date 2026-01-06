using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Moq;
using System.Text.Json;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Middleware;
using ZeiterfassungApi.Models;
using FluentValidation;
using Microsoft.EntityFrameworkCore;

namespace ZeiterfassungApi.Tests.Middleware;

public class GlobalExceptionMiddlewareTests
{
    private readonly Mock<ILogger<GlobalExceptionMiddleware>> _mockLogger;
    private readonly Mock<IWebHostEnvironment> _mockEnvironment;
    private readonly GlobalExceptionMiddleware _middleware;

    public GlobalExceptionMiddlewareTests()
    {
        _mockLogger = new Mock<ILogger<GlobalExceptionMiddleware>>();
        _mockEnvironment = new Mock<IWebHostEnvironment>();
        _mockEnvironment.Setup(e => e.IsDevelopment()).Returns(false);
        
        _middleware = new GlobalExceptionMiddleware(
            async (context) => throw new Exception("Test exception"),
            _mockLogger.Object,
            _mockEnvironment.Object);
    }

    [Fact]
    public async Task InvokeAsync_WithValidationException_Returns400WithValidationErrors()
    {
        // Arrange
        var context = CreateHttpContext();
        var validationErrors = new Dictionary<string, string[]>
        {
            { "FirstName", new[] { "First name is required" } },
            { "LastName", new[] { "Last name is required" } }
        };
        var exception = new ZeiterfassungApi.Models.ValidationException(validationErrors);

        var middleware = new GlobalExceptionMiddleware(
            async (ctx) => throw exception,
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(400, context.Response.StatusCode);
        Assert.Equal("application/json", context.Response.ContentType);

        var responseBody = GetResponseBody(context);
        var errorResponse = JsonSerializer.Deserialize<ValidationErrorResponse>(responseBody, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });

        Assert.NotNull(errorResponse);
        Assert.Equal(400, errorResponse.StatusCode);
        Assert.Equal("Validation failed", errorResponse.Message);
        Assert.NotNull(errorResponse.ValidationErrors);
        Assert.Equal(2, errorResponse.ValidationErrors.Count);
        Assert.Contains("FirstName", errorResponse.ValidationErrors.Keys);
        Assert.Contains("LastName", errorResponse.ValidationErrors.Keys);
    }

    [Fact]
    public async Task InvokeAsync_WithNotFoundException_Returns404()
    {
        // Arrange
        var context = CreateHttpContext();
        var exception = NotFoundException.ForResource("User", "123");

        var middleware = new GlobalExceptionMiddleware(
            async (ctx) => throw exception,
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(404, context.Response.StatusCode);
        Assert.Equal("application/json", context.Response.ContentType);

        var responseBody = GetResponseBody(context);
        var errorResponse = JsonSerializer.Deserialize<ErrorResponse>(responseBody, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });

        Assert.NotNull(errorResponse);
        Assert.Equal(404, errorResponse.StatusCode);
        Assert.Contains("User with identifier '123' was not found", errorResponse.Message);
    }

    [Fact]
    public async Task InvokeAsync_WithUnauthorizedException_Returns401()
    {
        // Arrange
        var context = CreateHttpContext();
        var exception = new UnauthorizedException("Invalid credentials");

        var middleware = new GlobalExceptionMiddleware(
            async (ctx) => throw exception,
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(401, context.Response.StatusCode);

        var responseBody = GetResponseBody(context);
        var errorResponse = JsonSerializer.Deserialize<ErrorResponse>(responseBody, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });

        Assert.NotNull(errorResponse);
        Assert.Equal(401, errorResponse.StatusCode);
        Assert.Equal("Invalid credentials", errorResponse.Message);
    }

    [Fact]
    public async Task InvokeAsync_WithForbiddenException_Returns403()
    {
        // Arrange
        var context = CreateHttpContext();
        var exception = new ForbiddenException("Access denied");

        var middleware = new GlobalExceptionMiddleware(
            async (ctx) => throw exception,
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(403, context.Response.StatusCode);

        var responseBody = GetResponseBody(context);
        var errorResponse = JsonSerializer.Deserialize<ErrorResponse>(responseBody, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });

        Assert.NotNull(errorResponse);
        Assert.Equal(403, errorResponse.StatusCode);
        Assert.Equal("Access denied", errorResponse.Message);
    }

    [Fact]
    public async Task InvokeAsync_WithFluentValidationException_Returns400WithValidationErrors()
    {
        // Arrange
        var context = CreateHttpContext();
        var validationFailures = new List<FluentValidation.Results.ValidationFailure>
        {
            new("FirstName", "First name is required"),
            new("Email", "Invalid email format")
        };
        var exception = new FluentValidation.ValidationException(validationFailures);

        var middleware = new GlobalExceptionMiddleware(
            async (ctx) => throw exception,
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(400, context.Response.StatusCode);

        var responseBody = GetResponseBody(context);
        var errorResponse = JsonSerializer.Deserialize<ValidationErrorResponse>(responseBody, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });

        Assert.NotNull(errorResponse);
        Assert.Equal(400, errorResponse.StatusCode);
        Assert.NotNull(errorResponse.ValidationErrors);
        Assert.Contains("FirstName", errorResponse.ValidationErrors.Keys);
        Assert.Contains("Email", errorResponse.ValidationErrors.Keys);
    }

    [Fact]
    public async Task InvokeAsync_WithDbUpdateException_Returns500()
    {
        // Arrange
        var context = CreateHttpContext();
        var innerException = new Exception("Duplicate key constraint violation");
        var exception = new DbUpdateException("Database update failed", innerException);

        var middleware = new GlobalExceptionMiddleware(
            async (ctx) => throw exception,
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(500, context.Response.StatusCode);

        var responseBody = GetResponseBody(context);
        var errorResponse = JsonSerializer.Deserialize<ErrorResponse>(responseBody, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });

        Assert.NotNull(errorResponse);
        Assert.Equal(500, errorResponse.StatusCode);
        Assert.Equal("Database error", errorResponse.Message);
    }

    [Fact]
    public async Task InvokeAsync_WithGenericException_Returns500()
    {
        // Arrange
        var context = CreateHttpContext();
        var exception = new Exception("Unexpected error");

        var middleware = new GlobalExceptionMiddleware(
            async (ctx) => throw exception,
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        Assert.Equal(500, context.Response.StatusCode);

        var responseBody = GetResponseBody(context);
        var errorResponse = JsonSerializer.Deserialize<ErrorResponse>(responseBody, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });

        Assert.NotNull(errorResponse);
        Assert.Equal(500, errorResponse.StatusCode);
        Assert.Equal("Internal server error", errorResponse.Message);
    }

    [Fact]
    public async Task InvokeAsync_InDevelopmentMode_IncludesExceptionDetails()
    {
        // Arrange
        _mockEnvironment.Setup(e => e.IsDevelopment()).Returns(true);
        var context = CreateHttpContext();
        var exception = new Exception("Detailed error message");

        var middleware = new GlobalExceptionMiddleware(
            async (ctx) => throw exception,
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        var responseBody = GetResponseBody(context);
        var errorResponse = JsonSerializer.Deserialize<ErrorResponse>(responseBody, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });

        Assert.NotNull(errorResponse);
        Assert.Contains("Detailed error message", errorResponse.Details);
    }

    [Fact]
    public async Task InvokeAsync_AddsCorrelationIdToResponse()
    {
        // Arrange
        var context = CreateHttpContext();
        context.Request.Headers.Append("X-Correlation-ID", "test-correlation-id");
        var exception = new Exception("Test exception");

        var middleware = new GlobalExceptionMiddleware(
            async (ctx) => throw exception,
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        var responseBody = GetResponseBody(context);
        var errorResponse = JsonSerializer.Deserialize<ErrorResponse>(responseBody, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });

        Assert.NotNull(errorResponse);
        Assert.Equal("test-correlation-id", errorResponse.CorrelationId);
    }

    [Fact]
    public async Task InvokeAsync_LogsExceptionWithContext()
    {
        // Arrange
        var context = CreateHttpContext();
        var exception = new Exception("Test exception");

        var middleware = new GlobalExceptionMiddleware(
            async (ctx) => throw exception,
            _mockLogger.Object,
            _mockEnvironment.Object);

        // Act
        await middleware.InvokeAsync(context);

        // Assert
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Error,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("Unhandled exception occurred")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    private static DefaultHttpContext CreateHttpContext()
    {
        var context = new DefaultHttpContext();
        context.Request.Method = "GET";
        context.Request.Path = "/api/test";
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
