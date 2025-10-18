using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.EntityFrameworkCore;
using System.Net;
using System.Net.Http.Json;
using System.Net.Http.Headers;
using System.Text.Json;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Models;
using ZeiterfassungApi.Interfaces.Services;

namespace ZeiterfassungApi.Tests.Controllers;

/// <summary>
/// Integrationstests für TimeEntriesController
/// </summary>
public class TimeEntriesControllerIntegrationTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly WebApplicationFactory<Program> _factory;
    private readonly HttpClient _client;

    public TimeEntriesControllerIntegrationTests(WebApplicationFactory<Program> factory)
    {
        _factory = factory.WithWebHostBuilder(builder =>
        {
            builder.ConfigureServices(services =>
            {
                // Remove the existing DbContext registration
                var descriptor = services.SingleOrDefault(
                    d => d.ServiceType == typeof(DbContextOptions<ZeiterfassungDbContext>));
                if (descriptor != null)
                {
                    services.Remove(descriptor);
                }

                // Add in-memory database for testing
                services.AddDbContext<ZeiterfassungDbContext>(options =>
                {
                    options.UseInMemoryDatabase("TestDb_TimeEntries");
                });
            });
        });

        _client = _factory.CreateClient();
    }

    [Fact]
    public async Task CreateTimeEntry_WithValidData_ReturnsSuccess()
    {
        // Arrange
        var (userId, token) = await SeedUserAndGetToken();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var request = new CreateTimeEntryRequest
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            Notes = "Starting work",
            LocationInfo = new LocationInfoDto
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m,
                Accuracy = 10.0,
                Address = "Berlin, Germany"
            },
            DeviceInfo = "Test Device"
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/timeentries", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<TimeEntryResponse>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Data.Should().NotBeNull();
        result.Data!.EntryType.Should().Be("start");
        result.Data.UserId.Should().Be(userId);
    }

    [Fact]
    public async Task CreateTimeEntry_WithoutAuthentication_ReturnsUnauthorized()
    {
        // Arrange
        var request = new CreateTimeEntryRequest
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            LocationInfo = new LocationInfoDto
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m
            }
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/timeentries", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.Unauthorized);
    }

    [Fact]
    public async Task GetTimeEntries_WithAuthentication_ReturnsUserEntries()
    {
        // Arrange
        var (userId, token) = await SeedUserAndGetToken();
        await SeedTimeEntries(userId);
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        // Act
        var response = await _client.GetAsync("/api/timeentries");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<TimeEntriesResponse>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.TimeEntries.Should().NotBeEmpty();
        result.TimeEntries.Should().AllSatisfy(te => te.UserId.Should().Be(userId));
    }

    [Fact]
    public async Task GetTimeEntries_WithDateFilter_ReturnsFilteredEntries()
    {
        // Arrange
        var (userId, token) = await SeedUserAndGetToken();
        await SeedTimeEntries(userId);
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var startDate = DateTime.Today;
        var endDate = DateTime.Today.AddDays(1);

        // Act
        var response = await _client.GetAsync($"/api/timeentries?startDate={startDate:yyyy-MM-dd}&endDate={endDate:yyyy-MM-dd}");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<TimeEntriesResponse>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
    }

    [Fact]
    public async Task GetTimeEntry_WithValidId_ReturnsEntry()
    {
        // Arrange
        var (userId, token) = await SeedUserAndGetToken();
        var entryId = await SeedTimeEntries(userId);
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        // Act
        var response = await _client.GetAsync($"/api/timeentries/{entryId}");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<TimeEntryResponse>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Data.Should().NotBeNull();
        result.Data!.Id.Should().Be(entryId);
    }

    [Fact]
    public async Task GetTimeEntry_WithInvalidId_ReturnsNotFound()
    {
        // Arrange
        var (_, token) = await SeedUserAndGetToken();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        // Act
        var response = await _client.GetAsync("/api/timeentries/nonexistent-id");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.NotFound);
    }

    [Fact]
    public async Task GetLastTimeEntry_WithEntries_ReturnsLastEntry()
    {
        // Arrange
        var (userId, token) = await SeedUserAndGetToken();
        await SeedTimeEntries(userId);
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        // Act
        var response = await _client.GetAsync("/api/timeentries/last");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<TimeEntryResponse>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
    }

    [Fact]
    public async Task GetTimeEntryStatistics_WithValidDateRange_ReturnsStatistics()
    {
        // Arrange
        var (userId, token) = await SeedUserAndGetToken();
        await SeedTimeEntries(userId);
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var startDate = DateTime.Today.AddDays(-7);
        var endDate = DateTime.Today;

        // Act
        var response = await _client.GetAsync($"/api/timeentries/statistics?startDate={startDate:yyyy-MM-dd}&endDate={endDate:yyyy-MM-dd}");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<TimeEntryStatistics>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Data.Should().NotBeNull();
    }

    [Fact]
    public async Task ValidateTimeEntrySequence_WithValidSequence_ReturnsValid()
    {
        // Arrange
        var (_, token) = await SeedUserAndGetToken();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var entryType = "start";
        var timestamp = DateTime.UtcNow;

        // Act
        var response = await _client.PostAsync($"/api/timeentries/validate?entryType={entryType}&timestamp={timestamp:yyyy-MM-ddTHH:mm:ss}", null);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<object>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
    }

    [Theory]
    [InlineData("invalid_type")]
    [InlineData("")]
    public async Task CreateTimeEntry_WithInvalidEntryType_ReturnsBadRequest(string entryType)
    {
        // Arrange
        var (_, token) = await SeedUserAndGetToken();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var request = new CreateTimeEntryRequest
        {
            EntryType = entryType,
            Timestamp = DateTime.UtcNow,
            LocationInfo = new LocationInfoDto
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m
            }
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/timeentries", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.BadRequest);
    }

    [Theory]
    [InlineData(-91, 0)] // Invalid latitude
    [InlineData(91, 0)]  // Invalid latitude
    [InlineData(0, -181)] // Invalid longitude
    [InlineData(0, 181)]  // Invalid longitude
    public async Task CreateTimeEntry_WithInvalidCoordinates_ReturnsBadRequest(decimal latitude, decimal longitude)
    {
        // Arrange
        var (_, token) = await SeedUserAndGetToken();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var request = new CreateTimeEntryRequest
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            LocationInfo = new LocationInfoDto
            {
                Latitude = latitude,
                Longitude = longitude
            }
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/timeentries", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.BadRequest);
    }

    private async Task<(string userId, string token)> SeedUserAndGetToken()
    {
        using var scope = _factory.Services.CreateScope();
        var context = scope.ServiceProvider.GetRequiredService<ZeiterfassungDbContext>();
        var authService = scope.ServiceProvider.GetRequiredService<IAuthService>();
        
        await context.Database.EnsureCreatedAsync();
        
        // Clear existing data
        context.Users.RemoveRange(context.Users);
        context.TimeEntries.RemoveRange(context.TimeEntries);
        await context.SaveChangesAsync();

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Test",
            Nachname = "User",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("SecurePass123!"),
            Rolle = "user",
            IsActivated = true,
            PasswordResetRequired = false
        };

        context.Users.Add(user);
        await context.SaveChangesAsync();

        var token = await authService.GenerateJwtTokenAsync(user);
        
        return (user.Id, token);
    }

    private async Task<string> SeedTimeEntries(string userId)
    {
        using var scope = _factory.Services.CreateScope();
        var context = scope.ServiceProvider.GetRequiredService<ZeiterfassungDbContext>();

        var timeEntry = new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = userId,
            EntryType = "start",
            TimestampEntry = DateTime.UtcNow,
            WorkDate = DateTime.Today,
            Notes = "Test entry",
            LocationInfo = new LocationInfo
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m,
                Accuracy = 10.0,
                Address = "Berlin, Germany"
            },
            DeviceInfo = "Test Device"
        };

        context.TimeEntries.Add(timeEntry);
        await context.SaveChangesAsync();

        return timeEntry.Id;
    }
}