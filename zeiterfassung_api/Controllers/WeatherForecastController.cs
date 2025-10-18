using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace ZeiterfassungApi.Controllers;

[ApiController]
[Route("[controller]")]
public class WeatherForecastController : ControllerBase
{
    private static readonly string[] Summaries = new[]
    {
        "Freezing", "Bracing", "Chilly", "Cool", "Mild", "Warm", "Balmy", "Hot", "Sweltering", "Scorching"
    };

    private readonly ILogger<WeatherForecastController> _logger;

    public WeatherForecastController(ILogger<WeatherForecastController> logger)
    {
        _logger = logger;
    }

    /// <summary>
    /// Öffentlicher Endpoint - keine Authentifizierung erforderlich
    /// </summary>
    [HttpGet("public", Name = "GetPublicWeatherForecast")]
    public IEnumerable<WeatherForecast> GetPublic()
    {
        return Enumerable.Range(1, 3).Select(index => new WeatherForecast
        {
            Date = DateOnly.FromDateTime(DateTime.Now.AddDays(index)),
            TemperatureC = Random.Shared.Next(-20, 55),
            Summary = Summaries[Random.Shared.Next(Summaries.Length)]
        })
        .ToArray();
    }

    /// <summary>
    /// Geschützter Endpoint - Authentifizierung erforderlich
    /// </summary>
    [HttpGet("protected", Name = "GetProtectedWeatherForecast")]
    [Authorize]
    public IEnumerable<WeatherForecast> GetProtected()
    {
        var userId = User.FindFirst("user_id")?.Value;
        _logger.LogInformation("Geschützter Wetterdaten-Zugriff von Benutzer {UserId}", userId);

        return Enumerable.Range(1, 5).Select(index => new WeatherForecast
        {
            Date = DateOnly.FromDateTime(DateTime.Now.AddDays(index)),
            TemperatureC = Random.Shared.Next(-20, 55),
            Summary = Summaries[Random.Shared.Next(Summaries.Length)]
        })
        .ToArray();
    }

    /// <summary>
    /// Admin-Endpoint - nur für Administratoren
    /// </summary>
    [HttpGet("admin", Name = "GetAdminWeatherForecast")]
    [Authorize(Roles = "admin")]
    public IEnumerable<WeatherForecast> GetAdmin()
    {
        var userId = User.FindFirst("user_id")?.Value;
        var userName = User.FindFirst(System.Security.Claims.ClaimTypes.Name)?.Value;
        _logger.LogInformation("Admin-Wetterdaten-Zugriff von {UserName} ({UserId})", userName, userId);

        return Enumerable.Range(1, 10).Select(index => new WeatherForecast
        {
            Date = DateOnly.FromDateTime(DateTime.Now.AddDays(index)),
            TemperatureC = Random.Shared.Next(-20, 55),
            Summary = Summaries[Random.Shared.Next(Summaries.Length)]
        })
        .ToArray();
    }

    /// <summary>
    /// Benutzer-spezifischer Endpoint - nur für normale Benutzer
    /// </summary>
    [HttpGet("user", Name = "GetUserWeatherForecast")]
    [Authorize(Roles = "user")]
    public IEnumerable<WeatherForecast> GetUser()
    {
        var userId = User.FindFirst("user_id")?.Value;
        var userName = User.FindFirst(System.Security.Claims.ClaimTypes.Name)?.Value;
        _logger.LogInformation("Benutzer-Wetterdaten-Zugriff von {UserName} ({UserId})", userName, userId);

        return Enumerable.Range(1, 7).Select(index => new WeatherForecast
        {
            Date = DateOnly.FromDateTime(DateTime.Now.AddDays(index)),
            TemperatureC = Random.Shared.Next(-20, 55),
            Summary = Summaries[Random.Shared.Next(Summaries.Length)]
        })
        .ToArray();
    }
}
