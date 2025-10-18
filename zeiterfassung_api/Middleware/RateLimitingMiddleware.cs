using System.Collections.Concurrent;
using System.Net;

namespace ZeiterfassungApi.Middleware;

/// <summary>
/// Middleware für Rate Limiting
/// Begrenzt die Anzahl der Requests pro IP-Adresse und Zeitfenster
/// </summary>
public class RateLimitingMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<RateLimitingMiddleware> _logger;
    private readonly RateLimitOptions _options;

    // Thread-sichere Speicherung der Request-Zähler
    private static readonly ConcurrentDictionary<string, ClientRequestInfo> _clients = new();

    public RateLimitingMiddleware(
        RequestDelegate next,
        ILogger<RateLimitingMiddleware> logger,
        RateLimitOptions options)
    {
        _next = next;
        _logger = logger;
        _options = options;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        // Rate Limiting nur für konfigurierte Pfade
        if (!ShouldApplyRateLimit(context.Request.Path))
        {
            await _next(context);
            return;
        }

        var clientId = GetClientIdentifier(context);
        var now = DateTime.UtcNow;

        // Client-Informationen abrufen oder erstellen
        var clientInfo = _clients.AddOrUpdate(clientId, 
            new ClientRequestInfo { WindowStart = now, RequestCount = 1 },
            (key, existing) => UpdateClientInfo(existing, now));

        // Rate Limit prüfen
        if (clientInfo.RequestCount > _options.MaxRequests)
        {
            await HandleRateLimitExceeded(context, clientId, clientInfo);
            return;
        }

        // Request-Informationen zu Response-Headers hinzufügen
        AddRateLimitHeaders(context, clientInfo);

        await _next(context);

        // Cleanup alter Einträge (periodisch)
        if (Random.Shared.Next(100) == 0) // 1% Chance
        {
            CleanupExpiredEntries(now);
        }
    }

    private bool ShouldApplyRateLimit(PathString path)
    {
        return _options.ProtectedPaths.Any(protectedPath => 
            path.StartsWithSegments(protectedPath, StringComparison.OrdinalIgnoreCase));
    }

    private string GetClientIdentifier(HttpContext context)
    {
        // Primär: IP-Adresse
        var clientIp = context.Connection.RemoteIpAddress?.ToString() ?? "unknown";

        // Sekundär: X-Forwarded-For Header (für Proxy/Load Balancer)
        var forwardedFor = context.Request.Headers["X-Forwarded-For"].FirstOrDefault();
        if (!string.IsNullOrEmpty(forwardedFor))
        {
            clientIp = forwardedFor.Split(',')[0].Trim();
        }

        // Tertiär: X-Real-IP Header
        var realIp = context.Request.Headers["X-Real-IP"].FirstOrDefault();
        if (!string.IsNullOrEmpty(realIp))
        {
            clientIp = realIp;
        }

        // Für authentifizierte Benutzer: Kombination aus IP und User-ID
        var userId = context.User?.FindFirst("user_id")?.Value;
        if (!string.IsNullOrEmpty(userId))
        {
            return $"{clientIp}:{userId}";
        }

        return clientIp;
    }

    private ClientRequestInfo UpdateClientInfo(ClientRequestInfo existing, DateTime now)
    {
        // Zeitfenster zurücksetzen, wenn es abgelaufen ist
        if (now - existing.WindowStart > _options.TimeWindow)
        {
            return new ClientRequestInfo 
            { 
                WindowStart = now, 
                RequestCount = 1,
                LastRequest = now
            };
        }

        // Request-Zähler erhöhen
        return existing with 
        { 
            RequestCount = existing.RequestCount + 1,
            LastRequest = now
        };
    }

    private async Task HandleRateLimitExceeded(HttpContext context, string clientId, ClientRequestInfo clientInfo)
    {
        var retryAfter = (int)(_options.TimeWindow - (DateTime.UtcNow - clientInfo.WindowStart)).TotalSeconds;
        
        context.Response.StatusCode = (int)HttpStatusCode.TooManyRequests;
        context.Response.Headers.Append("Retry-After", retryAfter.ToString());
        context.Response.Headers.Append("X-RateLimit-Limit", _options.MaxRequests.ToString());
        context.Response.Headers.Append("X-RateLimit-Remaining", "0");
        context.Response.Headers.Append("X-RateLimit-Reset", ((DateTimeOffset)clientInfo.WindowStart.Add(_options.TimeWindow)).ToUnixTimeSeconds().ToString());

        var errorResponse = new
        {
            statusCode = 429,
            message = "Rate limit exceeded",
            details = $"Too many requests. Try again in {retryAfter} seconds.",
            retryAfter = retryAfter
        };

        // Logging
        var userId = context.User?.FindFirst("user_id")?.Value ?? "Anonymous";
        var userName = context.User?.FindFirst("name")?.Value ?? "Unknown";

        _logger.LogWarning(
            "Rate limit exceeded for client {ClientId} (User: {UserName}/{UserId}) on {Method} {Path}. Requests: {RequestCount}/{MaxRequests} in {TimeWindow}",
            clientId, userName, userId, context.Request.Method, context.Request.Path, 
            clientInfo.RequestCount, _options.MaxRequests, _options.TimeWindow);

        context.Response.ContentType = "application/json";
        await context.Response.WriteAsync(System.Text.Json.JsonSerializer.Serialize(errorResponse));
    }

    private void AddRateLimitHeaders(HttpContext context, ClientRequestInfo clientInfo)
    {
        var remaining = Math.Max(0, _options.MaxRequests - clientInfo.RequestCount);
        var resetTime = ((DateTimeOffset)clientInfo.WindowStart.Add(_options.TimeWindow)).ToUnixTimeSeconds();

        context.Response.Headers.Append("X-RateLimit-Limit", _options.MaxRequests.ToString());
        context.Response.Headers.Append("X-RateLimit-Remaining", remaining.ToString());
        context.Response.Headers.Append("X-RateLimit-Reset", resetTime.ToString());
    }

    private void CleanupExpiredEntries(DateTime now)
    {
        var expiredKeys = _clients
            .Where(kvp => now - kvp.Value.WindowStart > _options.TimeWindow.Add(TimeSpan.FromMinutes(5)))
            .Select(kvp => kvp.Key)
            .ToList();

        foreach (var key in expiredKeys)
        {
            _clients.TryRemove(key, out _);
        }

        if (expiredKeys.Count > 0)
        {
            _logger.LogDebug("Cleaned up {Count} expired rate limit entries", expiredKeys.Count);
        }
    }
}

/// <summary>
/// Konfigurationsoptionen für Rate Limiting
/// </summary>
public class RateLimitOptions
{
    /// <summary>
    /// Maximale Anzahl von Requests pro Zeitfenster
    /// </summary>
    public int MaxRequests { get; set; } = 10;

    /// <summary>
    /// Zeitfenster für Rate Limiting
    /// </summary>
    public TimeSpan TimeWindow { get; set; } = TimeSpan.FromMinutes(1);

    /// <summary>
    /// Pfade, die durch Rate Limiting geschützt werden sollen
    /// </summary>
    public string[] ProtectedPaths { get; set; } = Array.Empty<string>();
}

/// <summary>
/// Informationen über Client-Requests für Rate Limiting
/// </summary>
public record ClientRequestInfo
{
    public DateTime WindowStart { get; init; }
    public int RequestCount { get; init; }
    public DateTime LastRequest { get; init; }
}