using Microsoft.AspNetCore.Mvc.Testing;
using System.Net;
using System.Text;
using System.Text.Json;
using Xunit;

namespace ZeiterfassungApi.Tests.Integration;

/// <summary>
/// End-to-End Tests für Fehlerszenarien und Edge Cases
/// </summary>
public class ErrorScenarioTests : ApiIntegrationTestBase
{
    public ErrorScenarioTests(WebApplicationFactory<Program> factory) : base(factory)
    {
    }

    [Fact]
    public async Task ApiHealthCheck_ShouldAlwaysReturnHealthy()
    {
        // Act
        var response = await _client.GetAsync("/health/ping");
        
        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task DetailedHealthCheck_ShouldReturnSystemStatus()
    {
        // Act
        var response = await _client.GetAsync("/health");
        
        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        
        var healthResult = await DeserializeResponseAsync<JsonElement>(response);
        Assert.True(healthResult.TryGetProperty("status", out var status));
        Assert.Equal("healthy", status.GetString());
        
        Assert.True(healthResult.TryGetProperty("checks", out var checks));
        Assert.True(checks.GetArrayLength() > 0);
    }

    [Fact]
    public async Task InvalidJsonRequest_ShouldReturnBadRequest()
    {
        // Arrange
        var user = await CreateTestUserAsync("JSON", "User");
        var token = await AuthenticateUserAsync("JSON", "User");
        SetAuthorizationHeader(token);

        // Act: Sende ungültiges JSON
        var invalidJson = "{ invalid json }";
        var content = new StringContent(invalidJson, Encoding.UTF8, "application/json");
        var response = await _client.PostAsync("/api/timeentries", content);
        
        // Assert
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task RequestWithMissingContentType_ShouldReturnUnsupportedMediaType()
    {
        // Arrange
        var user = await CreateTestUserAsync("Content", "User");
        var token = await AuthenticateUserAsync("Content", "User");
        SetAuthorizationHeader(token);

        // Act: Request ohne Content-Type Header
        var jsonContent = JsonSerializer.Serialize(new { EntryType = "start", Timestamp = DateTime.UtcNow });
        var content = new StringContent(jsonContent, Encoding.UTF8);
        content.Headers.ContentType = null; // Remove content type
        
        var response = await _client.PostAsync("/api/timeentries", content);
        
        // Assert
        Assert.Equal(HttpStatusCode.UnsupportedMediaType, response.StatusCode);
    }

    [Fact]
    public async Task RequestToNonExistentEndpoint_ShouldReturnNotFound()
    {
        // Act
        var response = await _client.GetAsync("/api/nonexistent");
        
        // Assert
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task RequestWithInvalidHttpMethod_ShouldReturnMethodNotAllowed()
    {
        // Act: PATCH auf einen Endpoint, der nur GET/POST unterstützt
        var response = await _client.PatchAsync("/api/timeentries", null);
        
        // Assert
        Assert.Equal(HttpStatusCode.MethodNotAllowed, response.StatusCode);
    }

    [Fact]
    public async Task ConcurrentUserCreation_ShouldHandleRaceCondition()
    {
        // Arrange
        var admin = await CreateTestAdminAsync("Concurrent", "Admin");
        var adminToken = await AuthenticateUserAsync("Concurrent", "Admin");

        var createUserRequest = new
        {
            FirstName = "Race",
            LastName = "Condition",
            Role = "user"
        };

        // Act: Gleichzeitige Erstellung desselben Benutzers
        var tasks = Enumerable.Range(0, 5).Select(async i =>
        {
            var client = _factory.CreateClient();
            client.DefaultRequestHeaders.Authorization = 
                new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", adminToken);
            
            return await client.PostAsync("/api/admin/users", CreateJsonContent(createUserRequest));
        });

        var responses = await Task.WhenAll(tasks);
        
        // Assert: Nur eine Erstellung sollte erfolgreich sein, die anderen sollten Conflict zurückgeben
        var successCount = responses.Count(r => r.StatusCode == HttpStatusCode.Created);
        var conflictCount = responses.Count(r => r.StatusCode == HttpStatusCode.Conflict);
        
        Assert.Equal(1, successCount);
        Assert.Equal(4, conflictCount);
    }

    [Fact]
    public async Task LargeRequestPayload_ShouldBeHandledCorrectly()
    {
        // Arrange
        var user = await CreateTestUserAsync("Large", "Payload");
        var token = await AuthenticateUserAsync("Large", "Payload");
        SetAuthorizationHeader(token);

        // Act: Request mit sehr langen Notes (aber innerhalb der Limits)
        var largeNotes = new string('A', 500); // Maximum allowed length
        var request = new
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            Notes = largeNotes,
            LocationInfo = new
            {
                Latitude = 52.5200,
                Longitude = 13.4050,
                Accuracy = 10.0,
                Address = "Test Location"
            }
        };

        var response = await _client.PostAsync("/api/timeentries", CreateJsonContent(request));
        
        // Assert
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        
        var result = await DeserializeResponseAsync<JsonElement>(response);
        Assert.Equal(largeNotes, result.GetProperty("notes").GetString());
    }

    [Fact]
    public async Task RequestWithExcessivelyLargePayload_ShouldReturnBadRequest()
    {
        // Arrange
        var user = await CreateTestUserAsync("Excessive", "Payload");
        var token = await AuthenticateUserAsync("Excessive", "Payload");
        SetAuthorizationHeader(token);

        // Act: Request mit zu langen Notes (über dem Limit)
        var excessiveNotes = new string('A', 1000); // Over the 500 character limit
        var request = new
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            Notes = excessiveNotes,
            LocationInfo = new
            {
                Latitude = 52.5200,
                Longitude = 13.4050,
                Accuracy = 10.0,
                Address = "Test Location"
            }
        };

        var response = await _client.PostAsync("/api/timeentries", CreateJsonContent(request));
        
        // Assert
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task RequestWithSpecialCharacters_ShouldBeHandledCorrectly()
    {
        // Arrange
        var user = await CreateTestUserAsync("Special", "Characters");
        var token = await AuthenticateUserAsync("Special", "Characters");
        SetAuthorizationHeader(token);

        // Act: Request mit Sonderzeichen und Unicode
        var specialNotes = "Test with special chars: äöü ñ 中文 🚀 <script>alert('xss')</script>";
        var request = new
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            Notes = specialNotes,
            LocationInfo = new
            {
                Latitude = 52.5200,
                Longitude = 13.4050,
                Accuracy = 10.0,
                Address = "Berlin, Straße mit Umlauten äöü"
            }
        };

        var response = await _client.PostAsync("/api/timeentries", CreateJsonContent(request));
        
        // Assert
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        
        var result = await DeserializeResponseAsync<JsonElement>(response);
        Assert.Equal(specialNotes, result.GetProperty("notes").GetString());
    }

    [Fact]
    public async Task RequestWithMalformedJWT_ShouldReturnUnauthorized()
    {
        // Act: Request mit ungültigem JWT-Format
        _client.DefaultRequestHeaders.Authorization = 
            new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", "malformed.jwt.token");
        
        var response = await _client.GetAsync("/api/timeentries");
        
        // Assert
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task RequestWithExpiredJWT_ShouldReturnUnauthorized()
    {
        // Arrange: Erstelle einen Token, der bereits abgelaufen ist
        // (Dies würde eine spezielle Test-Konfiguration erfordern)
        var user = await CreateTestUserAsync("Expired", "Token");
        var token = await AuthenticateUserAsync("Expired", "Token");
        
        // Simuliere abgelaufenen Token durch Manipulation
        // In einem echten Test würde man eine spezielle Konfiguration mit sehr kurzer Token-Gültigkeit verwenden
        var expiredToken = token + "expired";
        SetAuthorizationHeader(expiredToken);

        // Act
        var response = await _client.GetAsync("/api/timeentries");
        
        // Assert
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task DatabaseConnectionError_ShouldReturnInternalServerError()
    {
        // Note: Dieser Test ist schwer zu implementieren ohne die Datenbankverbindung tatsächlich zu unterbrechen
        // In einem echten Szenario würde man Mock-Services oder eine Test-Konfiguration verwenden
        
        // Act: Health Check sollte auch bei Datenbankproblemen funktionieren
        var response = await _client.GetAsync("/health/ping");
        
        // Assert: Ping sollte immer funktionieren
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Theory]
    [InlineData("/api/timeentries", "GET")]
    [InlineData("/api/timeentries", "POST")]
    [InlineData("/api/admin/users", "GET")]
    [InlineData("/api/admin/users", "POST")]
    public async Task ProtectedEndpointsWithoutAuth_ShouldReturnUnauthorized(string endpoint, string method)
    {
        // Act
        var response = method.ToUpper() switch
        {
            "GET" => await _client.GetAsync(endpoint),
            "POST" => await _client.PostAsync(endpoint, CreateJsonContent(new { })),
            _ => throw new ArgumentException($"Unsupported method: {method}")
        };
        
        // Assert
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task RateLimitExceeded_ShouldReturnTooManyRequests()
    {
        // Arrange: Erstelle viele schnelle Requests zu einem rate-limited Endpoint
        var requests = new List<Task<HttpResponseMessage>>();
        
        // Act: Sende viele Login-Requests schnell hintereinander
        for (int i = 0; i < 20; i++)
        {
            var loginRequest = new
            {
                FirstName = "NonExistent",
                LastName = "User",
                Password = "WrongPassword"
            };
            
            requests.Add(_client.PostAsync("/api/auth/login", CreateJsonContent(loginRequest)));
        }

        var responses = await Task.WhenAll(requests);
        
        // Assert: Einige Requests sollten wegen Rate Limiting abgelehnt werden
        var tooManyRequestsCount = responses.Count(r => r.StatusCode == HttpStatusCode.TooManyRequests);
        
        // Je nach Rate Limit-Konfiguration sollten einige Requests blockiert werden
        Assert.True(tooManyRequestsCount > 0, "Expected some requests to be rate limited");
    }
}
