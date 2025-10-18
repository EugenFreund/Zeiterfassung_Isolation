using System.Net;
using System.Text.Json;
using FluentValidation;
using Microsoft.EntityFrameworkCore;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Middleware;

/// <summary>
/// Middleware für globale Exception-Behandlung
/// Fängt alle unbehandelten Exceptions ab und konvertiert sie in standardisierte API-Responses
/// </summary>
public class GlobalExceptionMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<GlobalExceptionMiddleware> _logger;
    private readonly IWebHostEnvironment _environment;

    public GlobalExceptionMiddleware(
        RequestDelegate next,
        ILogger<GlobalExceptionMiddleware> logger,
        IWebHostEnvironment environment)
    {
        _next = next;
        _logger = logger;
        _environment = environment;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (Exception ex)
        {
            await HandleExceptionAsync(context, ex);
        }
    }

    private async Task HandleExceptionAsync(HttpContext context, Exception exception)
    {
        // Korrelations-ID aus dem Request-Header oder generieren
        var correlationId = context.Request.Headers["X-Correlation-ID"].FirstOrDefault() 
                           ?? context.TraceIdentifier;

        // Exception-spezifische Behandlung
        var errorResponse = exception switch
        {
            // Benutzerdefinierte Exceptions
            ZeiterfassungApi.Models.ValidationException validationEx => CreateValidationErrorResponse(validationEx, correlationId, context.Request.Path),
            NotFoundException notFoundEx => CreateErrorResponse(notFoundEx.StatusCode, notFoundEx.Message, notFoundEx.Details, correlationId, context.Request.Path),
            UnauthorizedException unauthorizedEx => CreateErrorResponse(unauthorizedEx.StatusCode, unauthorizedEx.Message, unauthorizedEx.Details, correlationId, context.Request.Path),
            ForbiddenException forbiddenEx => CreateErrorResponse(forbiddenEx.StatusCode, forbiddenEx.Message, forbiddenEx.Details, correlationId, context.Request.Path),
            ConflictException conflictEx => CreateErrorResponse(conflictEx.StatusCode, conflictEx.Message, conflictEx.Details, correlationId, context.Request.Path),
            BusinessLogicException businessEx => CreateErrorResponse(businessEx.StatusCode, businessEx.Message, businessEx.Details, correlationId, context.Request.Path),
            ExternalServiceException serviceEx => CreateErrorResponse(serviceEx.StatusCode, serviceEx.Message, serviceEx.Details, correlationId, context.Request.Path),

            // FluentValidation Exceptions
            FluentValidation.ValidationException fluentValidationEx => CreateFluentValidationErrorResponse(fluentValidationEx, correlationId, context.Request.Path),

            // Entity Framework Exceptions (more specific first)
            DbUpdateConcurrencyException dbConcurrencyEx => CreateErrorResponse(409, "Concurrency conflict occurred", "The record was modified by another user", correlationId, context.Request.Path),
            DbUpdateException dbUpdateEx => HandleDbUpdateException(dbUpdateEx, correlationId, context.Request.Path),

            // Standard .NET Exceptions (more specific first)
            ArgumentNullException argNullEx => CreateErrorResponse(400, "Required parameter is missing", argNullEx.ParamName, correlationId, context.Request.Path),
            ArgumentException argEx => CreateErrorResponse(400, "Invalid argument", argEx.Message, correlationId, context.Request.Path),
            InvalidOperationException invalidOpEx => CreateErrorResponse(400, "Invalid operation", invalidOpEx.Message, correlationId, context.Request.Path),
            UnauthorizedAccessException _ => CreateErrorResponse(401, "Unauthorized access", null, correlationId, context.Request.Path),
            NotSupportedException notSupportedEx => CreateErrorResponse(501, "Operation not supported", notSupportedEx.Message, correlationId, context.Request.Path),
            TimeoutException timeoutEx => CreateErrorResponse(408, "Request timeout", timeoutEx.Message, correlationId, context.Request.Path),

            // Fallback für alle anderen Exceptions
            _ => CreateErrorResponse(500, "Internal server error", _environment.IsDevelopment() ? exception.Message : "An unexpected error occurred", correlationId, context.Request.Path)
        };

        // Logging basierend auf Schweregrad
        LogException(exception, correlationId, context);

        // Response konfigurieren
        context.Response.StatusCode = errorResponse.StatusCode;
        context.Response.ContentType = "application/json";

        // JSON-Serialisierung mit konfigurierten Optionen
        var jsonOptions = new JsonSerializerOptions
        {
            PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
            WriteIndented = _environment.IsDevelopment()
        };

        var jsonResponse = JsonSerializer.Serialize(errorResponse, jsonOptions);
        await context.Response.WriteAsync(jsonResponse);
    }

    private ErrorResponse CreateErrorResponse(int statusCode, string message, string? details, string correlationId, string path)
    {
        return new ErrorResponse
        {
            StatusCode = statusCode,
            Message = message,
            Details = details,
            CorrelationId = correlationId,
            Path = path,
            Timestamp = DateTime.UtcNow
        };
    }

    private ValidationErrorResponse CreateValidationErrorResponse(ZeiterfassungApi.Models.ValidationException validationEx, string correlationId, string path)
    {
        return new ValidationErrorResponse(validationEx.ValidationErrors)
        {
            CorrelationId = correlationId,
            Path = path,
            Timestamp = DateTime.UtcNow
        };
    }

    private ValidationErrorResponse CreateFluentValidationErrorResponse(FluentValidation.ValidationException fluentValidationEx, string correlationId, string path)
    {
        var validationErrors = fluentValidationEx.Errors
            .GroupBy(e => e.PropertyName)
            .ToDictionary(
                g => g.Key,
                g => g.Select(e => e.ErrorMessage).ToArray()
            );

        return new ValidationErrorResponse(validationErrors)
        {
            CorrelationId = correlationId,
            Path = path,
            Timestamp = DateTime.UtcNow
        };
    }

    private ErrorResponse HandleDbUpdateException(DbUpdateException dbUpdateEx, string correlationId, string path)
    {
        // Spezifische Behandlung für verschiedene DB-Update-Fehler
        if (dbUpdateEx.InnerException?.Message.Contains("duplicate key") == true ||
            dbUpdateEx.InnerException?.Message.Contains("UNIQUE constraint") == true)
        {
            return CreateErrorResponse(409, "Duplicate entry", "A record with the same key already exists", correlationId, path);
        }

        if (dbUpdateEx.InnerException?.Message.Contains("foreign key constraint") == true)
        {
            return CreateErrorResponse(400, "Invalid reference", "Referenced record does not exist", correlationId, path);
        }

        return CreateErrorResponse(500, "Database error", _environment.IsDevelopment() ? dbUpdateEx.Message : "A database error occurred", correlationId, path);
    }

    private void LogException(Exception exception, string correlationId, HttpContext context)
    {
        // Benutzerinformationen für Logging extrahieren
        var userId = context.User?.FindFirst("user_id")?.Value ?? "Anonymous";
        var userName = context.User?.FindFirst("name")?.Value ?? "Unknown";
        var userRole = context.User?.FindFirst("role")?.Value ?? "None";

        // Request-Informationen
        var requestMethod = context.Request.Method;
        var requestPath = context.Request.Path;
        var userAgent = context.Request.Headers["User-Agent"].FirstOrDefault();
        var remoteIp = context.Connection.RemoteIpAddress?.ToString();

        // Strukturiertes Logging mit Kontext
        using var scope = _logger.BeginScope(new Dictionary<string, object>
        {
            ["CorrelationId"] = correlationId,
            ["UserId"] = userId,
            ["UserName"] = userName,
            ["UserRole"] = userRole,
            ["RequestMethod"] = requestMethod,
            ["RequestPath"] = requestPath,
            ["UserAgent"] = userAgent ?? "Unknown",
            ["RemoteIpAddress"] = remoteIp ?? "Unknown"
        });

        // Log-Level basierend auf Exception-Typ
        switch (exception)
        {
            case ZeiterfassungApi.Models.ValidationException:
            case FluentValidation.ValidationException:
            case ArgumentNullException:
            case ArgumentException:
                _logger.LogWarning(exception, "Validation error occurred for user {UserName} ({UserId}) on {RequestMethod} {RequestPath}", 
                    userName, userId, requestMethod, requestPath);
                break;

            case NotFoundException:
                _logger.LogWarning(exception, "Resource not found for user {UserName} ({UserId}) on {RequestMethod} {RequestPath}", 
                    userName, userId, requestMethod, requestPath);
                break;

            case UnauthorizedException:
            case UnauthorizedAccessException:
                _logger.LogWarning(exception, "Unauthorized access attempt by user {UserName} ({UserId}) on {RequestMethod} {RequestPath}", 
                    userName, userId, requestMethod, requestPath);
                break;

            case ForbiddenException:
                _logger.LogWarning(exception, "Forbidden access attempt by user {UserName} ({UserId}) with role {UserRole} on {RequestMethod} {RequestPath}", 
                    userName, userId, userRole, requestMethod, requestPath);
                break;

            case ConflictException:
            case BusinessLogicException:
                _logger.LogWarning(exception, "Business logic error for user {UserName} ({UserId}) on {RequestMethod} {RequestPath}", 
                    userName, userId, requestMethod, requestPath);
                break;

            case DbUpdateConcurrencyException:
            case DbUpdateException:
                _logger.LogError(exception, "Database error occurred for user {UserName} ({UserId}) on {RequestMethod} {RequestPath}", 
                    userName, userId, requestMethod, requestPath);
                break;

            case ExternalServiceException serviceEx:
                _logger.LogError(exception, "External service '{ServiceName}' error for user {UserName} ({UserId}) on {RequestMethod} {RequestPath}", 
                    serviceEx.ServiceName, userName, userId, requestMethod, requestPath);
                break;

            default:
                _logger.LogError(exception, "Unhandled exception occurred for user {UserName} ({UserId}) on {RequestMethod} {RequestPath}", 
                    userName, userId, requestMethod, requestPath);
                break;
        }
    }
}