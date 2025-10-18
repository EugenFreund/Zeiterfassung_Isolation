using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.Models;
using ZeiterfassungApi.Services.Implementations;

namespace ZeiterfassungApi.Tests.Services;

/// <summary>
/// Unit Tests für BusinessValidationService
/// </summary>
public class BusinessValidationServiceTests : IDisposable
{
    private readonly ZeiterfassungDbContext _context;
    private readonly Mock<ILogger<BusinessValidationService>> _mockLogger;
    private readonly BusinessValidationService _validationService;

    public BusinessValidationServiceTests()
    {
        // In-Memory Database für Tests
        var options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;

        _context = new ZeiterfassungDbContext(options);
        _mockLogger = new Mock<ILogger<BusinessValidationService>>();
        _validationService = new BusinessValidationService(_context, _mockLogger.Object);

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
                Vorname = "Max",
                Nachname = "Mustermann",
                PasswordHash = "hashedpassword",
                Rolle = "user",
                IsActivated = true
            },
            new User
            {
                Id = "user2",
                Vorname = "Anna",
                Nachname = "Schmidt",
                PasswordHash = "hashedpassword",
                Rolle = "user",
                IsActivated = true
            }
        };

        var today = DateTime.Today;
        var timeEntries = new List<TimeEntry>
        {
            new TimeEntry
            {
                Id = "entry1",
                UserId = "user1",
                EntryType = "start",
                TimestampEntry = today.AddHours(8),
                WorkDate = today,
                LocationInfo = new LocationInfo { Latitude = 52.5200m, Longitude = 13.4050m }
            },
            new TimeEntry
            {
                Id = "entry2",
                UserId = "user1",
                EntryType = "pause_start",
                TimestampEntry = today.AddHours(12),
                WorkDate = today,
                LocationInfo = new LocationInfo { Latitude = 52.5200m, Longitude = 13.4050m }
            }
        };

        _context.Users.AddRange(users);
        _context.TimeEntries.AddRange(timeEntries);
        _context.SaveChanges();
    }

    [Fact]
    public async Task ValidateTimeEntrySequenceAsync_WithValidSequence_ShouldReturnSuccess()
    {
        // Act - Nach pause_start ist pause_end erlaubt
        var result = await _validationService.ValidateTimeEntrySequenceAsync(
            "user1", "pause_end", DateTime.Today.AddHours(13), DateTime.Today);

        // Assert
        Assert.True(result.IsValid);
        Assert.Empty(result.Errors);
    }

    [Fact]
    public async Task ValidateTimeEntrySequenceAsync_WithInvalidSequence_ShouldReturnFailure()
    {
        // Act - Nach pause_start ist start nicht erlaubt
        var result = await _validationService.ValidateTimeEntrySequenceAsync(
            "user1", "start", DateTime.Today.AddHours(13), DateTime.Today);

        // Assert
        Assert.False(result.IsValid);
        Assert.NotEmpty(result.Errors);
        Assert.Contains("nicht erlaubt", result.ErrorMessage);
    }

    [Fact]
    public async Task ValidateTimeEntrySequenceAsync_WithFutureTimestamp_ShouldReturnFailure()
    {
        // Act
        var result = await _validationService.ValidateTimeEntrySequenceAsync(
            "user1", "pause_end", DateTime.UtcNow.AddHours(1), DateTime.Today);

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("Zukunft", result.ErrorMessage);
    }

    [Fact]
    public async Task ValidateTimeEntrySequenceAsync_WithOldTimestamp_ShouldReturnWarning()
    {
        // Act
        var result = await _validationService.ValidateTimeEntrySequenceAsync(
            "user1", "pause_end", DateTime.UtcNow.AddDays(-10), DateTime.Today.AddDays(-10));

        // Assert
        Assert.True(result.IsValid); // Warnung, aber gültig
        Assert.NotEmpty(result.Warnings);
        Assert.Contains("Vergangenheit", result.WarningMessage);
    }

    [Fact]
    public async Task ValidateTimeEntrySequenceAsync_WithPastTimestamp_ShouldReturnFailure()
    {
        // Act - Zeitstempel vor dem letzten Eintrag
        var result = await _validationService.ValidateTimeEntrySequenceAsync(
            "user1", "pause_end", DateTime.Today.AddHours(10), DateTime.Today);

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("nach dem letzten Eintrag", result.ErrorMessage);
    }

    [Fact]
    public async Task ValidateTimeEntrySequenceAsync_WithFirstEntryNotStart_ShouldReturnFailure()
    {
        // Act - Für neuen Benutzer ohne Einträge
        var result = await _validationService.ValidateTimeEntrySequenceAsync(
            "user2", "end", DateTime.Today.AddHours(17), DateTime.Today);

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("erste Eintrag", result.ErrorMessage);
    }

    [Fact]
    public async Task ValidateUserDuplicateAsync_WithExistingUser_ShouldReturnFailure()
    {
        // Act
        var result = await _validationService.ValidateUserDuplicateAsync("Max", "Mustermann");

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("existiert bereits", result.ErrorMessage);
        Assert.True(result.AdditionalInfo.ContainsKey("existingUserId"));
    }

    [Fact]
    public async Task ValidateUserDuplicateAsync_WithNewUser_ShouldReturnSuccess()
    {
        // Act
        var result = await _validationService.ValidateUserDuplicateAsync("Test", "User");

        // Assert
        Assert.True(result.IsValid);
        Assert.Empty(result.Errors);
    }

    [Fact]
    public async Task ValidateUserDuplicateAsync_WithExcludedUser_ShouldReturnSuccess()
    {
        // Act - Benutzer mit eigener ID ausschließen (für Updates)
        var result = await _validationService.ValidateUserDuplicateAsync("Max", "Mustermann", "user1");

        // Assert
        Assert.True(result.IsValid);
        Assert.Empty(result.Errors);
    }

    [Fact]
    public async Task ValidateUserDuplicateAsync_WithEmptyName_ShouldReturnFailure()
    {
        // Act
        var result = await _validationService.ValidateUserDuplicateAsync("", "Mustermann");

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("erforderlich", result.ErrorMessage);
    }

    [Fact]
    public void ValidateGpsCoordinates_WithValidCoordinates_ShouldReturnSuccess()
    {
        // Act
        var result = _validationService.ValidateGpsCoordinates(52.5200m, 13.4050m, 10.0);

        // Assert
        Assert.True(result.IsValid);
        Assert.Empty(result.Errors);
    }

    [Fact]
    public void ValidateGpsCoordinates_WithInvalidLatitude_ShouldReturnFailure()
    {
        // Act
        var result = _validationService.ValidateGpsCoordinates(100m, 13.4050m);

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("Breitengrad", result.ErrorMessage);
    }

    [Fact]
    public void ValidateGpsCoordinates_WithInvalidLongitude_ShouldReturnFailure()
    {
        // Act
        var result = _validationService.ValidateGpsCoordinates(52.5200m, 200m);

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("Längengrad", result.ErrorMessage);
    }

    [Fact]
    public void ValidateGpsCoordinates_WithZeroCoordinates_ShouldReturnWarning()
    {
        // Act
        var result = _validationService.ValidateGpsCoordinates(0m, 0m);

        // Assert
        Assert.True(result.IsValid); // Warnung, aber gültig
        Assert.NotEmpty(result.Warnings);
        Assert.Contains("(0,0)", result.WarningMessage);
    }

    [Fact]
    public void ValidateGpsCoordinates_WithPoorAccuracy_ShouldReturnWarning()
    {
        // Act
        var result = _validationService.ValidateGpsCoordinates(52.5200m, 13.4050m, 2000.0);

        // Assert
        Assert.True(result.IsValid);
        Assert.NotEmpty(result.Warnings);
        Assert.Contains("ungenau", result.WarningMessage);
    }

    [Fact]
    public void ValidateGpsCoordinates_WithNegativeAccuracy_ShouldReturnFailure()
    {
        // Act
        var result = _validationService.ValidateGpsCoordinates(52.5200m, 13.4050m, -10.0);

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("negativ", result.ErrorMessage);
    }

    [Fact]
    public void ValidateGpsCoordinates_OutsideEurope_ShouldReturnWarning()
    {
        // Act - Koordinaten in den USA
        var result = _validationService.ValidateGpsCoordinates(40.7128m, -74.0060m);

        // Assert
        Assert.True(result.IsValid);
        Assert.NotEmpty(result.Warnings);
        Assert.Contains("außerhalb Europas", result.WarningMessage);
    }

    [Fact]
    public async Task CreateAuditLogAsync_ShouldLogAuditInformation()
    {
        // Act
        await _validationService.CreateAuditLogAsync("USER_CREATED", "admin1", "user3", "Test user creation", "192.168.1.1");

        // Assert
        // Prüfen ob Logger aufgerufen wurde (Mock-Verifikation)
        _mockLogger.Verify(
            x => x.Log(
                LogLevel.Warning,
                It.IsAny<EventId>(),
                It.Is<It.IsAnyType>((v, t) => v.ToString()!.Contains("AUDIT")),
                It.IsAny<Exception>(),
                It.IsAny<Func<It.IsAnyType, Exception?, string>>()),
            Times.Once);
    }

    [Fact]
    public async Task ValidateTimeEntryOverlapAsync_WithNoOverlap_ShouldReturnSuccess()
    {
        // Act
        var result = await _validationService.ValidateTimeEntryOverlapAsync(
            "user1", DateTime.Today.AddHours(18), DateTime.Today.AddHours(19));

        // Assert
        Assert.True(result.IsValid);
        Assert.Empty(result.Errors);
    }

    [Fact]
    public async Task ValidateTimeEntryOverlapAsync_WithOverlap_ShouldReturnFailure()
    {
        // Act - Überlappung mit existierendem Eintrag um 8:00
        var result = await _validationService.ValidateTimeEntryOverlapAsync(
            "user1", DateTime.Today.AddHours(7), DateTime.Today.AddHours(9));

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("überschneidet", result.ErrorMessage);
    }

    [Fact]
    public async Task ValidateTimeEntryOverlapAsync_WithInvalidTimeRange_ShouldReturnFailure()
    {
        // Act - Startzeit nach Endzeit
        var result = await _validationService.ValidateTimeEntryOverlapAsync(
            "user1", DateTime.Today.AddHours(10), DateTime.Today.AddHours(9));

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("vor der Endzeit", result.ErrorMessage);
    }

    [Fact]
    public async Task ValidateBusinessRulesAsync_WithWeekendWork_ShouldReturnWarning()
    {
        // Arrange - Samstag
        var saturday = DateTime.Today.AddDays(6 - (int)DateTime.Today.DayOfWeek);

        // Act
        var result = await _validationService.ValidateBusinessRulesAsync("user1", "start", saturday.AddHours(9));

        // Assert
        Assert.True(result.IsValid);
        Assert.NotEmpty(result.Warnings);
        Assert.Contains("Wochenende", result.WarningMessage);
    }

    [Fact]
    public async Task ValidateBusinessRulesAsync_WithNightWork_ShouldReturnWarning()
    {
        // Act - Nachtarbeit um 23:00
        var result = await _validationService.ValidateBusinessRulesAsync("user1", "start", DateTime.Today.AddHours(23));

        // Assert
        Assert.True(result.IsValid);
        Assert.NotEmpty(result.Warnings);
        Assert.Contains("außerhalb der regulären", result.WarningMessage);
    }

    public void Dispose()
    {
        _context.Dispose();
    }
}