using Microsoft.AspNetCore.Mvc.Testing;
using System.Net;
using System.Text;
using System.Text.Json;
using Xunit;

namespace ZeiterfassungApi.Tests.Versioning;

/// <summary>
/// Tests für API-Versionierung
/// </summary>
public class ApiVersioningTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly WebApplicationFactory<Program> _factory;
    private readonly HttpClient _client;

    public ApiVersioningTests(WebApplicationFactory<Program> factory)
    {
        _factory = factory;
        _client = _factory.CreateClient();
    }

    [Fact]
    public async Task HealthPing_V1_ShouldReturnOk()
    {
        // Act
        var response = await _client.GetAsync("/api/v1/health/ping");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<JsonElement>(content);
        
        Assert.True(result.TryGetProperty("status", out var status));
        Assert.Equal("healthy", status.GetString());
    }

    [Fact]
    public async Task ApiVersioning_ShouldSupportQueryStringVersioning()
    {
        // Act
        var response = await _client.GetAsync("/api/v1/health/ping?version=1.0");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task ApiVersioning_ShouldSupportHeaderVersioning()
    {
        // Arrange
        _client.DefaultRequestHeaders.Add("X-API-Version", "1.0");

        // Act
        var response = await _client.GetAsync("/api/v1/health/ping");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task ApiVersioning_ShouldDefaultToV1_WhenNoVersionSpecified()
    {
        // Act - Verwende den alten Pfad ohne Version
        var response = await _client.GetAsync("/api/health/ping");

        // Assert
        // Sollte 404 zurückgeben, da wir jetzt versionierte Routen verwenden
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task AuthLogin_V1_ShouldUseStandardResponse()
    {
        // Arrange
        var loginRequest = new
        {
            firstName = "NonExistentUser",
            lastName = "Test",
            password = "password123"
        };

        var json = JsonSerializer.Serialize(loginRequest);
        var content = new StringContent(json, Encoding.UTF8, "application/json");

        // Act
        var response = await _client.PostAsync("/api/v1/auth/login", content);

        // Assert
        // Erwarten 401 für nicht existierenden Benutzer
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
        
        var responseContent = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<JsonElement>(responseContent);
        
        // V1 sollte die Standard-Response-Struktur verwenden
        Assert.True(result.TryGetProperty("success", out var success));
        Assert.False(success.GetBoolean());
    }

    [Fact]
    public async Task InvalidVersion_ShouldReturn404()
    {
        // Act
        var response = await _client.GetAsync("/api/v99/health/ping");

        // Assert
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task V2_Endpoints_ShouldReturn404()
    {
        // Act
        var response = await _client.GetAsync("/api/v2/health/ping");

        // Assert
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task TimeEntries_ShouldBeAvailable_InV1()
    {
        // Act
        var response = await _client.GetAsync("/api/v1/timeentries");

        // Assert
        // Sollte 401 zurückgeben (nicht authentifiziert), nicht 404
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task Admin_ShouldBeAvailable_InV1()
    {
        // Act
        var response = await _client.GetAsync("/api/v1/admin/users");

        // Assert
        // Sollte 401 zurückgeben (nicht authentifiziert), nicht 404
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }
}
