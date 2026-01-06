using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using System.Net;
using System.Text.Json;
using Xunit;
using ZeiterfassungApi.Controllers;

namespace ZeiterfassungApi.Tests.Controllers;

/// <summary>
/// Tests für HealthController und Health Check Endpoints
/// </summary>
public class HealthControllerTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly WebApplicationFactory<Program> _factory;
    private readonly HttpClient _client;

    public HealthControllerTests(WebApplicationFactory<Program> factory)
    {
        _factory = factory;
        _client = _factory.CreateClient();
    }

    [Fact]
    public async Task Ping_ShouldReturnOk_WhenApplicationIsRunning()
    {
        // Act
        var response = await _client.GetAsync("/api/v1/health/ping");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<JsonElement>(content);
        
        Assert.True(result.TryGetProperty("status", out var status));
        Assert.Equal("healthy", status.GetString());
        Assert.True(result.TryGetProperty("timestamp", out _));
        Assert.True(result.TryGetProperty("message", out _));
    }

    [Fact]
    public async Task GetDetailedHealth_ShouldReturnHealthStatus_WithAllChecks()
    {
        // Act
        var response = await _client.GetAsync("/api/v1/health/detailed");

        // Assert
        // Status kann 200 (healthy) oder 503 (unhealthy) sein, je nach Datenbankverbindung
        Assert.True(response.StatusCode == HttpStatusCode.OK || response.StatusCode == HttpStatusCode.ServiceUnavailable);
        
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<JsonElement>(content);
        
        Assert.True(result.TryGetProperty("status", out var status));
        Assert.True(result.TryGetProperty("totalDuration", out _));
        Assert.True(result.TryGetProperty("timestamp", out _));
        Assert.True(result.TryGetProperty("checks", out var checks));
        Assert.True(checks.GetArrayLength() > 0);
    }

    [Fact]
    public async Task GetDatabaseHealth_ShouldReturnDatabaseStatus()
    {
        // Act
        var response = await _client.GetAsync("/api/v1/health/database");

        // Assert
        // Status kann 200 (healthy) oder 503 (unhealthy) sein, je nach Datenbankverbindung
        Assert.True(response.StatusCode == HttpStatusCode.OK || response.StatusCode == HttpStatusCode.ServiceUnavailable);
        
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<JsonElement>(content);
        
        Assert.True(result.TryGetProperty("status", out var status));
        Assert.True(result.TryGetProperty("timestamp", out _));
    }

    [Fact]
    public async Task GetReadiness_ShouldReturnReadinessStatus()
    {
        // Act
        var response = await _client.GetAsync("/api/v1/health/ready");

        // Assert
        Assert.True(response.StatusCode == HttpStatusCode.OK || response.StatusCode == HttpStatusCode.ServiceUnavailable);
        
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<JsonElement>(content);
        
        Assert.True(result.TryGetProperty("status", out var status));
        Assert.True(result.TryGetProperty("timestamp", out _));
        Assert.True(result.TryGetProperty("message", out _));
    }

    [Fact]
    public async Task GetLiveness_ShouldAlwaysReturnOk()
    {
        // Act
        var response = await _client.GetAsync("/api/v1/health/live");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<JsonElement>(content);
        
        Assert.True(result.TryGetProperty("status", out var status));
        Assert.Equal("alive", status.GetString());
        Assert.True(result.TryGetProperty("timestamp", out _));
        Assert.True(result.TryGetProperty("uptime", out _));
    }

    [Fact]
    public async Task BuiltInHealthEndpoint_ShouldReturnJsonResponse()
    {
        // Act
        var response = await _client.GetAsync("/health");

        // Assert
        Assert.True(response.StatusCode == HttpStatusCode.OK || response.StatusCode == HttpStatusCode.ServiceUnavailable);
        Assert.Equal("application/json", response.Content.Headers.ContentType?.MediaType);
        
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<JsonElement>(content);
        
        Assert.True(result.TryGetProperty("status", out _));
        Assert.True(result.TryGetProperty("checks", out _));
    }

    [Fact]
    public async Task HealthPingEndpoint_ShouldReturnOk()
    {
        // Act
        var response = await _client.GetAsync("/health/ping");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task HealthReadyEndpoint_ShouldReturnStatus()
    {
        // Act
        var response = await _client.GetAsync("/health/ready");

        // Assert
        Assert.True(response.StatusCode == HttpStatusCode.OK || response.StatusCode == HttpStatusCode.ServiceUnavailable);
    }

    [Fact]
    public async Task HealthLiveEndpoint_ShouldReturnOk()
    {
        // Act
        var response = await _client.GetAsync("/health/live");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }
}
