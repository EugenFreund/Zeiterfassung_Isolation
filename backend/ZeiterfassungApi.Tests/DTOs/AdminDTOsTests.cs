using System.ComponentModel.DataAnnotations;
using System.Text.Json;
using ZeiterfassungApi.DTOs;

namespace ZeiterfassungApi.Tests.DTOs;

public class AdminDTOsTests
{
    [Fact]
    public void CreateUserRequest_WithValidData_ShouldPassValidation()
    {
        // Arrange
        var request = new CreateUserRequest
        {
            FirstName = "Max",
            LastName = "Mustermann",
            Role = "user"
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Theory]
    [InlineData("user")]
    [InlineData("admin")]
    public void CreateUserRequest_WithValidRoles_ShouldPassValidation(string role)
    {
        // Arrange
        var request = new CreateUserRequest
        {
            FirstName = "Max",
            LastName = "Mustermann",
            Role = role
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Theory]
    [InlineData("invalid")]
    [InlineData("USER")] // Case sensitive
    [InlineData("administrator")]
    public void CreateUserRequest_WithInvalidRoles_ShouldFailValidation(string role)
    {
        // Arrange
        var request = new CreateUserRequest
        {
            FirstName = "Max",
            LastName = "Mustermann",
            Role = role
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
    }

    [Theory]
    [InlineData("", "Mustermann")] // Empty FirstName
    [InlineData("Max", "")] // Empty LastName
    [InlineData(null, "Mustermann")] // Null FirstName
    [InlineData("Max", null)] // Null LastName
    public void CreateUserRequest_WithInvalidNames_ShouldFailValidation(string firstName, string lastName)
    {
        // Arrange
        var request = new CreateUserRequest
        {
            FirstName = firstName,
            LastName = lastName,
            Role = "user"
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
    }

    [Fact]
    public void CreateUserRequest_WithTooLongNames_ShouldFailValidation()
    {
        // Arrange
        var longName = new string('A', 101); // 101 characters
        var request = new CreateUserRequest
        {
            FirstName = longName,
            LastName = "Mustermann",
            Role = "user"
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
        validationResults.Should().Contain(vr => vr.ErrorMessage!.Contains("maximal 100 Zeichen"));
    }

    [Fact]
    public void CreateUserRequest_WithTooLongRole_ShouldFailValidation()
    {
        // Arrange
        var longRole = new string('A', 21); // 21 characters
        var request = new CreateUserRequest
        {
            FirstName = "Max",
            LastName = "Mustermann",
            Role = longRole
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
        validationResults.Should().Contain(vr => vr.ErrorMessage!.Contains("maximal 20 Zeichen"));
    }

    [Fact]
    public void UpdateUserRequest_WithValidData_ShouldPassValidation()
    {
        // Arrange
        var request = new UpdateUserRequest
        {
            UserId = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            Role = "admin",
            IsActivated = true
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Theory]
    [InlineData("")]
    [InlineData(null)]
    public void UpdateUserRequest_WithInvalidUserId_ShouldFailValidation(string userId)
    {
        // Arrange
        var request = new UpdateUserRequest
        {
            UserId = userId,
            FirstName = "Max"
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
    }

    [Fact]
    public void ResetPasswordRequest_WithValidData_ShouldPassValidation()
    {
        // Arrange
        var request = new ResetPasswordRequest
        {
            UserId = "user123"
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Theory]
    [InlineData("")]
    [InlineData(null)]
    public void ResetPasswordRequest_WithInvalidUserId_ShouldFailValidation(string userId)
    {
        // Arrange
        var request = new ResetPasswordRequest
        {
            UserId = userId
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
    }

    [Fact]
    public void CreateUserResponse_ShouldSerializeToJsonCorrectly()
    {
        // Arrange
        var response = new CreateUserResponse
        {
            UserId = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            Role = "user",
            TemporaryPassword = "TempPass123",
            CreatedAt = DateTime.UtcNow
        };

        // Act
        var json = JsonSerializer.Serialize(response);
        var deserialized = JsonSerializer.Deserialize<CreateUserResponse>(json);

        // Assert
        deserialized.Should().NotBeNull();
        deserialized!.UserId.Should().Be(response.UserId);
        deserialized.FirstName.Should().Be(response.FirstName);
        deserialized.LastName.Should().Be(response.LastName);
        deserialized.Role.Should().Be(response.Role);
        deserialized.TemporaryPassword.Should().Be(response.TemporaryPassword);
    }

    [Fact]
    public void AdminUserResponse_ShouldSerializeToJsonCorrectly()
    {
        // Arrange
        var response = new AdminUserResponse
        {
            Id = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            FullName = "Max Mustermann",
            Role = "admin",
            IsAdmin = true,
            IsActivated = true,
            PasswordResetRequired = false,
            CreatedAt = DateTime.UtcNow,
            UpdatedAt = DateTime.UtcNow,
            LastLogin = DateTime.UtcNow.AddHours(-1),
            TotalTimeEntries = 42,
            LastTimeEntry = DateTime.UtcNow.AddMinutes(-30)
        };

        // Act
        var json = JsonSerializer.Serialize(response);
        var deserialized = JsonSerializer.Deserialize<AdminUserResponse>(json);

        // Assert
        deserialized.Should().NotBeNull();
        deserialized!.Id.Should().Be(response.Id);
        deserialized.FirstName.Should().Be(response.FirstName);
        deserialized.LastName.Should().Be(response.LastName);
        deserialized.FullName.Should().Be(response.FullName);
        deserialized.Role.Should().Be(response.Role);
        deserialized.IsAdmin.Should().Be(response.IsAdmin);
        deserialized.TotalTimeEntries.Should().Be(response.TotalTimeEntries);
    }

    [Fact]
    public void AdminUserResponse_ShouldHaveCorrectJsonPropertyNames()
    {
        // Arrange
        var response = new AdminUserResponse
        {
            Id = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            Role = "admin",
            IsAdmin = true
        };

        // Act
        var json = JsonSerializer.Serialize(response);

        // Assert
        json.Should().Contain("\"id\":");
        json.Should().Contain("\"firstName\":");
        json.Should().Contain("\"lastName\":");
        json.Should().Contain("\"fullName\":");
        json.Should().Contain("\"role\":");
        json.Should().Contain("\"isAdmin\":");
        json.Should().Contain("\"isActivated\":");
        json.Should().Contain("\"totalTimeEntries\":");
    }

    [Fact]
    public void AdminTimeEntriesRequest_WithValidData_ShouldPassValidation()
    {
        // Arrange
        var request = new AdminTimeEntriesRequest
        {
            UserId = "user123",
            StartDate = DateTime.UtcNow.AddDays(-7),
            EndDate = DateTime.UtcNow,
            EntryType = "start",
            Page = 1,
            PageSize = 25
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Theory]
    [InlineData(0)] // Too low
    [InlineData(101)] // Too high
    public void AdminTimeEntriesRequest_WithInvalidPageSize_ShouldFailValidation(int pageSize)
    {
        // Arrange
        var request = new AdminTimeEntriesRequest
        {
            PageSize = pageSize
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
        validationResults.Should().Contain(vr => vr.ErrorMessage!.Contains("zwischen 1 und 100"));
    }

    [Fact]
    public void AdminDashboardResponse_ShouldSerializeToJsonCorrectly()
    {
        // Arrange
        var response = new AdminDashboardResponse
        {
            TotalUsers = 10,
            ActiveUsers = 8,
            TotalTimeEntries = 150,
            TodayTimeEntries = 25,
            UsersNeedingPasswordReset = 2,
            RecentActivity = new List<RecentActivityItem>
            {
                new RecentActivityItem
                {
                    Type = "user_created",
                    UserId = "user123",
                    UserName = "Max Mustermann",
                    Description = "Neuer Benutzer erstellt",
                    Timestamp = DateTime.UtcNow
                }
            }
        };

        // Act
        var json = JsonSerializer.Serialize(response);
        var deserialized = JsonSerializer.Deserialize<AdminDashboardResponse>(json);

        // Assert
        deserialized.Should().NotBeNull();
        deserialized!.TotalUsers.Should().Be(response.TotalUsers);
        deserialized.ActiveUsers.Should().Be(response.ActiveUsers);
        deserialized.RecentActivity.Should().HaveCount(1);
        deserialized.RecentActivity[0].Type.Should().Be("user_created");
    }

    [Fact]
    public void RecentActivityItem_ShouldSerializeToJsonCorrectly()
    {
        // Arrange
        var activity = new RecentActivityItem
        {
            Type = "password_reset",
            UserId = "user123",
            UserName = "Max Mustermann",
            Description = "Passwort zurückgesetzt",
            Timestamp = DateTime.UtcNow
        };

        // Act
        var json = JsonSerializer.Serialize(activity);
        var deserialized = JsonSerializer.Deserialize<RecentActivityItem>(json);

        // Assert
        deserialized.Should().NotBeNull();
        deserialized!.Type.Should().Be(activity.Type);
        deserialized.UserId.Should().Be(activity.UserId);
        deserialized.UserName.Should().Be(activity.UserName);
        deserialized.Description.Should().Be(activity.Description);
    }

    private static List<ValidationResult> ValidateModel(object model)
    {
        var validationResults = new List<ValidationResult>();
        var validationContext = new ValidationContext(model);
        Validator.TryValidateObject(model, validationContext, validationResults, true);
        return validationResults;
    }
}
