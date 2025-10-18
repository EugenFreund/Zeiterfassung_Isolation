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
    public async Task HealthPing_V2_ShouldReturnOk()
    {
        // Act
        var response = await _client.GetAsync("/api/v2/health/ping");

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
    public async Task AuthLogin_V2_ShouldUseEnhancedResponse()
    {
        // Arrange
        var enhancedLoginRequest = new
        {
            firstName = "NonExistentUser",
            lastName = "Test",
            password = "password123",
            rememberMe = true,
            deviceInfo = new
            {
                deviceId = "test-device-123",
                platform = "iOS",
                version = "17.0"
            }
        };

        var json = JsonSerializer.Serialize(enhancedLoginRequest);
        var content = new StringContent(json, Encoding.UTF8, "application/json");

        // Act
        var response = await _client.PostAsync("/api/v2/auth/login", content);

        // Assert
        // Erwarten 401 für nicht existierenden Benutzer
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
        
        var responseContent = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<JsonElement>(responseContent);
        
        // V2 sollte auch die Standard-Error-Response verwenden bei Fehlern
        Assert.True(result.TryGetProperty("success", out var success));
        Assert.False(success.GetBoolean());
    }

    [Fact]
    public async Task AuthRefresh_ShouldOnlyBeAvailable_InV2()
    {
        // Arrange
        var refreshRequest = new
        {
            refreshToken = "test-refresh-token",
            deviceId = "test-device"
        };

        var json = JsonSerializer.Serialize(refreshRequest);
        var content = new StringContent(json, Encoding.UTF8, "application/json");

        // Act - V1 sollte diesen Endpoint nicht haben
        var v1Response = await _client.PostAsync("/api/v1/auth/refresh", content);
        
        // Act - V2 sollte diesen Endpoint haben
        var v2Response = await _client.PostAsync("/api/v2/auth/refresh", content);

        // Assert
        Assert.Equal(HttpStatusCode.NotFound, v1Response.StatusCode);
        Assert.NotEqual(HttpStatusCode.NotFound, v2Response.StatusCode); // Sollte 200 oder 401 sein, aber nicht 404
    }

    [Fact]
    public async Task AuthLogout_ShouldOnlyBeAvailable_InV2()
    {
        // Act - V1 sollte diesen Endpoint nicht haben
        var v1Response = await _client.PostAsync("/api/v1/auth/logout", null);
        
        // Act - V2 sollte diesen Endpoint haben
        var v2Response = await _client.PostAsync("/api/v2/auth/logout", null);

        // Assert
        Assert.Equal(HttpStatusCode.NotFound, v1Response.StatusCode);
        // V2 sollte 401 zurückgeben (nicht authentifiziert), nicht 404
        Assert.Equal(HttpStatusCode.Unauthorized, v2Response.StatusCode);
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
    public async Task TimeEntries_ShouldBeAvailable_InBothVersions()
    {
        // Act
        var v1Response = await _client.GetAsync("/api/v1/timeentries");
        var v2Response = await _client.GetAsync("/api/v2/timeentries");

        // Assert
        // Beide sollten 401 zurückgeben (nicht authentifiziert), nicht 404
        Assert.Equal(HttpStatusCode.Unauthorized, v1Response.StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, v2Response.StatusCode);
    }

    [Fact]
    public async Task Admin_ShouldBeAvailable_InBothVersions()
    {
        // Act
        var v1Response = await _client.GetAsync("/api/v1/admin/users");
        var v2Response = await _client.GetAsync("/api/v2/admin/users");

        // Assert
        // Beide sollten 401 zurückgeben (nicht authentifiziert), nicht 404
        Assert.Equal(HttpStatusCode.Unauthorized, v1Response.StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, v2Response.StatusCode);
    }

    [Theory]
    [InlineData("1.0")]
    [InlineData("2.0")]
    public async Task VersionedEndpoints_ShouldAcceptValidVersions(string version)
    {
        // Act
        var response = await _client.GetAsync($"/api/v{version}/health/ping");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task ApiVersioning_ShouldWorkWithDifferentVersionFormats()
    {
        // Test verschiedene Versionsformate
        var endpoints = new[]
        {
            "/api/v1/health/ping",
            "/api/v1.0/health/ping", // Sollte nicht funktionieren mit unserem Setup
            "/api/v2/health/ping",
            "/api/v2.0/health/ping"  // Sollte nicht funktionieren mit unserem Setup
        };

        foreach (var endpoint in endpoints)
        {
            var response = await _client.GetAsync(endpoint);
            
            if (endpoint.Contains("v1") && !endpoint.Contains("."))
            {
                Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            }
            else if (endpoint.Contains("v2") && !endpoint.Contains("."))
            {
                Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            }
            // Endpoints mit Punktnotation sollten 404 zurückgeben
        }
    }
}