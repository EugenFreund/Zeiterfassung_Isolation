using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Models;
using ZeiterfassungApi.Services.Implementations;

namespace ZeiterfassungApi.Tests.Services;

/// <summary>
/// Unit Tests für UserService
/// </summary>
public class UserServiceTests : IDisposable
{
    private readonly ZeiterfassungDbContext _context;
    private readonly Mock<ILogger<UserService>> _mockLogger;
    private readonly UserService _userService;

    public UserServiceTests()
    {
        // In-Memory Database für Tests
        var options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;

        _context = new ZeiterfassungDbContext(options);
        _mockLogger = new Mock<ILogger<UserService>>();
        var mockAuditService = new Mock<ZeiterfassungApi.Services.Interfaces.IAuditLoggingService>();
        _userService = new UserService(_context, _mockLogger.Object, mockAuditService.Object);

        // Test-Daten initialisieren
        SeedTestData();
    }

    private void SeedTestData()
    {
        var users = new List<User>
        {
            new User
            {
                Id = "user1",
                FirstName = "Max",
                LastName = "Mustermann",
                PasswordHash = "hashedpassword1",
                Role = "user",
                IsActivated = true,
                CreatedAt = DateTime.UtcNow.AddDays(-10)
            },
            new User
            {
                Id = "user2",
                FirstName = "Anna",
                LastName = "Schmidt",
                PasswordHash = "hashedpassword2",
                Role = "admin",
                IsActivated = true,
                CreatedAt = DateTime.UtcNow.AddDays(-5)
            },
            new User
            {
                Id = "user3",
                FirstName = "Peter",
                LastName = "Müller",
                PasswordHash = "hashedpassword3",
                Role = "user",
                IsActivated = false,
                PasswordResetRequired = true,
                CreatedAt = DateTime.UtcNow.AddDays(-1)
            }
        };

        _context.Users.AddRange(users);
        _context.SaveChanges();
    }

    [Fact]
    public async Task GetAllUsersAsync_ShouldReturnAllUsers_OrderedByName()
    {
        // Act
        var result = await _userService.GetAllUsersAsync();
        var users = result.ToList();

        // Assert
        Assert.Equal(3, users.Count);
        Assert.Equal("Peter", users[0].FirstName); // Müller kommt vor Mustermann
        Assert.Equal("Max", users[1].FirstName); // Mustermann kommt vor Schmidt
        Assert.Equal("Anna", users[2].FirstName); // Schmidt kommt zuletzt
    }

    [Fact]
    public async Task CreateUserAsync_WithValidData_ShouldCreateUser()
    {
        // Arrange
        var request = new CreateUserRequest
        {
            FirstName = "Test",
            LastName = "User",
            Role = "user"
        };

        // Act
        var result = await _userService.CreateUserAsync(request);

        // Assert
        Assert.NotNull(result);
        Assert.Equal("Test", result.FirstName);
        Assert.Equal("User", result.LastName);
        Assert.Equal("user", result.Role);
        Assert.NotEmpty(result.UserId);
        Assert.NotEmpty(result.TemporaryPassword);

        // Prüfen ob Benutzer in Datenbank erstellt wurde
        var createdUser = await _context.Users.FindAsync(result.UserId);
        Assert.NotNull(createdUser);
        Assert.Equal("Test", createdUser.FirstName);
        Assert.Equal("User", createdUser.LastName);
        Assert.False(createdUser.IsActivated);
        Assert.True(createdUser.PasswordResetRequired);
    }

    [Fact]
    public async Task CreateUserAsync_WithDuplicateName_ShouldThrowException()
    {
        // Arrange
        var request = new CreateUserRequest
        {
            FirstName = "Max",
            LastName = "Mustermann", // Bereits existierender Benutzer
            Role = "user"
        };

        // Act & Assert
        var exception = await Assert.ThrowsAsync<InvalidOperationException>(
            () => _userService.CreateUserAsync(request));
        
        Assert.Contains("existiert bereits", exception.Message);
    }

    [Fact]
    public async Task CreateUserAsync_WithEmptyName_ShouldThrowException()
    {
        // Arrange
        var request = new CreateUserRequest
        {
            FirstName = "",
            LastName = "Test",
            Role = "user"
        };

        // Act & Assert
        var exception = await Assert.ThrowsAsync<ArgumentException>(
            () => _userService.CreateUserAsync(request));
        
        Assert.Contains("erforderlich", exception.Message);
    }

    [Fact]
    public async Task ResetUserPasswordAsync_WithValidUserId_ShouldResetPassword()
    {
        // Arrange
        var userId = "user1";

        // Act
        var result = await _userService.ResetUserPasswordAsync(userId);

        // Assert
        Assert.NotNull(result);
        Assert.Equal(userId, result.UserId);
        Assert.Equal("Max", result.FirstName);
        Assert.Equal("Mustermann", result.LastName);
        Assert.NotEmpty(result.TemporaryPassword);
        Assert.True(result.ResetAt > DateTime.UtcNow.AddMinutes(-1));

        // Prüfen ob Benutzer aktualisiert wurde
        var updatedUser = await _context.Users.FindAsync(userId);
        Assert.NotNull(updatedUser);
        Assert.True(updatedUser.PasswordResetRequired);
        Assert.False(updatedUser.IsActivated);
        Assert.NotNull(updatedUser.PasswordResetAt);
    }

    [Fact]
    public async Task ResetUserPasswordAsync_WithInvalidUserId_ShouldThrowException()
    {
        // Arrange
        var invalidUserId = "nonexistent";

        // Act & Assert
        var exception = await Assert.ThrowsAsync<InvalidOperationException>(
            () => _userService.ResetUserPasswordAsync(invalidUserId));
        
        Assert.Contains("nicht gefunden", exception.Message);
    }

    [Fact]
    public async Task GetUserByNameAsync_WithValidName_ShouldReturnUser()
    {
        // Act
        var result = await _userService.GetUserByNameAsync("Max", "Mustermann");

        // Assert
        Assert.NotNull(result);
        Assert.Equal("user1", result.Id);
        Assert.Equal("Max", result.FirstName);
        Assert.Equal("Mustermann", result.LastName);
    }

    [Fact]
    public async Task GetUserByNameAsync_WithInvalidName_ShouldReturnNull()
    {
        // Act
        var result = await _userService.GetUserByNameAsync("Nonexistent", "User");

        // Assert
        Assert.Null(result);
    }

    [Fact]
    public async Task GetUserByNameAsync_WithEmptyName_ShouldReturnNull()
    {
        // Act
        var result = await _userService.GetUserByNameAsync("", "Mustermann");

        // Assert
        Assert.Null(result);
    }

    [Fact]
    public async Task GetUserByIdAsync_WithValidId_ShouldReturnUser()
    {
        // Act
        var result = await _userService.GetUserByIdAsync("user1");

        // Assert
        Assert.NotNull(result);
        Assert.Equal("user1", result.Id);
        Assert.Equal("Max", result.FirstName);
    }

    [Fact]
    public async Task GetUserByIdAsync_WithInvalidId_ShouldReturnNull()
    {
        // Act
        var result = await _userService.GetUserByIdAsync("nonexistent");

        // Assert
        Assert.Null(result);
    }

    [Fact]
    public async Task UserExistsAsync_WithExistingUser_ShouldReturnTrue()
    {
        // Act
        var result = await _userService.UserExistsAsync("Max", "Mustermann");

        // Assert
        Assert.True(result);
    }

    [Fact]
    public async Task UserExistsAsync_WithNonExistingUser_ShouldReturnFalse()
    {
        // Act
        var result = await _userService.UserExistsAsync("Nonexistent", "User");

        // Assert
        Assert.False(result);
    }

    [Fact]
    public async Task UpdateUserAsync_WithValidData_ShouldUpdateUser()
    {
        // Arrange
        var request = new UpdateUserRequest
        {
            UserId = "user1",
            FirstName = "Maximilian",
            Role = "admin",
            IsActivated = false
        };

        // Act
        var result = await _userService.UpdateUserAsync(request);

        // Assert
        Assert.NotNull(result);
        Assert.Equal("Maximilian", result.FirstName);
        Assert.Equal("admin", result.Role);
        Assert.False(result.IsActivated);

        // Prüfen ob Änderungen in Datenbank gespeichert wurden
        var updatedUser = await _context.Users.FindAsync("user1");
        Assert.NotNull(updatedUser);
        Assert.Equal("Maximilian", updatedUser.FirstName);
        Assert.Equal("admin", updatedUser.Role);
    }

    [Fact]
    public async Task UpdateUserAsync_WithDuplicateName_ShouldThrowException()
    {
        // Arrange
        var request = new UpdateUserRequest
        {
            UserId = "user1",
            FirstName = "Anna",
            LastName = "Schmidt" // Name von user2
        };

        // Act & Assert
        var exception = await Assert.ThrowsAsync<InvalidOperationException>(
            () => _userService.UpdateUserAsync(request));
        
        Assert.Contains("existiert bereits", exception.Message);
    }

    [Fact]
    public async Task UpdateUserAsync_WithInvalidUserId_ShouldReturnNull()
    {
        // Arrange
        var request = new UpdateUserRequest
        {
            UserId = "nonexistent",
            FirstName = "Test"
        };

        // Act
        var result = await _userService.UpdateUserAsync(request);

        // Assert
        Assert.Null(result);
    }

    public void Dispose()
    {
        _context.Dispose();
    }
}
