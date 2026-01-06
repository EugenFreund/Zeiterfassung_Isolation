using System.Diagnostics;
using System.Text;
using System.Text.Json;

namespace ZeiterfassungApi.Middleware;

/// <summary>
/// Middleware für detailliertes Request/Response-Logging
/// Loggt alle eingehenden Requests und ausgehenden Responses mit Kontext und Performance-Metriken
/// </summary>
public class RequestLoggingMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<RequestLoggingMiddleware> _logger;
    private readonly IWebHostEnvironment _environment;

    // Sensitive Daten, die nicht geloggt werden sollen
    private static readonly HashSet<string> SensitiveHeaders = new(StringComparer.OrdinalIgnoreCase)
    {
        "Authorization",
        "Cookie",
        "Set-Cookie",
        "X-API-Key",
        "X-Auth-Token"
    };

    private static readonly HashSet<string> SensitiveQueryParams = new(StringComparer.OrdinalIgnoreCase)
    {
        "password",
        "token",
        "key",
        "secret",
        "auth"
    };

    private static readonly HashSet<string> SensitiveJsonProperties = new(StringComparer.OrdinalIgnoreCase)
    {
        "password",
        "passwordHash",
        "token",
        "refreshToken",
        "secret",
        "key",
        "temporaryPassword",
        "newPassword",
        "currentPassword"
    };

    public RequestLoggingMiddleware(
        RequestDelegate next,
        ILogger<RequestLoggingMiddleware> logger,
        IWebHostEnvironment environment)
    {
        _next = next;
        _logger = logger;
        _environment = environment;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        // Korrelations-ID aus Header lesen (sollte bereits von CorrelationIdMiddleware gesetzt sein)
        var correlationId = context.Response.Headers["X-Correlation-ID"].FirstOrDefault() 
                           ?? context.Request.Headers["X-Correlation-ID"].FirstOrDefault()
                           ?? context.TraceIdentifier;

        // Performance-Messung starten
        var stopwatch = Stopwatch.StartNew();

        // Request-Logging
        await LogRequestAsync(context, correlationId);

        // Original Response-Stream für Logging zwischenspeichern
        var originalResponseBodyStream = context.Response.Body;
        using var responseBodyStream = new MemoryStream();
        context.Response.Body = responseBodyStream;

        try
        {
            // Nächste Middleware ausführen
            await _next(context);
        }
        finally
        {
            stopwatch.Stop();

            // Response-Body für Logging lesen
            responseBodyStream.Seek(0, SeekOrigin.Begin);
            var responseBody = await new StreamReader(responseBodyStream).ReadToEndAsync();
            responseBodyStream.Seek(0, SeekOrigin.Begin);

            // Response-Logging
            await LogResponseAsync(context, correlationId, stopwatch.ElapsedMilliseconds, responseBody);

            // Response-Body zurück zum Original-Stream kopieren
            await responseBodyStream.CopyToAsync(originalResponseBodyStream);
        }
    }

    private async Task LogRequestAsync(HttpContext context, string correlationId)
    {
        var request = context.Request;

        // Benutzerinformationen extrahieren
        var userId = context.User?.FindFirst("user_id")?.Value ?? "Anonymous";
        var userName = context.User?.FindFirst("name")?.Value ?? "Unknown";
        var userRole = context.User?.FindFirst("role")?.Value ?? "None";

        // Request-Body lesen (falls vorhanden und nicht zu groß)
        string? requestBody = null;
        if (request.ContentLength > 0 && request.ContentLength < 10240) // Max 10KB
        {
            request.EnableBuffering();
            var buffer = new byte[request.ContentLength.Value];
            await request.Body.ReadExactlyAsync(buffer, 0, buffer.Length);
            requestBody = Encoding.UTF8.GetString(buffer);
            request.Body.Position = 0; // Stream zurücksetzen
        }

        // Sensitive Daten aus Request-Body entfernen
        var sanitizedRequestBody = SanitizeJsonContent(requestBody);

        // Headers sammeln (ohne sensitive Daten)
        var headers = request.Headers
            .Where(h => !SensitiveHeaders.Contains(h.Key))
            .ToDictionary(h => h.Key, h => string.Join(", ", h.Value.ToArray()));

        // Query-Parameter sammeln (ohne sensitive Daten)
        var queryParams = request.Query
            .Where(q => !SensitiveQueryParams.Contains(q.Key))
            .ToDictionary(q => q.Key, q => string.Join(", ", q.Value.ToArray()));

        // Strukturiertes Logging
        using var scope = _logger.BeginScope(new Dictionary<string, object>
        {
            ["CorrelationId"] = correlationId,
            ["UserId"] = userId,
            ["UserName"] = userName,
            ["UserRole"] = userRole,
            ["RequestId"] = context.TraceIdentifier
        });

        _logger.LogInformation(
            "HTTP Request: {Method} {Path} | User: {UserName} ({UserId}) | Role: {UserRole} | IP: {RemoteIp} | UserAgent: {UserAgent} | ContentType: {ContentType} | ContentLength: {ContentLength}",
            request.Method,
            request.Path + request.QueryString,
            userName,
            userId,
            userRole,
            context.Connection.RemoteIpAddress?.ToString() ?? "Unknown",
            request.Headers["User-Agent"].FirstOrDefault() ?? "Unknown",
            request.ContentType ?? "None",
            request.ContentLength ?? 0);

        // Detaillierte Informationen nur im Development-Modus
        if (_environment.IsDevelopment())
        {
            if (headers.Any())
            {
                _logger.LogDebug("Request Headers: {@Headers}", headers);
            }

            if (queryParams.Any())
            {
                _logger.LogDebug("Query Parameters: {@QueryParams}", queryParams);
            }

            if (!string.IsNullOrEmpty(sanitizedRequestBody))
            {
                _logger.LogDebug("Request Body: {RequestBody}", sanitizedRequestBody);
            }
        }
    }

    private async Task LogResponseAsync(HttpContext context, string correlationId, long elapsedMilliseconds, string responseBody)
    {
        var response = context.Response;

        // Benutzerinformationen
        var userId = context.User?.FindFirst("user_id")?.Value ?? "Anonymous";
        var userName = context.User?.FindFirst("name")?.Value ?? "Unknown";

        // Response-Body sanitizen
        var sanitizedResponseBody = SanitizeJsonContent(responseBody);

        // Response-Headers sammeln (ohne sensitive Daten)
        var responseHeaders = response.Headers
            .Where(h => !SensitiveHeaders.Contains(h.Key))
            .ToDictionary(h => h.Key, h => string.Join(", ", h.Value.ToArray()));

        // Strukturiertes Logging
        using var scope = _logger.BeginScope(new Dictionary<string, object>
        {
            ["CorrelationId"] = correlationId,
            ["UserId"] = userId,
            ["UserName"] = userName,
            ["RequestId"] = context.TraceIdentifier,
            ["ElapsedMilliseconds"] = elapsedMilliseconds
        });

        // Log-Level basierend auf Status-Code
        var logLevel = response.StatusCode switch
        {
            >= 200 and < 300 => LogLevel.Information,
            >= 300 and < 400 => LogLevel.Information,
            >= 400 and < 500 => LogLevel.Warning,
            >= 500 => LogLevel.Error,
            _ => LogLevel.Information
        };

        _logger.Log(logLevel,
            "HTTP Response: {Method} {Path} | Status: {StatusCode} | User: {UserName} ({UserId}) | Duration: {ElapsedMs}ms | ContentType: {ContentType} | ContentLength: {ContentLength}",
            context.Request.Method,
            context.Request.Path + context.Request.QueryString,
            response.StatusCode,
            userName,
            userId,
            elapsedMilliseconds,
            response.ContentType ?? "None",
            response.ContentLength ?? responseBody?.Length ?? 0);

        // Performance-Warnung bei langsamen Requests
        if (elapsedMilliseconds > 5000) // > 5 Sekunden
        {
            _logger.LogWarning(
                "Slow Request Detected: {Method} {Path} took {ElapsedMs}ms for user {UserName} ({UserId})",
                context.Request.Method,
                context.Request.Path,
                elapsedMilliseconds,
                userName,
                userId);
        }

        // Detaillierte Informationen nur im Development-Modus
        if (_environment.IsDevelopment())
        {
            if (responseHeaders.Any())
            {
                _logger.LogDebug("Response Headers: {@ResponseHeaders}", responseHeaders);
            }

            if (!string.IsNullOrEmpty(sanitizedResponseBody) && sanitizedResponseBody.Length < 2048)
            {
                _logger.LogDebug("Response Body: {ResponseBody}", sanitizedResponseBody);
            }
        }

        // Audit-Logging für kritische Operationen
        LogAuditTrail(context, correlationId, elapsedMilliseconds);
    }

    private void LogAuditTrail(HttpContext context, string correlationId, long elapsedMilliseconds)
    {
        var request = context.Request;
        var response = context.Response;

        // Audit-Logging nur für bestimmte Operationen
        var shouldAudit = request.Path.StartsWithSegments("/api/admin") ||
                         (request.Path.StartsWithSegments("/api/auth") && request.Method == "POST") ||
                         (request.Method is "POST" or "PUT" or "DELETE");

        if (!shouldAudit) return;

        var userId = context.User?.FindFirst("user_id")?.Value ?? "Anonymous";
        var userName = context.User?.FindFirst("name")?.Value ?? "Unknown";
        var userRole = context.User?.FindFirst("role")?.Value ?? "None";

        // Audit-Log-Eintrag
        using var scope = _logger.BeginScope(new Dictionary<string, object>
        {
            ["CorrelationId"] = correlationId,
            ["AuditLog"] = true,
            ["UserId"] = userId,
            ["UserName"] = userName,
            ["UserRole"] = userRole,
            ["RequestId"] = context.TraceIdentifier
        });

        _logger.LogInformation(
            "AUDIT: {UserName} ({UserId}) with role {UserRole} performed {Method} {Path} | Status: {StatusCode} | Duration: {ElapsedMs}ms | IP: {RemoteIp}",
            userName,
            userId,
            userRole,
            request.Method,
            request.Path,
            response.StatusCode,
            elapsedMilliseconds,
            context.Connection.RemoteIpAddress?.ToString() ?? "Unknown");
    }

    private static string? SanitizeJsonContent(string? content)
    {
        if (string.IsNullOrEmpty(content)) return content;

        try
        {
            // Versuche JSON zu parsen und sensitive Eigenschaften zu entfernen
            using var document = JsonDocument.Parse(content);
            var sanitized = SanitizeJsonElement(document.RootElement);
            
            return JsonSerializer.Serialize(sanitized, new JsonSerializerOptions 
            { 
                WriteIndented = false 
            });
        }
        catch
        {
            // Falls kein gültiges JSON, einfach zurückgeben (könnte Form-Data oder anderes Format sein)
            return content.Length > 500 ? content[..500] + "..." : content;
        }
    }

    private static object? SanitizeJsonElement(JsonElement element)
    {
        return element.ValueKind switch
        {
            JsonValueKind.Object => SanitizeJsonObject(element),
            JsonValueKind.Array => element.EnumerateArray().Select(SanitizeJsonElement).ToArray(),
            JsonValueKind.String => element.GetString() ?? string.Empty,
            JsonValueKind.Number => element.GetDecimal(),
            JsonValueKind.True => true,
            JsonValueKind.False => false,
            JsonValueKind.Null => null,
            _ => element.ToString()
        };
    }

    private static Dictionary<string, object?> SanitizeJsonObject(JsonElement element)
    {
        var result = new Dictionary<string, object?>();

        foreach (var property in element.EnumerateObject())
        {
            if (SensitiveJsonProperties.Contains(property.Name))
            {
                result[property.Name] = "***REDACTED***";
            }
            else
            {
                result[property.Name] = SanitizeJsonElement(property.Value);
            }
        }

        return result;
    }
}