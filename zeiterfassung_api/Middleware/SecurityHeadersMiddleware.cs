namespace ZeiterfassungApi.Middleware;

/// <summary>
/// Middleware für Sicherheits-Header
/// Fügt wichtige Sicherheits-Header zu allen Responses hinzu
/// </summary>
public class SecurityHeadersMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<SecurityHeadersMiddleware> _logger;
    private readonly IWebHostEnvironment _environment;

    public SecurityHeadersMiddleware(
        RequestDelegate next,
        ILogger<SecurityHeadersMiddleware> logger,
        IWebHostEnvironment environment)
    {
        _next = next;
        _logger = logger;
        _environment = environment;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        // Sicherheits-Header hinzufügen
        AddSecurityHeaders(context);

        await _next(context);
    }

    private void AddSecurityHeaders(HttpContext context)
    {
        var response = context.Response;

        // X-Content-Type-Options: Verhindert MIME-Type-Sniffing
        if (!response.Headers.ContainsKey("X-Content-Type-Options"))
        {
            response.Headers.Append("X-Content-Type-Options", "nosniff");
        }

        // X-Frame-Options: Verhindert Clickjacking
        if (!response.Headers.ContainsKey("X-Frame-Options"))
        {
            response.Headers.Append("X-Frame-Options", "DENY");
        }

        // X-XSS-Protection: XSS-Schutz (Legacy-Browser)
        if (!response.Headers.ContainsKey("X-XSS-Protection"))
        {
            response.Headers.Append("X-XSS-Protection", "1; mode=block");
        }

        // Referrer-Policy: Kontrolliert Referrer-Informationen
        if (!response.Headers.ContainsKey("Referrer-Policy"))
        {
            response.Headers.Append("Referrer-Policy", "strict-origin-when-cross-origin");
        }

        // Content-Security-Policy: Verhindert XSS und Code-Injection
        if (!response.Headers.ContainsKey("Content-Security-Policy"))
        {
            var csp = _environment.IsDevelopment() 
                ? "default-src 'self'; script-src 'self' 'unsafe-inline' 'unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: https:; connect-src 'self'; font-src 'self'; object-src 'none'; media-src 'self'; frame-src 'none';"
                : "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data: https:; connect-src 'self'; font-src 'self'; object-src 'none'; media-src 'self'; frame-src 'none';";
            
            response.Headers.Append("Content-Security-Policy", csp);
        }

        // Permissions-Policy: Kontrolliert Browser-Features
        if (!response.Headers.ContainsKey("Permissions-Policy"))
        {
            response.Headers.Append("Permissions-Policy", 
                "camera=(), microphone=(), geolocation=(self), payment=(), usb=(), magnetometer=(), gyroscope=(), speaker=()");
        }

        // Strict-Transport-Security: HTTPS-Erzwingung (nur in Production)
        if (!_environment.IsDevelopment() && context.Request.IsHttps)
        {
            if (!response.Headers.ContainsKey("Strict-Transport-Security"))
            {
                response.Headers.Append("Strict-Transport-Security", "max-age=31536000; includeSubDomains; preload");
            }
        }

        // Server-Header entfernen (Information Disclosure vermeiden)
        response.Headers.Remove("Server");

        // X-Powered-By-Header entfernen (falls vorhanden)
        response.Headers.Remove("X-Powered-By");

        // Cache-Control für API-Responses
        if (context.Request.Path.StartsWithSegments("/api") && !response.Headers.ContainsKey("Cache-Control"))
        {
            response.Headers.Append("Cache-Control", "no-cache, no-store, must-revalidate");
            response.Headers.Append("Pragma", "no-cache");
            response.Headers.Append("Expires", "0");
        }

        _logger.LogDebug("Security headers added to response for {Path}", context.Request.Path);
    }
}