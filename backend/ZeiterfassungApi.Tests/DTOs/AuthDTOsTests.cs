using System.ComponentModel.DataAnnotations;
using System.Text.Json;
using ZeiterfassungApi.DTOs;

namespace ZeiterfassungApi.Tests.DTOs;

public class AuthDTOsTests
{
    [Fact]
    public void VerifyUserRequest_WithValidData_ShouldPassValidation()
    {
        // Arrange
        var request = new VerifyUserRequest
        {
            FirstName = "Max",
            LastName = "Mustermann",
            InitialPassword = "TempPass123"
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Theory]
    [InlineData("", "Mustermann", "TempPass123")] // Empty FirstName
    [InlineData("Max", "", "TempPass123")] // Empty LastName
    [InlineData("Max", "Mustermann", "")] // Empty InitialPassword
    [InlineData(null, "Mustermann", "TempPass123")] // Null FirstName
    [InlineData("Max", null, "TempPass123")] // Null LastName
    [InlineData("Max", "Mustermann", null)] // Null InitialPassword
    public void VerifyUserRequest_WithInvalidData_ShouldFailValidation(string firstName, string lastName, string initialPassword)
    {
        // Arrange
        var request = new VerifyUserRequest
        {
            FirstName = firstName,
            LastName = lastName,
            InitialPassword = initialPassword
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
    }

    [Fact]
    public void VerifyUserRequest_WithTooLongNames_ShouldFailValidation()
    {
        // Arrange
        var longName = new string('A', 101); // 101 characters
        var request = new VerifyUserRequest
        {
            FirstName = longName,
            LastName = "Mustermann",
            InitialPassword = "TempPass123"
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
        validationResults.Should().Contain(vr => vr.ErrorMessage!.Contains("maximal 100 Zeichen"));
    }

    [Fact]
    public void LoginRequest_WithValidData_ShouldPassValidation()
    {
        // Arrange
        var request = new LoginRequest
        {
            FirstName = "Max",
            LastName = "Mustermann",
            Password = "SecurePass123"
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Theory]
    [InlineData("1234567")] // Too short (7 characters)
    [InlineData("12345678")] // No uppercase
    [InlineData("ABCDEFGH")] // No lowercase
    [InlineData("Abcdefgh")] // No numbers
    [InlineData("")] // Empty
    [InlineData(null)] // Null
    public void SetPasswordRequest_WithInvalidPassword_ShouldFailValidation(string password)
    {
        // Arrange
        var request = new SetPasswordRequest
        {
            UserId = "user123",
            NewPassword = password
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
    }

    [Theory]
    [InlineData("Abcdef12")] // Valid: 8 chars, mixed case, numbers
    [InlineData("MySecurePass123")] // Valid: longer password
    [InlineData("Test1234")] // Valid: minimum requirements
    public void SetPasswordRequest_WithValidPassword_ShouldPassValidation(string password)
    {
        // Arrange
        var request = new SetPasswordRequest
        {
            UserId = "user123",
            NewPassword = password
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Fact]
    public void AuthResponse_ShouldSerializeToJsonCorrectly()
    {
        // Arrange
        var response = new AuthResponse
        {
            Token = "jwt-token-here",
            Profile = new UserProfile
            {
                Id = "user123",
                FirstName = "Max",
                LastName = "Mustermann",
                FullName = "Max Mustermann",
                Role = "user",
                IsAdmin = false,
                IsActivated = true,
                LastLogin = DateTime.UtcNow
            },
            ExpiresAt = DateTime.UtcNow.AddHours(1)
        };

        // Act
        var json = JsonSerializer.Serialize(response);
        var deserialized = JsonSerializer.Deserialize<AuthResponse>(json);

        // Assert
        deserialized.Should().NotBeNull();
        deserialized!.Token.Should().Be(response.Token);
        deserialized.Profile.FirstName.Should().Be(response.Profile.FirstName);
        deserialized.Profile.LastName.Should().Be(response.Profile.LastName);
        deserialized.Profile.Role.Should().Be(response.Profile.Role);
        deserialized.Profile.IsAdmin.Should().Be(response.Profile.IsAdmin);
    }

    [Fact]
    public void UserProfile_ShouldHaveCorrectJsonPropertyNames()
    {
        // Arrange
        var profile = new UserProfile
        {
            Id = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            FullName = "Max Mustermann",
            Role = "admin",
            IsAdmin = true,
            IsActivated = true
        };

        // Act
        var json = JsonSerializer.Serialize(profile);

        // Assert
        json.Should().Contain("\"id\":");
        json.Should().Contain("\"firstName\":");
        json.Should().Contain("\"lastName\":");
        json.Should().Contain("\"fullName\":");
        json.Should().Contain("\"role\":");
        json.Should().Contain("\"isAdmin\":");
        json.Should().Contain("\"isActivated\":");
    }

    [Fact]
    public void ApiResponse_ShouldSerializeGenericTypeCorrectly()
    {
        // Arrange
        var response = new ApiResponse<UserProfile>
        {
            Success = true,
            Data = new UserProfile
            {
                Id = "user123",
                FirstName = "Max",
                LastName = "Mustermann",
                Role = "user"
            },
            Message = "Success"
        };

        // Act
        var json = JsonSerializer.Serialize(response);
        var deserialized = JsonSerializer.Deserialize<ApiResponse<UserProfile>>(json);

        // Assert
        deserialized.Should().NotBeNull();
        deserialized!.Success.Should().BeTrue();
        deserialized.Data.Should().NotBeNull();
        deserialized.Data!.FirstName.Should().Be("Max");
        deserialized.Message.Should().Be("Success");
    }

    private static List<ValidationResult> ValidateModel(object model)
    {
        var validationResults = new List<ValidationResult>();
        var validationContext = new ValidationContext(model);
        Validator.TryValidateObject(model, validationContext, validationResults, true);
        return validationResults;
    }
}
