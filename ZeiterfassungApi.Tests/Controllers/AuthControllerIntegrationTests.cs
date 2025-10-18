using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.EntityFrameworkCore;
using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Tests.Controllers;

/// <summary>
/// Integrationstests für AuthController
/// </summary>
public class AuthControllerIntegrationTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly WebApplicationFactory<Program> _factory;
    private readonly HttpClient _client;

    public AuthControllerIntegrationTests(WebApplicationFactory<Program> factory)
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
                    options.UseInMemoryDatabase("TestDb_Auth");
                });
            });
        });

        _client = _factory.CreateClient();
    }

    [Fact]
    public async Task VerifyUser_WithValidCredentials_ReturnsSuccess()
    {
        // Arrange
        await SeedTestUser();
        var request = new VerifyUserRequest
        {
            FirstName = "Test",
            LastName = "User",
            InitialPassword = "TempPass123!"
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/auth/verify", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<object>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Message.Should().Contain("erfolgreich verifiziert");
    }

    [Fact]
    public async Task VerifyUser_WithInvalidCredentials_ReturnsBadRequest()
    {
        // Arrange
        await SeedTestUser();
        var request = new VerifyUserRequest
        {
            FirstName = "Test",
            LastName = "User",
            InitialPassword = "WrongPassword"
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/auth/verify", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.BadRequest);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<object>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeFalse();
    }

    [Fact]
    public async Task Login_WithValidCredentials_ReturnsTokenAndUserInfo()
    {
        // Arrange
        await SeedActivatedUser();
        var request = new UserLoginRequest
        {
            FirstName = "Active",
            LastName = "User",
            Password = "SecurePass123!"
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/auth/login", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<LoginResponse>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Token.Should().NotBeNullOrEmpty();
        result.UserId.Should().NotBeNullOrEmpty();
        result.Vorname.Should().Be("Active");
        result.Nachname.Should().Be("User");
    }

    [Fact]
    public async Task Login_WithInvalidCredentials_ReturnsUnauthorized()
    {
        // Arrange
        await SeedActivatedUser();
        var request = new UserLoginRequest
        {
            FirstName = "Active",
            LastName = "User",
            Password = "WrongPassword"
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/auth/login", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.Unauthorized);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<object>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeFalse();
    }

    [Fact]
    public async Task SetPassword_WithValidData_ReturnsSuccess()
    {
        // Arrange
        var userId = await SeedTestUser();
        var request = new SetPasswordRequest
        {
            UserId = userId,
            NewPassword = "NewSecurePass123!"
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/auth/set-password", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.OK);
        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<ApiResponse<object>>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });
        
        result.Should().NotBeNull();
        result!.Success.Should().BeTrue();
        result.Message.Should().Contain("erfolgreich gesetzt");
    }

    [Fact]
    public async Task SetPassword_WithInvalidUserId_ReturnsBadRequest()
    {
        // Arrange
        var request = new SetPasswordRequest
        {
            UserId = "nonexistent-user-id",
            NewPassword = "NewSecurePass123!"
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/auth/set-password", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.BadRequest);
    }

    [Theory]
    [InlineData("", "Test", "TempPass123!")] // Empty FirstName
    [InlineData("Test", "", "TempPass123!")] // Empty LastName
    [InlineData("Test", "User", "")] // Empty Password
    public async Task VerifyUser_WithInvalidInput_ReturnsBadRequest(string firstName, string lastName, string password)
    {
        // Arrange
        var request = new VerifyUserRequest
        {
            FirstName = firstName,
            LastName = lastName,
            InitialPassword = password
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/auth/verify", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.BadRequest);
    }

    [Theory]
    [InlineData("weak")] // Too short
    [InlineData("nouppercaseornumbers")] // No uppercase or numbers
    [InlineData("NOLOWERCASEORNUMBERS")] // No lowercase or numbers
    [InlineData("NoNumbers")] // No numbers
    public async Task SetPassword_WithWeakPassword_ReturnsBadRequest(string weakPassword)
    {
        // Arrange
        var userId = await SeedTestUser();
        var request = new SetPasswordRequest
        {
            UserId = userId,
            NewPassword = weakPassword
        };

        // Act
        var response = await _client.PostAsJsonAsync("/api/auth/set-password", request);

        // Assert
        response.StatusCode.Should().Be(HttpStatusCode.BadRequest);
    }

    private async Task<string> SeedTestUser()
    {
        using var scope = _factory.Services.CreateScope();
        var context = scope.ServiceProvider.GetRequiredService<ZeiterfassungDbContext>();
        
        await context.Database.EnsureCreatedAsync();
        
        // Clear existing data
        context.Users.RemoveRange(context.Users);
        await context.SaveChangesAsync();

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Test",
            Nachname = "User",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("TempPass123!"),
            Rolle = "user",
            IsActivated = true,
            PasswordResetRequired = true
        };

        context.Users.Add(user);
        await context.SaveChangesAsync();
        
        return user.Id;
    }

    private async Task<string> SeedActivatedUser()
    {
        using var scope = _factory.Services.CreateScope();
        var context = scope.ServiceProvider.GetRequiredService<ZeiterfassungDbContext>();
        
        await context.Database.EnsureCreatedAsync();
        
        // Clear existing data
        context.Users.RemoveRange(context.Users);
        await context.SaveChangesAsync();

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Active",
            Nachname = "User",
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("SecurePass123!"),
            Rolle = "user",
            IsActivated = true,
            PasswordResetRequired = false
        };

        context.Users.Add(user);
        await context.SaveChangesAsync();
        
        return user.Id;
    }
}