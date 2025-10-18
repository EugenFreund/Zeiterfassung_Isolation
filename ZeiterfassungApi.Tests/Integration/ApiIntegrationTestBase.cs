using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using System.Net.Http;
using System.Text;
using System.Text.Json;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Tests.Integration;

/// <summary>
/// Basis-Klasse für API-Integrationstests
/// </summary>
public class ApiIntegrationTestBase : IClassFixture<WebApplicationFactory<Program>>, IDisposable
{
    protected readonly WebApplicationFactory<Program> _factory;
    protected readonly HttpClient _client;
    protected readonly IServiceScope _scope;
    protected readonly ZeiterfassungDbContext _context;

    protected ApiIntegrationTestBase(WebApplicationFactory<Program> factory)
    {
        _factory = factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Testing");
            
            builder.ConfigureServices(services =>
            {
                // Remove existing DbContext registration
                var descriptor = services.SingleOrDefault(
                    d => d.ServiceType == typeof(DbContextOptions<ZeiterfassungDbContext>));
                if (descriptor != null)
                {
                    services.Remove(descriptor);
                }

                // Add in-memory database for testing
                services.AddDbContext<ZeiterfassungDbContext>(options =>
                {
                    options.UseInMemoryDatabase($"TestDb_{Guid.NewGuid()}");
                    options.EnableSensitiveDataLogging();
                });

                // Reduce logging noise in tests
                services.AddLogging(builder => builder.SetMinimumLevel(LogLevel.Warning));
            });
        });

        _client = _factory.CreateClient();
        _scope = _factory.Services.CreateScope();
        _context = _scope.ServiceProvider.GetRequiredService<ZeiterfassungDbContext>();
        
        // Ensure database is created
        _context.Database.EnsureCreated();
    }

    /// <summary>
    /// Erstellt einen Test-Benutzer in der Datenbank
    /// </summary>
    protected async Task<User> CreateTestUserAsync(string firstName = "Test", string lastName = "User", string role = "user", bool isActivated = true)
    {
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = firstName,
            Nachname = lastName,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("TestPassword123!"),
            Rolle = role,
            IsActivated = isActivated,
            PasswordResetRequired = false,
            CreatedAt = DateTime.UtcNow,
            UpdatedAt = DateTime.UtcNow
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();
        return user;
    }

    /// <summary>
    /// Erstellt einen Test-Admin-Benutzer
    /// </summary>
    protected async Task<User> CreateTestAdminAsync(string firstName = "Admin", string lastName = "User")
    {
        return await CreateTestUserAsync(firstName, lastName, "admin", true);
    }

    /// <summary>
    /// Erstellt einen Zeiterfassungseintrag für einen Benutzer
    /// </summary>
    protected async Task<TimeEntry> CreateTestTimeEntryAsync(string userId, string entryType = "start", DateTime? timestamp = null)
    {
        var timeEntry = new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = userId,
            EntryType = entryType,
            TimestampEntry = timestamp ?? DateTime.UtcNow,
            WorkDate = (timestamp ?? DateTime.UtcNow).Date,
            Notes = "Test entry",
            LocationInfo = new LocationInfo
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m,
                Accuracy = 10.0,
                Address = "Berlin, Germany"
            },
            DeviceInfo = "Test Device",
            CreatedAt = DateTime.UtcNow,
            UpdatedAt = DateTime.UtcNow
        };

        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();
        return timeEntry;
    }

    /// <summary>
    /// Authentifiziert einen Benutzer und gibt das JWT-Token zurück
    /// </summary>
    protected async Task<string> AuthenticateUserAsync(string firstName, string lastName, string password = "TestPassword123!")
    {
        var loginRequest = new
        {
            FirstName = firstName,
            LastName = lastName,
            Password = password
        };

        var response = await _client.PostAsync("/api/auth/login", 
            new StringContent(JsonSerializer.Serialize(loginRequest), Encoding.UTF8, "application/json"));

        if (!response.IsSuccessStatusCode)
        {
            var errorContent = await response.Content.ReadAsStringAsync();
            throw new InvalidOperationException($"Authentication failed: {response.StatusCode} - {errorContent}");
        }

        var responseContent = await response.Content.ReadAsStringAsync();
        var authResponse = JsonSerializer.Deserialize<JsonElement>(responseContent);
        
        return authResponse.GetProperty("token").GetString() ?? throw new InvalidOperationException("No token in response");
    }

    /// <summary>
    /// Setzt den Authorization-Header für authentifizierte Requests
    /// </summary>
    protected void SetAuthorizationHeader(string token)
    {
        _client.DefaultRequestHeaders.Authorization = 
            new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", token);
    }

    /// <summary>
    /// Entfernt den Authorization-Header
    /// </summary>
    protected void ClearAuthorizationHeader()
    {
        _client.DefaultRequestHeaders.Authorization = null;
    }

    /// <summary>
    /// Erstellt einen JSON-Content für HTTP-Requests
    /// </summary>
    protected StringContent CreateJsonContent(object obj)
    {
        var json = JsonSerializer.Serialize(obj, new JsonSerializerOptions
        {
            PropertyNamingPolicy = JsonNamingPolicy.CamelCase
        });
        return new StringContent(json, Encoding.UTF8, "application/json");
    }

    /// <summary>
    /// Deserialisiert eine HTTP-Response zu einem Objekt
    /// </summary>
    protected async Task<T> DeserializeResponseAsync<T>(HttpResponseMessage response)
    {
        var content = await response.Content.ReadAsStringAsync();
        return JsonSerializer.Deserialize<T>(content, new JsonSerializerOptions
        {
            PropertyNamingPolicy = JsonNamingPolicy.CamelCase
        }) ?? throw new InvalidOperationException("Failed to deserialize response");
    }

    /// <summary>
    /// Wartet auf die Verfügbarkeit der API
    /// </summary>
    protected async Task WaitForApiAvailabilityAsync(int timeoutSeconds = 30)
    {
        var timeout = TimeSpan.FromSeconds(timeoutSeconds);
        var start = DateTime.UtcNow;

        while (DateTime.UtcNow - start < timeout)
        {
            try
            {
                var response = await _client.GetAsync("/health/ping");
                if (response.IsSuccessStatusCode)
                {
                    return;
                }
            }
            catch
            {
                // Ignore exceptions during startup
            }

            await Task.Delay(1000);
        }

        throw new TimeoutException($"API did not become available within {timeoutSeconds} seconds");
    }

    public void Dispose()
    {
        _scope?.Dispose();
        _client?.Dispose();
        GC.SuppressFinalize(this);
    }
}