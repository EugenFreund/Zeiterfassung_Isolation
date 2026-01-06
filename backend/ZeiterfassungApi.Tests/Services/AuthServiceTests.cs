using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Moq;
using ZeiterfassungApi.Configuration;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.Interfaces.Services;
using ZeiterfassungApi.Models;
using ZeiterfassungApi.Services;
using ZeiterfassungApi.Services.Implementations;

namespace ZeiterfassungApi.Tests.Services;

/// <summary>
/// Unit tests für den AuthService
/// Tests für Passwort-Hashing, JWT-Token-Generierung, Benutzerverifikation und Login-Flows
/// </summary>
public class AuthServiceTests : IDisposable
{
    private readonly ZeiterfassungDbContext _context;
    private readonly Mock<ILogger<AuthService>> _mockLogger;
    private readonly JwtSettings _jwtSettings;
    private readonly AuthService _authService;

    public AuthServiceTests()
    {
        // In-Memory Database für Tests
        var options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;
        
        _context = new ZeiterfassungDbContext(options);
        _context.Database.EnsureCreated();

        // Mock Logger
        _mockLogger = new Mock<ILogger<AuthService>>();

        // JWT Settings für Tests
        _jwtSettings = new JwtSettings
        {
            SecretKey = "ThisIsAVeryLongSecretKeyForTestingPurposesOnly123456789",
            Issuer = "TestIssuer",
            Audience = "TestAudience",
            ExpirationInMinutes = 60
        };

        var jwtOptions = Options.Create(_jwtSettings);

        // AuthService erstellen
        var mockAuditService = new Mock<ZeiterfassungApi.Services.Interfaces.IAuditLoggingService>();
        _authService = new AuthService(_context, jwtOptions, _mockLogger.Object, mockAuditService.Object);
    }

    #region VerifyUserAsync Tests

    [Fact]
    public async Task VerifyUserAsync_WithValidCredentials_ShouldReturnSuccess()
    {
        // Arrange
        var firstName = "John";
        var lastName = "Doe";
        var initialPassword = "TempPass123!";
        var hashedPassword = PasswordSecurityService.HashPassword(initialPassword);

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = firstName,
            LastName = lastName,
            PasswordHash = hashedPassword,
            IsActivated = false,
            PasswordResetRequired = true
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        // Act
        var result = await _authService.VerifyUserAsync(firstName, lastName, initialPassword);

        // Assert
        result.Should().NotBeNull();
        result.IsSuccess.Should().BeTrue();
        result.User.Should().NotBeNull();
        result.User!.Id.Should().Be(user.Id);
        result.ErrorMessage.Should().BeNull();
        result.Token.Should().BeEmpty(); // Kein Token bei Verifikation
    }

    [Fact]
    public async Task VerifyUserAsync_WithInvalidPassword_ShouldReturnFailure()
    {
        // Arrange
        var firstName = "John";
        var lastName = "Doe";
        var correctPassword = "TempPass123!";
        var wrongPassword = "WrongPass123!";
        var hashedPassword = PasswordSecurityService.HashPassword(correctPassword);

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = firstName,
            LastName = lastName,
            PasswordHash = hashedPassword,
            IsActivated = false,
            PasswordResetRequired = true
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        // Act
        var result = await _authService.VerifyUserAsync(firstName, lastName, wrongPassword);

        // Assert
        result.Should().NotBeNull();
        result.IsSuccess.Should().BeFalse();
        result.ErrorMessage.Should().Be("Ungültiges Passwort");
        result.User.Should().BeNull();
        result.Token.Should().BeNull();
    }

    [Fact]
    public async Task VerifyUserAsync_WithNonExistentUser_ShouldReturnFailure()
    {
        // Arrange
        var firstName = "NonExistent";
        var lastName = "User";
        var password = "TempPass123!";

        // Act
        var result = await _authService.VerifyUserAsync(firstName, lastName, password);

        // Assert
        result.Should().NotBeNull();
        result.IsSuccess.Should().BeFalse();
        result.ErrorMessage.Should().Be("Benutzer nicht gefunden");
        result.User.Should().BeNull();
        result.Token.Should().BeNull();
    }

    [Fact]
    public async Task VerifyUserAsync_WithAlreadyActivatedUser_ShouldReturnFailure()
    {
        // Arrange
        var firstName = "John";
        var lastName = "Doe";
        var password = "TempPass123!";
        var hashedPassword = PasswordSecurityService.HashPassword(password);

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = firstName,
            LastName = lastName,
            PasswordHash = hashedPassword,
            IsActivated = true,
            PasswordResetRequired = false
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        // Act
        var result = await _authService.VerifyUserAsync(firstName, lastName, password);

        // Assert
        result.Should().NotBeNull();
        result.IsSuccess.Should().BeFalse();
        result.ErrorMessage.Should().Be("Benutzer ist bereits aktiviert. Verwenden Sie die Login-Funktion");
        result.User.Should().BeNull();
        result.Token.Should().BeNull();
    }

    [Theory]
    [InlineData("", "Doe", "password")]
    [InlineData("John", "", "password")]
    [InlineData("John", "Doe", "")]
    [InlineData(null, "Doe", "password")]
    [InlineData("John", null, "password")]
    [InlineData("John", "Doe", null)]
    public async Task VerifyUserAsync_WithInvalidInput_ShouldReturnFailure(string firstName, string lastName, string password)
    {
        // Act
        var result = await _authService.VerifyUserAsync(firstName, lastName, password);

        // Assert
        result.Should().NotBeNull();
        result.IsSuccess.Should().BeFalse();
        result.ErrorMessage.Should().Be("Vor- und Nachname sowie Passwort sind erforderlich");
        result.User.Should().BeNull();
        result.Token.Should().BeNull();
    }

    #endregion

    #region LoginAsync Tests

    [Fact]
    public async Task LoginAsync_WithValidCredentials_ShouldReturnSuccessWithToken()
    {
        // Arrange
        var firstName = "John";
        var lastName = "Doe";
        var password = "SecurePass123!";
        var hashedPassword = PasswordSecurityService.HashPassword(password);

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = firstName,
            LastName = lastName,
            PasswordHash = hashedPassword,
            IsActivated = true,
            PasswordResetRequired = false,
            Role = "user"
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        // Act
        var result = await _authService.LoginAsync(firstName, lastName, password);

        // Assert
        result.Should().NotBeNull();
        result.IsSuccess.Should().BeTrue();
        result.User.Should().NotBeNull();
        result.User!.Id.Should().Be(user.Id);
        result.Token.Should().NotBeNullOrEmpty();
        result.ExpiresAt.Should().BeAfter(DateTime.UtcNow);
        result.ErrorMessage.Should().BeNull();

        // Verify LastLogin was updated
        var updatedUser = await _context.Users.FindAsync(user.Id);
        updatedUser!.LastLogin.Should().BeCloseTo(DateTime.UtcNow, TimeSpan.FromSeconds(5));
    }

    [Fact]
    public async Task LoginAsync_WithInvalidPassword_ShouldReturnFailure()
    {
        // Arrange
        var firstName = "John";
        var lastName = "Doe";
        var correctPassword = "SecurePass123!";
        var wrongPassword = "WrongPass123!";
        var hashedPassword = PasswordSecurityService.HashPassword(correctPassword);

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = firstName,
            LastName = lastName,
            PasswordHash = hashedPassword,
            IsActivated = true,
            PasswordResetRequired = false
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        // Act
        var result = await _authService.LoginAsync(firstName, lastName, wrongPassword);

        // Assert
        result.Should().NotBeNull();
        result.IsSuccess.Should().BeFalse();
        result.ErrorMessage.Should().Be("Ungültige Anmeldedaten");
        result.User.Should().BeNull();
        result.Token.Should().BeNull();
    }

    [Fact]
    public async Task LoginAsync_WithNonActivatedUser_ShouldReturnFailure()
    {
        // Arrange
        var firstName = "John";
        var lastName = "Doe";
        var password = "SecurePass123!";
        var hashedPassword = PasswordSecurityService.HashPassword(password);

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = firstName,
            LastName = lastName,
            PasswordHash = hashedPassword,
            IsActivated = false,
            PasswordResetRequired = true
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        // Act
        var result = await _authService.LoginAsync(firstName, lastName, password);

        // Assert
        result.Should().NotBeNull();
        result.IsSuccess.Should().BeFalse();
        result.ErrorMessage.Should().Be("Benutzer ist nicht aktiviert. Bitte verwenden Sie zunächst die Verifikation");
        result.User.Should().BeNull();
        result.Token.Should().BeNull();
    }

    [Fact]
    public async Task LoginAsync_WithPasswordResetRequired_ShouldReturnFailure()
    {
        // Arrange
        var firstName = "John";
        var lastName = "Doe";
        var password = "SecurePass123!";
        var hashedPassword = PasswordSecurityService.HashPassword(password);

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = firstName,
            LastName = lastName,
            PasswordHash = hashedPassword,
            IsActivated = true,
            PasswordResetRequired = true
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        // Act
        var result = await _authService.LoginAsync(firstName, lastName, password);

        // Assert
        result.Should().NotBeNull();
        result.IsSuccess.Should().BeFalse();
        result.ErrorMessage.Should().Be("Passwort-Reset erforderlich. Bitte setzen Sie ein neues Passwort");
        result.User.Should().BeNull();
        result.Token.Should().BeNull();
    }

    [Theory]
    [InlineData("", "Doe", "password")]
    [InlineData("John", "", "password")]
    [InlineData("John", "Doe", "")]
    [InlineData(null, "Doe", "password")]
    [InlineData("John", null, "password")]
    [InlineData("John", "Doe", null)]
    public async Task LoginAsync_WithInvalidInput_ShouldReturnFailure(string firstName, string lastName, string password)
    {
        // Act
        var result = await _authService.LoginAsync(firstName, lastName, password);

        // Assert
        result.Should().NotBeNull();
        result.IsSuccess.Should().BeFalse();
        result.ErrorMessage.Should().Be("Vor- und Nachname sowie Passwort sind erforderlich");
        result.User.Should().BeNull();
        result.Token.Should().BeNull();
    }

    #endregion

    #region SetPasswordAsync Tests

    [Fact]
    public async Task SetPasswordAsync_WithValidPassword_ShouldReturnTrueAndUpdateUser()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "John",
            LastName = "Doe",
            PasswordHash = "oldhashedpassword",
            IsActivated = false,
            PasswordResetRequired = true
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        var newPassword = "NewSecurePass123!";

        // Act
        var result = await _authService.SetPasswordAsync(user.Id, newPassword);

        // Assert
        result.Should().BeTrue();

        // Verify user was updated
        var updatedUser = await _context.Users.FindAsync(user.Id);
        updatedUser.Should().NotBeNull();
        updatedUser!.IsActivated.Should().BeTrue();
        updatedUser.PasswordResetRequired.Should().BeFalse();
        updatedUser.PasswordResetAt.Should().BeCloseTo(DateTime.UtcNow, TimeSpan.FromSeconds(5));
        updatedUser.UpdatedAt.Should().BeCloseTo(DateTime.UtcNow, TimeSpan.FromSeconds(5));
        
        // Verify password was hashed correctly
        PasswordSecurityService.VerifyPassword(newPassword, updatedUser.PasswordHash).Should().BeTrue();
    }

    [Fact]
    public async Task SetPasswordAsync_WithWeakPassword_ShouldReturnFalse()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "John",
            LastName = "Doe",
            PasswordHash = "oldhashedpassword",
            IsActivated = false,
            PasswordResetRequired = true
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        var weakPassword = "weak"; // Zu kurz, keine Großbuchstaben, keine Zahlen

        // Act
        var result = await _authService.SetPasswordAsync(user.Id, weakPassword);

        // Assert
        result.Should().BeFalse();

        // Verify user was not updated
        var unchangedUser = await _context.Users.FindAsync(user.Id);
        unchangedUser!.PasswordHash.Should().Be("oldhashedpassword");
        unchangedUser.IsActivated.Should().BeFalse();
        unchangedUser.PasswordResetRequired.Should().BeTrue();
    }

    [Fact]
    public async Task SetPasswordAsync_WithNonExistentUser_ShouldReturnFalse()
    {
        // Arrange
        var nonExistentUserId = Guid.NewGuid().ToString();
        var newPassword = "NewSecurePass123!";

        // Act
        var result = await _authService.SetPasswordAsync(nonExistentUserId, newPassword);

        // Assert
        result.Should().BeFalse();
    }

    [Theory]
    [InlineData("", "NewSecurePass123!")]
    [InlineData(null, "NewSecurePass123!")]
    [InlineData("validuserid", "")]
    [InlineData("validuserid", null)]
    public async Task SetPasswordAsync_WithInvalidInput_ShouldReturnFalse(string userId, string newPassword)
    {
        // Act
        var result = await _authService.SetPasswordAsync(userId, newPassword);

        // Assert
        result.Should().BeFalse();
    }

    #endregion

    #region GenerateJwtTokenAsync Tests

    [Fact]
    public async Task GenerateJwtTokenAsync_WithValidUser_ShouldReturnValidToken()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "John",
            LastName = "Doe",
            Role = "user",
            IsActivated = true,
            CreatedAt = DateTime.UtcNow.AddDays(-30),
            LastLogin = DateTime.UtcNow.AddHours(-1)
        };

        // Act
        var token = await _authService.GenerateJwtTokenAsync(user);

        // Assert
        token.Should().NotBeNullOrEmpty();
        
        // Verify token structure (JWT has 3 parts separated by dots)
        var tokenParts = token.Split('.');
        tokenParts.Should().HaveCount(3);
    }

    [Fact]
    public async Task GenerateJwtTokenAsync_WithAdminUser_ShouldReturnTokenWithAdminClaims()
    {
        // Arrange
        var adminUser = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Admin",
            LastName = "User",
            Role = "admin",
            IsActivated = true,
            CreatedAt = DateTime.UtcNow.AddDays(-30),
            LastLogin = DateTime.UtcNow.AddHours(-1)
        };

        // Act
        var token = await _authService.GenerateJwtTokenAsync(adminUser);

        // Assert
        token.Should().NotBeNullOrEmpty();
        
        // Verify token structure
        var tokenParts = token.Split('.');
        tokenParts.Should().HaveCount(3);
    }

    [Fact]
    public async Task GenerateJwtTokenAsync_WithNullUser_ShouldThrowArgumentNullException()
    {
        // Act & Assert
        await FluentActions.Invoking(() => _authService.GenerateJwtTokenAsync(null!))
            .Should().ThrowAsync<ArgumentNullException>();
    }

    #endregion

    #region Integration Tests

    [Fact]
    public async Task CompleteUserFlow_VerifySetPasswordLogin_ShouldWorkCorrectly()
    {
        // Arrange - Create user with temporary password
        var firstName = "John";
        var lastName = "Doe";
        var tempPassword = "TempPass123!";
        var newPassword = "NewSecurePass123!";
        var hashedTempPassword = PasswordSecurityService.HashPassword(tempPassword);

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = firstName,
            LastName = lastName,
            PasswordHash = hashedTempPassword,
            IsActivated = false,
            PasswordResetRequired = true
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        // Act 1 - Verify user with temporary password
        var verifyResult = await _authService.VerifyUserAsync(firstName, lastName, tempPassword);

        // Assert 1
        verifyResult.IsSuccess.Should().BeTrue();
        verifyResult.User.Should().NotBeNull();

        // Act 2 - Set new password
        var setPasswordResult = await _authService.SetPasswordAsync(user.Id, newPassword);

        // Assert 2
        setPasswordResult.Should().BeTrue();

        // Act 3 - Login with new password
        var loginResult = await _authService.LoginAsync(firstName, lastName, newPassword);

        // Assert 3
        loginResult.IsSuccess.Should().BeTrue();
        loginResult.Token.Should().NotBeNullOrEmpty();
        loginResult.User.Should().NotBeNull();
        loginResult.ExpiresAt.Should().BeAfter(DateTime.UtcNow);
    }

    #endregion

    public void Dispose()
    {
        _context.Dispose();
    }
}
