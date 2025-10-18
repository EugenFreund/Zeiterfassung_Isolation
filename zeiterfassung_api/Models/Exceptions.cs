namespace ZeiterfassungApi.Models;

/// <summary>
/// Basis-Exception für alle benutzerdefinierten Exceptions in der Anwendung
/// </summary>
public abstract class ZeiterfassungException : Exception
{
    public int StatusCode { get; }
    public string? Details { get; }

    protected ZeiterfassungException(int statusCode, string message, string? details = null, Exception? innerException = null)
        : base(message, innerException)
    {
        StatusCode = statusCode;
        Details = details;
    }
}

/// <summary>
/// Exception für Validierungsfehler
/// </summary>
public class ValidationException : ZeiterfassungException
{
    public Dictionary<string, string[]> ValidationErrors { get; }

    public ValidationException(string message, Dictionary<string, string[]>? validationErrors = null)
        : base(400, message)
    {
        ValidationErrors = validationErrors ?? new Dictionary<string, string[]>();
    }

    public ValidationException(Dictionary<string, string[]> validationErrors)
        : base(400, "Validation failed")
    {
        ValidationErrors = validationErrors;
    }
}

/// <summary>
/// Exception für nicht gefundene Ressourcen
/// </summary>
public class NotFoundException : ZeiterfassungException
{
    public NotFoundException(string message, string? details = null)
        : base(404, message, details)
    {
    }

    public static NotFoundException ForResource(string resourceType, string identifier)
    {
        return new NotFoundException($"{resourceType} with identifier '{identifier}' was not found");
    }
}

/// <summary>
/// Exception für nicht autorisierte Zugriffe
/// </summary>
public class UnauthorizedException : ZeiterfassungException
{
    public UnauthorizedException(string message = "Unauthorized access", string? details = null)
        : base(401, message, details)
    {
    }
}

/// <summary>
/// Exception für verbotene Zugriffe (Benutzer ist authentifiziert, aber nicht berechtigt)
/// </summary>
public class ForbiddenException : ZeiterfassungException
{
    public ForbiddenException(string message = "Access forbidden", string? details = null)
        : base(403, message, details)
    {
    }
}

/// <summary>
/// Exception für Konflikte (z.B. doppelte Einträge)
/// </summary>
public class ConflictException : ZeiterfassungException
{
    public ConflictException(string message, string? details = null)
        : base(409, message, details)
    {
    }
}

/// <summary>
/// Exception für ungültige Geschäftslogik-Operationen
/// </summary>
public class BusinessLogicException : ZeiterfassungException
{
    public BusinessLogicException(string message, string? details = null)
        : base(422, message, details)
    {
    }
}

/// <summary>
/// Exception für externe Service-Fehler
/// </summary>
public class ExternalServiceException : ZeiterfassungException
{
    public string ServiceName { get; }

    public ExternalServiceException(string serviceName, string message, Exception? innerException = null)
        : base(502, $"External service '{serviceName}' error: {message}", null, innerException)
    {
        ServiceName = serviceName;
    }
}