using AutoMapper;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Models;
using ZeiterfassungApi.Profiles;

namespace ZeiterfassungApi.Tests.Profiles;

public class MappingProfileTests
{
    private readonly IMapper _mapper;

    public MappingProfileTests()
    {
        var configuration = new MapperConfiguration(cfg =>
        {
            cfg.AddProfile<MappingProfile>();
        });
        
        _mapper = configuration.CreateMapper();
    }

    [Fact]
    public void MappingProfile_ShouldBeValid()
    {
        // Act & Assert
        _mapper.ConfigurationProvider.AssertConfigurationIsValid();
    }

    [Fact]
    public void User_To_UserProfile_ShouldMapCorrectly()
    {
        // Arrange
        var user = new User
        {
            Id = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            Role = "admin",
            IsActivated = true,
            LastLogin = DateTime.UtcNow.AddHours(-1)
        };

        // Act
        var userProfile = _mapper.Map<UserProfile>(user);

        // Assert
        userProfile.Should().NotBeNull();
        userProfile.Id.Should().Be(user.Id);
        userProfile.FirstName.Should().Be(user.FirstName);
        userProfile.LastName.Should().Be(user.LastName);
        userProfile.FullName.Should().Be($"{user.FirstName} {user.LastName}");
        userProfile.Role.Should().Be(user.Role);
        userProfile.IsAdmin.Should().BeTrue();
        userProfile.IsActivated.Should().Be(user.IsActivated);
        userProfile.LastLogin.Should().Be(user.LastLogin);
    }

    [Fact]
    public void User_To_AdminUserResponse_ShouldMapCorrectly()
    {
        // Arrange
        var user = new User
        {
            Id = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            Role = "user",
            IsActivated = true,
            PasswordResetRequired = false,
            CreatedAt = DateTime.UtcNow.AddDays(-30),
            UpdatedAt = DateTime.UtcNow.AddHours(-1),
            LastLogin = DateTime.UtcNow.AddMinutes(-30),
            PasswordResetAt = DateTime.UtcNow.AddDays(-10),
            TimeEntries = new List<TimeEntry>
            {
                new TimeEntry { Timestamp = DateTime.UtcNow.AddHours(-2) },
                new TimeEntry { Timestamp = DateTime.UtcNow.AddHours(-1) }
            }
        };

        // Act
        var adminUserResponse = _mapper.Map<AdminUserResponse>(user);

        // Assert
        adminUserResponse.Should().NotBeNull();
        adminUserResponse.Id.Should().Be(user.Id);
        adminUserResponse.FirstName.Should().Be(user.FirstName);
        adminUserResponse.LastName.Should().Be(user.LastName);
        adminUserResponse.FullName.Should().Be($"{user.FirstName} {user.LastName}");
        adminUserResponse.Role.Should().Be(user.Role);
        adminUserResponse.IsAdmin.Should().BeFalse();
        adminUserResponse.IsActivated.Should().Be(user.IsActivated);
        adminUserResponse.PasswordResetRequired.Should().Be(user.PasswordResetRequired);
        adminUserResponse.CreatedAt.Should().Be(user.CreatedAt);
        adminUserResponse.UpdatedAt.Should().Be(user.UpdatedAt);
        adminUserResponse.LastLogin.Should().Be(user.LastLogin);
        adminUserResponse.PasswordResetAt.Should().Be(user.PasswordResetAt);
        adminUserResponse.TotalTimeEntries.Should().Be(2);
        adminUserResponse.LastTimeEntry.Should().Be(user.TimeEntries.Max(te => te.Timestamp));
    }

    [Fact]
    public void CreateUserRequest_To_User_ShouldMapCorrectly()
    {
        // Arrange
        var request = new CreateUserRequest
        {
            FirstName = "Max",
            LastName = "Mustermann",
            Role = "admin"
        };

        // Act
        var user = _mapper.Map<User>(request);

        // Assert
        user.Should().NotBeNull();
        user.FirstName.Should().Be(request.FirstName);
        user.LastName.Should().Be(request.LastName);
        user.Role.Should().Be(request.Role);
        user.Id.Should().NotBeNullOrEmpty();
        user.IsActivated.Should().BeFalse();
        user.PasswordResetRequired.Should().BeTrue();
        user.CreatedAt.Should().BeCloseTo(DateTime.UtcNow, TimeSpan.FromSeconds(5));
        user.UpdatedAt.Should().BeCloseTo(DateTime.UtcNow, TimeSpan.FromSeconds(5));
    }

    [Fact]
    public void User_To_CreateUserResponse_ShouldMapCorrectly()
    {
        // Arrange
        var user = new User
        {
            Id = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            Role = "user",
            CreatedAt = DateTime.UtcNow
        };

        // Act
        var response = _mapper.Map<CreateUserResponse>(user);

        // Assert
        response.Should().NotBeNull();
        response.UserId.Should().Be(user.Id);
        response.FirstName.Should().Be(user.FirstName);
        response.LastName.Should().Be(user.LastName);
        response.Role.Should().Be(user.Role);
        response.CreatedAt.Should().Be(user.CreatedAt);
        // TemporaryPassword should be ignored and set manually in service
    }

    [Fact]
    public void User_To_ResetPasswordResponse_ShouldMapCorrectly()
    {
        // Arrange
        var user = new User
        {
            Id = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            PasswordResetAt = DateTime.UtcNow
        };

        // Act
        var response = _mapper.Map<ResetPasswordResponse>(user);

        // Assert
        response.Should().NotBeNull();
        response.UserId.Should().Be(user.Id);
        response.FirstName.Should().Be(user.FirstName);
        response.LastName.Should().Be(user.LastName);
        response.ResetAt.Should().Be(user.PasswordResetAt.Value);
        response.Message.Should().Be($"Passwort für {user.FirstName} {user.LastName} wurde zurückgesetzt");
        // TemporaryPassword should be ignored and set manually in service
    }

    [Fact]
    public void CreateTimeEntryRequest_To_TimeEntry_ShouldMapCorrectly()
    {
        // Arrange
        var request = new CreateTimeEntryRequest
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            Notes = "Starting work",
            LocationInfo = new LocationInfoDto
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m,
                Accuracy = 10.5,
                Address = "Berlin, Germany"
            },
            DeviceInfo = "iPhone 12"
        };

        // Act
        var timeEntry = _mapper.Map<TimeEntry>(request);

        // Assert
        timeEntry.Should().NotBeNull();
        timeEntry.Id.Should().NotBeNullOrEmpty();
        timeEntry.EntryType.Should().Be(request.EntryType);
        timeEntry.Timestamp.Should().Be(request.Timestamp);
        timeEntry.WorkDate.Should().Be(request.Timestamp.Date);
        timeEntry.Notes.Should().Be(request.Notes);
        timeEntry.DeviceInfo.Should().Be(request.DeviceInfo);
        timeEntry.CreatedAt.Should().BeCloseTo(DateTime.UtcNow, TimeSpan.FromSeconds(5));
        timeEntry.UpdatedAt.Should().BeCloseTo(DateTime.UtcNow, TimeSpan.FromSeconds(5));
        
        timeEntry.LocationInfo.Should().NotBeNull();
        timeEntry.LocationInfo!.Latitude.Should().Be(request.LocationInfo.Latitude);
        timeEntry.LocationInfo.Longitude.Should().Be(request.LocationInfo.Longitude);
        timeEntry.LocationInfo.Accuracy.Should().Be(request.LocationInfo.Accuracy);
        timeEntry.LocationInfo.Address.Should().Be(request.LocationInfo.Address);
    }

    [Fact]
    public void TimeEntry_To_TimeEntryResponse_ShouldMapCorrectly()
    {
        // Arrange
        var timeEntry = new TimeEntry
        {
            Id = "entry123",
            UserId = "user123",
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            WorkDate = DateTime.UtcNow.Date,
            Notes = "Starting work",
            LocationInfo = new LocationInfo
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m,
                Accuracy = 10.5,
                Address = "Berlin, Germany"
            },
            DeviceInfo = "iPhone 12",
            CreatedAt = DateTime.UtcNow.AddMinutes(-5),
            UpdatedAt = DateTime.UtcNow,
            User = new User
            {
                FirstName = "Max",
                LastName = "Mustermann"
            }
        };

        // Act
        var response = _mapper.Map<TimeEntryResponse>(timeEntry);

        // Assert
        response.Should().NotBeNull();
        response.Id.Should().Be(timeEntry.Id);
        response.UserId.Should().Be(timeEntry.UserId);
        response.EntryType.Should().Be(timeEntry.EntryType);
        response.Timestamp.Should().Be(timeEntry.Timestamp);
        response.WorkDate.Should().Be(timeEntry.WorkDate);
        response.Notes.Should().Be(timeEntry.Notes);
        response.DeviceInfo.Should().Be(timeEntry.DeviceInfo);
        response.CreatedAt.Should().Be(timeEntry.CreatedAt);
        response.UpdatedAt.Should().Be(timeEntry.UpdatedAt);
        response.UserFirstName.Should().Be(timeEntry.User.FirstName);
        response.UserLastName.Should().Be(timeEntry.User.LastName);
        
        response.LocationInfo.Should().NotBeNull();
        response.LocationInfo!.Latitude.Should().Be(timeEntry.LocationInfo.Latitude);
        response.LocationInfo.Longitude.Should().Be(timeEntry.LocationInfo.Longitude);
        response.LocationInfo.Accuracy.Should().Be(timeEntry.LocationInfo.Accuracy);
        response.LocationInfo.Address.Should().Be(timeEntry.LocationInfo.Address);
    }

    [Fact]
    public void LocationInfo_To_LocationInfoDto_ShouldMapBidirectionally()
    {
        // Arrange
        var locationInfo = new LocationInfo
        {
            Latitude = 52.5200m,
            Longitude = 13.4050m,
            Accuracy = 10.5,
            Address = "Berlin, Germany"
        };

        // Act
        var dto = _mapper.Map<LocationInfoDto>(locationInfo);
        var backToModel = _mapper.Map<LocationInfo>(dto);

        // Assert
        dto.Should().NotBeNull();
        dto.Latitude.Should().Be(locationInfo.Latitude);
        dto.Longitude.Should().Be(locationInfo.Longitude);
        dto.Accuracy.Should().Be(locationInfo.Accuracy);
        dto.Address.Should().Be(locationInfo.Address);

        backToModel.Should().NotBeNull();
        backToModel.Latitude.Should().Be(locationInfo.Latitude);
        backToModel.Longitude.Should().Be(locationInfo.Longitude);
        backToModel.Accuracy.Should().Be(locationInfo.Accuracy);
        backToModel.Address.Should().Be(locationInfo.Address);
    }



    [Fact]
    public void User_WithNoTimeEntries_ShouldMapToAdminUserResponse()
    {
        // Arrange
        var user = new User
        {
            Id = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            Role = "user",
            TimeEntries = new List<TimeEntry>() // Empty collection
        };

        // Act
        var adminUserResponse = _mapper.Map<AdminUserResponse>(user);

        // Assert
        adminUserResponse.Should().NotBeNull();
        adminUserResponse.TotalTimeEntries.Should().Be(0);
        adminUserResponse.LastTimeEntry.Should().BeNull();
    }

    [Fact]
    public void User_WithNullTimeEntries_ShouldMapToAdminUserResponse()
    {
        // Arrange
        var user = new User
        {
            Id = "user123",
            FirstName = "Max",
            LastName = "Mustermann",
            Role = "user",
            TimeEntries = null! // Null collection
        };

        // Act
        var adminUserResponse = _mapper.Map<AdminUserResponse>(user);

        // Assert
        adminUserResponse.Should().NotBeNull();
        adminUserResponse.TotalTimeEntries.Should().Be(0);
        adminUserResponse.LastTimeEntry.Should().BeNull();
    }
}
