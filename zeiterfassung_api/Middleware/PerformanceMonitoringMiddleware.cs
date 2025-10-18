using System.Diagnostics;
using ZeiterfassungApi.Services.Interfaces;

namespace ZeiterfassungApi.Middleware;

/// <summary>
/// Middleware für automatische Performance-Metriken-Sammlung
/// </summary>
public class PerformanceMonitoringMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<PerformanceMonitoringMiddleware> _logger;
    private readonly IServiceProvider _serviceProvider;

    public PerformanceMonitoringMiddleware(
        RequestDelegate next,
        ILogger<PerformanceMonitoringMiddleware> logger,
        IServiceProvider serviceProvider)
    {
        _next = next;
        _logger = logger;
        _serviceProvider = serviceProvider;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        var stopwatch = Stopwatch.StartNew();
        var endpoint = GetEndpointPath(context);
        var method = context.Request.Method;

        try
        {
            // Nächste Middleware ausführen
            await _next(context);
        }
        finally
        {
            stopwatch.Stop();
            
            // Performance-Metriken erfassen
            using var scope = _serviceProvider.CreateScope();
            var performanceService = scope.ServiceProvider.GetService<IPerformanceMonitoringService>();
            
            if (performanceService != null)
            {
                // API-Response-Zeit erfassen
                performanceService.RecordApiResponseTime(
                    endpoint, 
                    method, 
                    context.Response.StatusCode, 
                    stopwatch.ElapsedMilliseconds);

                // Authentifizierungsversuche erfassen
                if (IsAuthenticationEndpoint(endpoint))
                {
                    var userId = context.User?.FindFirst("user_id")?.Value;
                    var success = context.Response.StatusCode < 400;
                    performanceService.RecordAuthenticationAttempt(endpoint, success, userId);
                }

                // Zusätzliche Metriken für spezielle Endpoints
                RecordSpecialEndpointMetrics(performanceService, context, endpoint, stopwatch.ElapsedMilliseconds);
            }

            // Warnung bei sehr langsamen Requests
            if (stopwatch.ElapsedMilliseconds > 10000) // > 10 Sekunden
            {
                _logger.LogWarning(
                    "Very Slow Request: {Method} {Endpoint} took {ElapsedMs}ms (Status: {StatusCode})",
                    method, endpoint, stopwatch.ElapsedMilliseconds, context.Response.StatusCode);
            }
        }
    }

    private static string GetEndpointPath(HttpContext context)
    {
        // Normalisierte Endpoint-Pfade für bessere Gruppierung
        var path = context.Request.Path.Value ?? "/";
        
        // Parameter durch Platzhalter ersetzen für bessere Gruppierung
        path = NormalizePathParameters(path);
        
        return path;
    }

    private static string NormalizePathParameters(string path)
    {
        // Einfache Normalisierung von Pfad-Parametern
        // z.B. /api/users/123 -> /api/users/{id}
        var segments = path.Split('/', StringSplitOptions.RemoveEmptyEntries);
        
        for (int i = 0; i < segments.Length; i++)
        {
            // GUID-Pattern erkennen
            if (Guid.TryParse(segments[i], out _))
            {
                segments[i] = "{id}";
            }
            // Numerische IDs erkennen
            else if (int.TryParse(segments[i], out _))
            {
                segments[i] = "{id}";
            }
        }
        
        return "/" + string.Join("/", segments);
    }

    private static bool IsAuthenticationEndpoint(string endpoint)
    {
        return endpoint.Contains("/auth/", StringComparison.OrdinalIgnoreCase) ||
               endpoint.Contains("/login", StringComparison.OrdinalIgnoreCase) ||
               endpoint.Contains("/verify", StringComparison.OrdinalIgnoreCase) ||
               endpoint.Contains("/set-password", StringComparison.OrdinalIgnoreCase);
    }

    private void RecordSpecialEndpointMetrics(
        IPerformanceMonitoringService performanceService, 
        HttpContext context, 
        string endpoint, 
        long elapsedMilliseconds)
    {
        try
        {
            // Admin-Operationen verfolgen
            if (endpoint.Contains("/admin/", StringComparison.OrdinalIgnoreCase))
            {
                var userId = context.User?.FindFirst("user_id")?.Value ?? "Unknown";
                var operation = $"Admin_{context.Request.Method}_{endpoint}";
                
                performanceService.RecordApplicationMetric("admin_operation_duration", elapsedMilliseconds, new Dictionary<string, string>
                {
                    ["endpoint"] = endpoint,
                    ["method"] = context.Request.Method,
                    ["user_id"] = userId,
                    ["status_code"] = context.Response.StatusCode.ToString()
                });
            }

            // Zeiterfassungs-Operationen verfolgen
            if (endpoint.Contains("/timeentries", StringComparison.OrdinalIgnoreCase))
            {
                var userId = context.User?.FindFirst("user_id")?.Value ?? "Unknown";
                
                performanceService.RecordApplicationMetric("timeentry_operation_duration", elapsedMilliseconds, new Dictionary<string, string>
                {
                    ["endpoint"] = endpoint,
                    ["method"] = context.Request.Method,
                    ["user_id"] = userId,
                    ["status_code"] = context.Response.StatusCode.ToString()
                });
            }

            // Concurrent User Tracking
            var activeUsers = GetActiveUserCount(context);
            if (activeUsers > 0)
            {
                performanceService.RecordApplicationMetric("active_users", activeUsers);
            }

            // Request Size Tracking
            if (context.Request.ContentLength.HasValue)
            {
                performanceService.RecordApplicationMetric("request_size_bytes", context.Request.ContentLength.Value, new Dictionary<string, string>
                {
                    ["endpoint"] = endpoint,
                    ["method"] = context.Request.Method
                });
            }

            // Response Size Tracking
            if (context.Response.ContentLength.HasValue)
            {
                performanceService.RecordApplicationMetric("response_size_bytes", context.Response.ContentLength.Value, new Dictionary<string, string>
                {
                    ["endpoint"] = endpoint,
                    ["method"] = context.Request.Method,
                    ["status_code"] = context.Response.StatusCode.ToString()
                });
            }
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Error recording special endpoint metrics for {Endpoint}", endpoint);
        }
    }

    private int GetActiveUserCount(HttpContext context)
    {
        // Vereinfachte Implementierung - in einer echten Anwendung würde man
        // einen Session-Store oder Cache verwenden
        try
        {
            var userId = context.User?.FindFirst("user_id")?.Value;
            return !string.IsNullOrEmpty(userId) ? 1 : 0;
        }
        catch
        {
            return 0;
        }
    }
}