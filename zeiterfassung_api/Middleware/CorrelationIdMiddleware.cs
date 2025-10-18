using Serilog.Context;

namespace ZeiterfassungApi.Middleware;

/// <summary>
/// Middleware zur Verwaltung von Correlation IDs für Request-Tracking
/// </summary>
public class CorrelationIdMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<CorrelationIdMiddleware> _logger;
    private const string CorrelationIdHeaderName = "X-Correlation-ID";

    public CorrelationIdMiddleware(RequestDelegate next, ILogger<CorrelationIdMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        // Correlation ID aus Header lesen oder neue generieren
        var correlationId = GetOrCreateCorrelationId(context);
        
        // Correlation ID zu Response-Header hinzufügen
        context.Response.Headers.Append(CorrelationIdHeaderName, correlationId);
        
        // Correlation ID zum Logging-Context hinzufügen
        using (LogContext.PushProperty("CorrelationId", correlationId))
        {
            // User-Context zum Logging hinzufügen, falls verfügbar
            var userId = context.User?.FindFirst("user_id")?.Value;
            var userName = context.User?.FindFirst("name")?.Value;
            var userRole = context.User?.FindFirst("role")?.Value;

            using (LogContext.PushProperty("UserId", userId ?? "Anonymous"))
            using (LogContext.PushProperty("UserName", userName ?? "Anonymous"))
            using (LogContext.PushProperty("UserRole", userRole ?? "None"))
            {
                _logger.LogDebug("Processing request with CorrelationId: {CorrelationId}", correlationId);
                await _next(context);
            }
        }
    }

    private static string GetOrCreateCorrelationId(HttpContext context)
    {
        // Versuche Correlation ID aus Request-Header zu lesen
        if (context.Request.Headers.TryGetValue(CorrelationIdHeaderName, out var correlationIdHeader) &&
            !string.IsNullOrWhiteSpace(correlationIdHeader))
        {
            return correlationIdHeader.ToString();
        }

        // Fallback auf TraceIdentifier, falls kein Header vorhanden
        return context.TraceIdentifier;
    }
}