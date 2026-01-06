using System.ComponentModel.DataAnnotations;
using System.Text.Json;
using ZeiterfassungApi.DTOs;

namespace ZeiterfassungApi.Tests.DTOs;

public class TimeTrackingDTOsTests
{
    [Fact]
    public void CreateTimeEntryRequest_WithValidData_ShouldPassValidation()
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
                Accuracy = 10.5
            },
            DeviceInfo = "iPhone 12"
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Theory]
    [InlineData("start")]
    [InlineData("end")]
    [InlineData("pause_start")]
    [InlineData("pause_end")]
    public void CreateTimeEntryRequest_WithValidEntryTypes_ShouldPassValidation(string entryType)
    {
        // Arrange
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
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Theory]
    [InlineData("invalid")]
    [InlineData("START")] // Case sensitive
    [InlineData("pause")]
    [InlineData("")]
    [InlineData(null)]
    public void CreateTimeEntryRequest_WithInvalidEntryTypes_ShouldFailValidation(string entryType)
    {
        // Arrange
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
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
    }

    [Fact]
    public void CreateTimeEntryRequest_WithTooLongNotes_ShouldFailValidation()
    {
        // Arrange
        var longNotes = new string('A', 501); // 501 characters
        var request = new CreateTimeEntryRequest
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            Notes = longNotes,
            LocationInfo = new LocationInfoDto
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m
            }
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
        validationResults.Should().Contain(vr => vr.ErrorMessage!.Contains("maximal 500 Zeichen"));
    }

    [Fact]
    public void CreateTimeEntryRequest_WithTooLongDeviceInfo_ShouldFailValidation()
    {
        // Arrange
        var longDeviceInfo = new string('A', 201); // 201 characters
        var request = new CreateTimeEntryRequest
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            DeviceInfo = longDeviceInfo,
            LocationInfo = new LocationInfoDto
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m
            }
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().NotBeEmpty();
        validationResults.Should().Contain(vr => vr.ErrorMessage!.Contains("maximal 200 Zeichen"));
    }

    [Theory]
    [InlineData(-91, 0)] // Latitude too low
    [InlineData(91, 0)] // Latitude too high
    [InlineData(0, -181)] // Longitude too low
    [InlineData(0, 181)] // Longitude too high
    public void LocationInfoDto_WithInvalidCoordinates_ShouldFailValidation(decimal latitude, decimal longitude)
    {
        // Arrange
        var locationInfo = new LocationInfoDto
        {
            Latitude = latitude,
            Longitude = longitude
        };

        // Act
        var validationResults = ValidateModel(locationInfo);

        // Assert
        validationResults.Should().NotBeEmpty();
    }

    [Theory]
    [InlineData(-90, -180)] // Valid minimum values
    [InlineData(90, 180)] // Valid maximum values
    [InlineData(52.5200, 13.4050)] // Valid Berlin coordinates
    [InlineData(0, 0)] // Valid equator/prime meridian
    public void LocationInfoDto_WithValidCoordinates_ShouldPassValidation(decimal latitude, decimal longitude)
    {
        // Arrange
        var locationInfo = new LocationInfoDto
        {
            Latitude = latitude,
            Longitude = longitude
        };

        // Act
        var validationResults = ValidateModel(locationInfo);

        // Assert
        validationResults.Should().BeEmpty();
    }

    [Fact]
    public void LocationInfoDto_WithNegativeAccuracy_ShouldFailValidation()
    {
        // Arrange
        var locationInfo = new LocationInfoDto
        {
            Latitude = 52.5200m,
            Longitude = 13.4050m,
            Accuracy = -5.0
        };

        // Act
        var validationResults = ValidateModel(locationInfo);

        // Assert
        validationResults.Should().NotBeEmpty();
        validationResults.Should().Contain(vr => vr.ErrorMessage!.Contains("positiv"));
    }

    [Fact]
    public void LocationInfoDto_WithTooLongAddress_ShouldFailValidation()
    {
        // Arrange
        var longAddress = new string('A', 201); // 201 characters
        var locationInfo = new LocationInfoDto
        {
            Latitude = 52.5200m,
            Longitude = 13.4050m,
            Address = longAddress
        };

        // Act
        var validationResults = ValidateModel(locationInfo);

        // Assert
        validationResults.Should().NotBeEmpty();
        validationResults.Should().Contain(vr => vr.ErrorMessage!.Contains("maximal 200 Zeichen"));
    }

    [Fact]
    public void TimeEntryResponse_ShouldSerializeToJsonCorrectly()
    {
        // Arrange
        var response = new TimeEntryResponse
        {
            Id = "entry123",
            UserId = "user123",
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            WorkDate = DateTime.UtcNow.Date,
            Notes = "Test entry",
            LocationInfo = new LocationInfoDto
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m,
                Accuracy = 10.5,
                Address = "Berlin, Germany"
            },
            DeviceInfo = "iPhone 12",
            CreatedAt = DateTime.UtcNow,
            UpdatedAt = DateTime.UtcNow,
            UserFirstName = "Max",
            UserLastName = "Mustermann"
        };

        // Act
        var json = JsonSerializer.Serialize(response);
        var deserialized = JsonSerializer.Deserialize<TimeEntryResponse>(json);

        // Assert
        deserialized.Should().NotBeNull();
        deserialized!.Id.Should().Be(response.Id);
        deserialized.EntryType.Should().Be(response.EntryType);
        deserialized.LocationInfo.Should().NotBeNull();
        deserialized.LocationInfo!.Latitude.Should().Be(response.LocationInfo.Latitude);
        deserialized.LocationInfo.Longitude.Should().Be(response.LocationInfo.Longitude);
    }

    [Fact]
    public void TimeEntryResponse_ShouldHaveCorrectJsonPropertyNames()
    {
        // Arrange
        var response = new TimeEntryResponse
        {
            Id = "entry123",
            UserId = "user123",
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            WorkDate = DateTime.UtcNow.Date
        };

        // Act
        var json = JsonSerializer.Serialize(response);

        // Assert
        json.Should().Contain("\"id\":");
        json.Should().Contain("\"userId\":");
        json.Should().Contain("\"entryType\":");
        json.Should().Contain("\"timestamp\":");
        json.Should().Contain("\"workDate\":");
    }

    [Fact]
    public void TimeEntriesResponse_ShouldSerializeCorrectly()
    {
        // Arrange
        var response = new TimeEntriesResponse
        {
            Success = true,
            TimeEntries = new List<TimeEntryResponse>
            {
                new TimeEntryResponse
                {
                    Id = "entry1",
                    EntryType = "start",
                    Timestamp = DateTime.UtcNow
                }
            },
            TotalCount = 1,
            Message = "Success"
        };

        // Act
        var json = JsonSerializer.Serialize(response);
        var deserialized = JsonSerializer.Deserialize<TimeEntriesResponse>(json);

        // Assert
        deserialized.Should().NotBeNull();
        deserialized!.Success.Should().BeTrue();
        deserialized.TimeEntries.Should().HaveCount(1);
        deserialized.TotalCount.Should().Be(1);
        deserialized.Message.Should().Be("Success");
    }

    [Fact]
    public void GetTimeEntriesRequest_WithValidData_ShouldPassValidation()
    {
        // Arrange
        var request = new GetTimeEntriesRequest
        {
            StartDate = DateTime.UtcNow.AddDays(-7),
            EndDate = DateTime.UtcNow,
            UserId = "user123"
        };

        // Act
        var validationResults = ValidateModel(request);

        // Assert
        validationResults.Should().BeEmpty();
    }

    private static List<ValidationResult> ValidateModel(object model)
    {
        var validationResults = new List<ValidationResult>();
        var validationContext = new ValidationContext(model);
        Validator.TryValidateObject(model, validationContext, validationResults, true);
        return validationResults;
    }
}
