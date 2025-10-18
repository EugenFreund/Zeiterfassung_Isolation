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
/// Integrationstests für AdminController
/// </summary>
public class AdminControllerIntegrationTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly WebApplicationFactory<Program> _factory;
    private readonly HttpClient _client;

    public AdminControllerIntegrationTests(WebApplicationFactory<Program> factory)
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
                    options.UseInMemoryDatabase("TestDb_Admin");
                });
            });
        });

        _client = _factory.CreateClient();
    }

    [Fact]
    public async Task GetAllUsers_WithAdminRole_ReturnsAllUsers()
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        await SeedRegularUsers();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Act
        var response = await _client.GetAsync("/api/admin/users");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<AdminUsersResponse>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Users.Should().NotBeEmpty();
        result.TotalCount.Should().BeGreaterThan(0);
    }

    [Fact]
    public async Task GetAllUsers_WithUserRole_ReturnsForbidden()
    {
        // Arrange
        var (_, userToken) = await SeedRegularUserAndGetToken();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", userToken);

        // Act
        var response = await _client.GetAsync("/api/admin/users");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task GetAllUsers_WithoutAuthentication_ReturnsUnauthorized()
    {
        // Act
        var response = await _client.GetAsync("/api/admin/users");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.Unauthorized);
    }

    [Fact]
    public async Task CreateUser_WithValidData_ReturnsCreatedUser()
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var request = new CreateUserRequest
        {
            FirstName = "New",
            LastName = "User",
            Role = "user"
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/admin/users", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.Created);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<CreateUserResponse>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Data.Should().NotBeNull();
        result.Data!.FirstName.Should().Be("New");
        result.Data.LastName.Should().Be("User");
        result.Data.TemporaryPassword.Should().NotBeNullOrEmpty();
    }

    [Fact]
    public async Task CreateUser_WithDuplicateName_ReturnsConflict()
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        await SeedRegularUsers();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var request = new CreateUserRequest
        {
            FirstName = "Regular",
            LastName = "User1",
            Role = "user"
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/admin/users", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.Conflict);
    }

    [Fact]
    public async Task CreateUser_WithUserRole_ReturnsForbidden()
    {
        // Arrange
        var (_, userToken) = await SeedRegularUserAndGetToken();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", userToken);

        var request = new CreateUserRequest
        {
            FirstName = "New",
            LastName = "User",
            Role = "user"
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/admin/users", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task GetUser_WithValidId_ReturnsUser()
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        var userId = await SeedRegularUsers();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Act
        var response = await _client.GetAsync($"/api/admin/users/{userId}");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<AdminUserResponse>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Data.Should().NotBeNull();
        result.Data!.Id.Should().Be(userId);
    }

    [Fact]
    public async Task GetUser_WithInvalidId_ReturnsNotFound()
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Act
        var response = await _client.GetAsync("/api/admin/users/nonexistent-id");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.NotFound);
    }

    [Fact]
    public async Task ResetUserPassword_WithValidId_ReturnsNewPassword()
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        var userId = await SeedRegularUsers();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Act
        var response = await _client.PostAsync($"/api/admin/users/{userId}/reset-password", null);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<ResetPasswordResponse>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Data.Should().NotBeNull();
        result.Data!.TemporaryPassword.Should().NotBeNullOrEmpty();
    }

    [Fact]
    public async Task GetAllTimeEntries_WithAdminRole_ReturnsAllEntries()
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        var userId = await SeedRegularUsers();
        await SeedTimeEntries(userId);
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Act
        var response = await _client.GetAsync("/api/admin/timeentries");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<AdminTimeEntriesResponse>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.TimeEntries.Should().NotBeEmpty();
    }

    [Fact]
    public async Task GetAllTimeEntries_WithUserIdFilter_ReturnsFilteredEntries()
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        var userId = await SeedRegularUsers();
        await SeedTimeEntries(userId);
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Act
        var response = await _client.GetAsync($"/api/admin/timeentries?userId={userId}");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<AdminTimeEntriesResponse>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.TimeEntries.Should().AllSatisfy(te => te.UserId.Should().Be(userId));
    }

    [Fact]
    public async Task GetDashboardStatistics_WithAdminRole_ReturnsStatistics()
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        await SeedRegularUsers();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        // Act
        var response = await _client.GetAsync("/api/admin/dashboard");

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<AdminDashboardResponse>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Data.Should().NotBeNull();
        result.Data!.TotalUsers.Should().BeGreaterThan(0);
    }

    [Fact]
    public async Task GetUserStatistics_WithValidUserId_ReturnsStatistics()
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        var userId = await SeedRegularUsers();
        await SeedTimeEntries(userId);
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var startDate = DateTime.Today.AddDays(-7);
        var endDate = DateTime.Today;

        // Act
        var response = await _client.GetAsync($"/api/admin/users/{userId}/statistics?startDate={startDate:yyyy-MM-dd}&endDate={endDate:yyyy-MM-dd}");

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

    [Theory]
    [InlineData("", "User", "user")] // Empty FirstName
    [InlineData("New", "", "user")] // Empty LastName
    [InlineData("New", "User", "invalid")] // Invalid Role
    public async Task CreateUser_WithInvalidInput_ReturnsBadRequest(string firstName, string lastName, string role)
    {
        // Arrange
        var (_, adminToken) = await SeedAdminUserAndGetToken();
        _client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", adminToken);

        var request = new CreateUserRequest
        {
            FirstName = firstName,
            LastName = lastName,
            Role = role
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/admin/users", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.BadRequest);
    }

    private async Task<(string userId, string token)> SeedAdminUserAndGetToken()
    {
        using var scope = _factory.Services.CreateScope();
        var context = scope.ServiceProvider.GetRequiredService<ZeiterfassungDbContext>();
        var authService = scope.ServiceProvider.GetRequiredService<IAuthService>();
        
        await context.Database.EnsureCreatedAsync();
        
        // Clear existing data
        context.Users.RemoveRange(context.Users);
        context.TimeEntries.RemoveRange(context.TimeEntries);
        await context.SaveChangesAsync();

        var adminUser = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Admin",
            Nachname = "User",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("AdminPass123!"),
            Rolle = "admin",
            IsActivated = true,
            PasswordResetRequired = false
        };

        context.Users.Add(adminUser);
        await context.SaveChangesAsync();

        var token = await authService.GenerateJwtTokenAsync(adminUser);
        
        return (adminUser.Id, token);
    }

    private async Task<(string userId, string token)> SeedRegularUserAndGetToken()
    {
        using var scope = _factory.Services.CreateScope();
        var context = scope.ServiceProvider.GetRequiredService<ZeiterfassungDbContext>();
        var authService = scope.ServiceProvider.GetRequiredService<IAuthService>();
        
        await context.Database.EnsureCreatedAsync();

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Regular",
            Nachname = "User",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("UserPass123!"),
            Rolle = "user",
            IsActivated = true,
            PasswordResetRequired = false
        };

        context.Users.Add(user);
        await context.SaveChangesAsync();

        var token = await authService.GenerateJwtTokenAsync(user);
        
        return (user.Id, token);
    }

    private async Task<string> SeedRegularUsers()
    {
        using var scope = _factory.Services.CreateScope();
        var context = scope.ServiceProvider.GetRequiredService<ZeiterfassungDbContext>();

        var user1 = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Regular",
            Nachname = "User1",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("UserPass123!"),
            Rolle = "user",
            IsActivated = true,
            PasswordResetRequired = false
        };

        var user2 = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Regular",
            Nachname = "User2",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("UserPass123!"),
            Rolle = "user",
            IsActivated = true,
            PasswordResetRequired = true
        };

        context.Users.AddRange(user1, user2);
        await context.SaveChangesAsync();

        return user1.Id;
    }

    private async Task SeedTimeEntries(string userId)
    {
        using var scope = _factory.Services.CreateScope();
        var context = scope.ServiceProvider.GetRequiredService<ZeiterfassungDbContext>();

        var timeEntry1 = new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = userId,
            EntryType = "start",
            TimestampEntry = DateTime.UtcNow.AddHours(-2),
            WorkDate = DateTime.Today,
            Notes = "Start work",
            LocationInfo = new LocationInfo
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m,
                Accuracy = 10.0,
                Address = "Berlin, Germany"
            },
            DeviceInfo = "Test Device"
        };

        var timeEntry2 = new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = userId,
            EntryType = "end",
            TimestampEntry = DateTime.UtcNow,
            WorkDate = DateTime.Today,
            Notes = "End work",
            LocationInfo = new LocationInfo
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m,
                Accuracy = 10.0,
                Address = "Berlin, Germany"
            },
            DeviceInfo = "Test Device"
        };

        context.TimeEntries.AddRange(timeEntry1, timeEntry2);
        await context.SaveChangesAsync();
    }
}