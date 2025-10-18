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
/// Unit Tests für TimeEntryService
/// </summary>
public class TimeEntryServiceTests : IDisposable
{
    private readonly ZeiterfassungDbContext _context;
    private readonly Mock<ILogger<TimeEntryService>> _mockLogger;
    private readonly TimeEntryService _timeEntryService;

    public TimeEntryServiceTests()
    {
        // In-Memory Database für Tests
        var options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;

        _context = new ZeiterfassungDbContext(options);
        _mockLogger = new Mock<ILogger<TimeEntryService>>();
        _timeEntryService = new TimeEntryService(_context, _mockLogger.Object);

        // Test-Daten initialisieren
        SeedTestData();
    }

    private void SeedTestData()
    {
        var user = new User
        {
            Id = "testuser",
            Vorname = "Test",
            Nachname = "User",
            PasswordHash = "hashedpassword",
            Rolle = "user",
            IsActivated = true
        };

        var today = DateTime.Today;
        var timeEntries = new List<TimeEntry>
        {
            new TimeEntry
            {
                Id = "entry1",
                UserId = "testuser",
                EntryType = "start",
                TimestampEntry = today.AddHours(8),
                WorkDate = today,
                LocationInfo = new LocationInfo { Latitude = 52.5200m, Longitude = 13.4050m },
                CreatedAt = DateTime.UtcNow
            },
            new TimeEntry
            {
                Id = "entry2",
                UserId = "testuser",
                EntryType = "pause_start",
                TimestampEntry = today.AddHours(12),
                WorkDate = today,
                LocationInfo = new LocationInfo { Latitude = 52.5200m, Longitude = 13.4050m },
                CreatedAt = DateTime.UtcNow
            },
            new TimeEntry
            {
                Id = "entry3",
                UserId = "testuser",
                EntryType = "pause_end",
                TimestampEntry = today.AddHours(12.5),
                WorkDate = today,
                LocationInfo = new LocationInfo { Latitude = 52.5200m, Longitude = 13.4050m },
                CreatedAt = DateTime.UtcNow
            }
        };

        _context.Users.Add(user);
        _context.TimeEntries.AddRange(timeEntries);
        _context.SaveChanges();
    }

    [Fact]
    public async Task CreateTimeEntryAsync_WithValidStartEntry_ShouldCreateEntry()
    {
        // Arrange
        var request = new CreateTimeEntryRequest
        {
            EntryType = "start",
            Timestamp = DateTime.Today.AddDays(1).AddHours(9),
            Notes = "Test start",
            LocationInfo = new LocationInfoDto
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m,
                Accuracy = 10.0
            },
            DeviceInfo = "Test Device"
        };

        // Act
        var result = await _timeEntryService.CreateTimeEntryAsync(request, "testuser");

        // Assert
        Assert.NotNull(result);
        Assert.Equal("start", result.EntryType);
        Assert.Equal("testuser", result.UserId);
        Assert.Equal("Test start", result.Notes);
        Assert.Equal(52.5200m, result.LocationInfo!.Latitude);
        Assert.Equal(13.4050m, result.LocationInfo.Longitude);
        Assert.Equal("Test Device", result.DeviceInfo);
    }

    [Fact]
    public async Task CreateTimeEntryAsync_WithValidSequence_ShouldCreateEntry()
    {
        // Arrange - Nach pause_end sollte "end" möglich sein
        var request = new CreateTimeEntryRequest
        {
            EntryType = "end",
            Timestamp = DateTime.Today.AddHours(17),
            LocationInfo = new LocationInfoDto
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m
            }
        };

        // Act
        var result = await _timeEntryService.CreateTimeEntryAsync(request, "testuser");

        // Assert
        Assert.NotNull(result);
        Assert.Equal("end", result.EntryType);
    }

    [Fact]
    public async Task CreateTimeEntryAsync_WithInvalidSequence_ShouldThrowException()
    {
        // Arrange - Nach pause_end ist "start" nicht erlaubt
        var request = new CreateTimeEntryRequest
        {
            EntryType = "start",
            Timestamp = DateTime.Today.AddHours(17),
            LocationInfo = new LocationInfoDto
            {
                Latitude = 52.5200m,
                Longitude = 13.4050m
            }
        };

        // Act & Assert
        var exception = await Assert.ThrowsAsync<InvalidOperationException>(
            () => _timeEntryService.CreateTimeEntryAsync(request, "testuser"));
        
        Assert.Contains("nicht erlaubt", exception.Message);
    }

    [Fact]
    public async Task CreateTimeEntryAsync_WithInvalidGpsCoordinates_ShouldThrowException()
    {
        // Arrange
        var request = new CreateTimeEntryRequest
        {
            EntryType = "start",
            Timestamp = DateTime.Today.AddDays(1).AddHours(9),
            LocationInfo = new LocationInfoDto
            {
                Latitude = 200m, // Ungültiger Breitengrad
                Longitude = 13.4050m
            }
        };

        // Act & Assert
        var exception = await Assert.ThrowsAsync<ArgumentException>(
            () => _timeEntryService.CreateTimeEntryAsync(request, "testuser"));
        
        Assert.Contains("GPS-Koordinaten", exception.Message);
    }

    [Fact]
    public async Task CreateTimeEntryAsync_WithMissingLocationInfo_ShouldThrowException()
    {
        // Arrange
        var request = new CreateTimeEntryRequest
        {
            EntryType = "start",
            Timestamp = DateTime.Today.AddDays(1).AddHours(9),
            LocationInfo = null!
        };

        // Act & Assert
        var exception = await Assert.ThrowsAsync<ArgumentException>(
            () => _timeEntryService.CreateTimeEntryAsync(request, "testuser"));
        
        Assert.Contains("Standortinformationen", exception.Message);
    }

    [Fact]
    public async Task GetUserTimeEntriesAsync_WithValidUserId_ShouldReturnEntries()
    {
        // Act
        var result = await _timeEntryService.GetUserTimeEntriesAsync("testuser");
        var entries = result.ToList();

        // Assert
        Assert.Equal(3, entries.Count);
        Assert.All(entries, e => Assert.Equal("testuser", e.UserId));
        
        // Prüfen ob nach Datum und Zeit sortiert
        Assert.Equal("start", entries[0].EntryType);
        Assert.Equal("pause_start", entries[1].EntryType);
        Assert.Equal("pause_end", entries[2].EntryType);
    }

    [Fact]
    public async Task GetUserTimeEntriesAsync_WithDateFilter_ShouldReturnFilteredEntries()
    {
        // Arrange
        var tomorrow = DateTime.Today.AddDays(1);

        // Act
        var result = await _timeEntryService.GetUserTimeEntriesAsync("testuser", tomorrow, tomorrow);
        var entries = result.ToList();

        // Assert
        Assert.Empty(entries); // Keine Einträge für morgen
    }

    [Fact]
    public async Task GetAllTimeEntriesAsync_ShouldReturnAllEntries()
    {
        // Act
        var result = await _timeEntryService.GetAllTimeEntriesAsync();
        var entries = result.ToList();

        // Assert
        Assert.Equal(3, entries.Count);
    }

    [Fact]
    public async Task GetAllTimeEntriesAsync_WithUserFilter_ShouldReturnUserEntries()
    {
        // Act
        var result = await _timeEntryService.GetAllTimeEntriesAsync(userId: "testuser");
        var entries = result.ToList();

        // Assert
        Assert.Equal(3, entries.Count);
        Assert.All(entries, e => Assert.Equal("testuser", e.UserId));
    }

    [Fact]
    public async Task GetTimeEntryByIdAsync_WithValidId_ShouldReturnEntry()
    {
        // Act
        var result = await _timeEntryService.GetTimeEntryByIdAsync("entry1");

        // Assert
        Assert.NotNull(result);
        Assert.Equal("entry1", result.Id);
        Assert.Equal("start", result.EntryType);
    }

    [Fact]
    public async Task GetTimeEntryByIdAsync_WithInvalidId_ShouldReturnNull()
    {
        // Act
        var result = await _timeEntryService.GetTimeEntryByIdAsync("nonexistent");

        // Assert
        Assert.Null(result);
    }

    [Fact]
    public async Task ValidateTimeEntrySequenceAsync_WithValidSequence_ShouldReturnSuccess()
    {
        // Act - Nach pause_end ist "end" erlaubt
        var result = await _timeEntryService.ValidateTimeEntrySequenceAsync("testuser", "end", DateTime.Today.AddHours(17));

        // Assert
        Assert.True(result.IsValid);
        Assert.Empty(result.Errors);
        Assert.NotNull(result.LastEntry);
        Assert.Equal("pause_end", result.LastEntry.EntryType);
    }

    [Fact]
    public async Task ValidateTimeEntrySequenceAsync_WithInvalidSequence_ShouldReturnFailure()
    {
        // Act - Nach pause_end ist "start" nicht erlaubt
        var result = await _timeEntryService.ValidateTimeEntrySequenceAsync("testuser", "start", DateTime.Today.AddHours(17));

        // Assert
        Assert.False(result.IsValid);
        Assert.NotEmpty(result.Errors);
        Assert.Contains("nicht erlaubt", result.ErrorMessage);
    }

    [Fact]
    public async Task ValidateTimeEntrySequenceAsync_WithInvalidEntryType_ShouldReturnFailure()
    {
        // Act
        var result = await _timeEntryService.ValidateTimeEntrySequenceAsync("testuser", "invalid", DateTime.Today.AddHours(17));

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("Ungültiger Eintragstyp", result.ErrorMessage);
    }

    [Fact]
    public async Task ValidateTimeEntrySequenceAsync_WithPastTimestamp_ShouldReturnFailure()
    {
        // Act - Zeitstempel vor dem letzten Eintrag
        var result = await _timeEntryService.ValidateTimeEntrySequenceAsync("testuser", "end", DateTime.Today.AddHours(10));

        // Assert
        Assert.False(result.IsValid);
        Assert.Contains("nach dem letzten Eintrag", result.ErrorMessage);
    }

    [Fact]
    public async Task GetLastTimeEntryAsync_WithValidUser_ShouldReturnLastEntry()
    {
        // Act
        var result = await _timeEntryService.GetLastTimeEntryAsync("testuser", DateTime.Today);

        // Assert
        Assert.NotNull(result);
        Assert.Equal("pause_end", result.EntryType);
        Assert.Equal(DateTime.Today.AddHours(12.5), result.TimestampEntry);
    }

    [Fact]
    public async Task GetLastTimeEntryAsync_WithNoEntries_ShouldReturnNull()
    {
        // Act
        var result = await _timeEntryService.GetLastTimeEntryAsync("testuser", DateTime.Today.AddDays(1));

        // Assert
        Assert.Null(result);
    }

    [Fact]
    public async Task GetTimeEntryStatisticsAsync_WithValidData_ShouldReturnStatistics()
    {
        // Arrange - Füge End-Eintrag hinzu für vollständigen Tag
        var endEntry = new TimeEntry
        {
            Id = "entry4",
            UserId = "testuser",
            EntryType = "end",
            TimestampEntry = DateTime.Today.AddHours(17),
            WorkDate = DateTime.Today,
            LocationInfo = new LocationInfo { Latitude = 52.5200m, Longitude = 13.4050m }
        };
        _context.TimeEntries.Add(endEntry);
        await _context.SaveChangesAsync();

        // Act
        var result = await _timeEntryService.GetTimeEntryStatisticsAsync("testuser", DateTime.Today, DateTime.Today);

        // Assert
        Assert.Equal(4, result.TotalEntries);
        Assert.Equal(1, result.WorkDays);
        Assert.True(result.TotalWorkMinutes > 0);
        Assert.Equal(0, result.IncompleteWorkDays); // Tag ist jetzt vollständig
        Assert.NotNull(result.FirstEntry);
        Assert.NotNull(result.LastEntry);
    }

    [Fact]
    public async Task GetTimeEntryStatisticsAsync_WithNoEntries_ShouldReturnEmptyStatistics()
    {
        // Act
        var result = await _timeEntryService.GetTimeEntryStatisticsAsync("nonexistent", DateTime.Today, DateTime.Today);

        // Assert
        Assert.Equal(0, result.TotalEntries);
        Assert.Equal(0, result.WorkDays);
        Assert.Equal(0, result.TotalWorkMinutes);
        Assert.Null(result.FirstEntry);
        Assert.Null(result.LastEntry);
    }

    public void Dispose()
    {
        _context.Dispose();
    }
}