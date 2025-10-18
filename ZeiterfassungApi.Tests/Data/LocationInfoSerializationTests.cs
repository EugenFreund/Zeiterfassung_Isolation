using Microsoft.EntityFrameworkCore;
using System.Text.Json;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Tests.Data;

/// <summary>
/// Spezielle Tests für die JSON-Serialisierung von LocationInfo
/// </summary>
public class LocationInfoSerializationTests : IDisposable
{
    private readonly ZeiterfassungDbContext _context;

    public LocationInfoSerializationTests()
    {
        var options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;
        
        _context = new ZeiterfassungDbContext(options);
        _context.Database.EnsureCreated();
    }

    [Fact]
    public async Task LocationInfo_ShouldSerializeComplexDecimalValues()
    {
        // Arrange
        var user = CreateTestUser();
        var locationInfo = new LocationInfo
        {
            Latitude = 52.520008123456789m,
            Longitude = 13.404954987654321m,
            Accuracy = 3.14159,
            Address = "Brandenburger Tor, Berlin"
        };

        var timeEntry = CreateTestTimeEntry(user.Id, locationInfo);

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        var retrievedEntry = await _context.TimeEntries
            .FirstOrDefaultAsync(te => te.Id == timeEntry.Id);

        // Assert
        retrievedEntry.Should().NotBeNull();
        retrievedEntry!.LocationInfo.Should().NotBeNull();
        retrievedEntry.LocationInfo!.Latitude.Should().Be(locationInfo.Latitude);
        retrievedEntry.LocationInfo.Longitude.Should().Be(locationInfo.Longitude);
        retrievedEntry.LocationInfo.Accuracy.Should().Be(locationInfo.Accuracy);
        retrievedEntry.LocationInfo.Address.Should().Be(locationInfo.Address);
    }

    [Fact]
    public async Task LocationInfo_ShouldHandleSpecialCharactersInAddress()
    {
        // Arrange
        var user = CreateTestUser();
        var locationInfo = new LocationInfo
        {
            Latitude = 48.8566m,
            Longitude = 2.3522m,
            Accuracy = 10.0,
            Address = "Café de l'Opéra, 123 Rue de la Paix, 75001 Paris, France 🇫🇷"
        };

        var timeEntry = CreateTestTimeEntry(user.Id, locationInfo);

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        var retrievedEntry = await _context.TimeEntries
            .FirstOrDefaultAsync(te => te.Id == timeEntry.Id);

        // Assert
        retrievedEntry.Should().NotBeNull();
        retrievedEntry!.LocationInfo.Should().NotBeNull();
        retrievedEntry.LocationInfo!.Address.Should().Be(locationInfo.Address);
    }

    [Fact]
    public async Task LocationInfo_ShouldHandleEmptyAddress()
    {
        // Arrange
        var user = CreateTestUser();
        var locationInfo = new LocationInfo
        {
            Latitude = 40.7128m,
            Longitude = -74.0060m,
            Accuracy = 5.0,
            Address = ""
        };

        var timeEntry = CreateTestTimeEntry(user.Id, locationInfo);

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        var retrievedEntry = await _context.TimeEntries
            .FirstOrDefaultAsync(te => te.Id == timeEntry.Id);

        // Assert
        retrievedEntry.Should().NotBeNull();
        retrievedEntry!.LocationInfo.Should().NotBeNull();
        retrievedEntry.LocationInfo!.Address.Should().Be("");
    }

    [Fact]
    public async Task LocationInfo_ShouldHandleNullAccuracy()
    {
        // Arrange
        var user = CreateTestUser();
        var locationInfo = new LocationInfo
        {
            Latitude = 51.5074m,
            Longitude = -0.1278m,
            Accuracy = null,
            Address = "London, UK"
        };

        var timeEntry = CreateTestTimeEntry(user.Id, locationInfo);

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        var retrievedEntry = await _context.TimeEntries
            .FirstOrDefaultAsync(te => te.Id == timeEntry.Id);

        // Assert
        retrievedEntry.Should().NotBeNull();
        retrievedEntry!.LocationInfo.Should().NotBeNull();
        retrievedEntry.LocationInfo!.Accuracy.Should().BeNull();
        retrievedEntry.LocationInfo.Latitude.Should().Be(locationInfo.Latitude);
        retrievedEntry.LocationInfo.Longitude.Should().Be(locationInfo.Longitude);
        retrievedEntry.LocationInfo.Address.Should().Be(locationInfo.Address);
    }

    [Fact]
    public async Task LocationInfo_ShouldHandleNullAddress()
    {
        // Arrange
        var user = CreateTestUser();
        var locationInfo = new LocationInfo
        {
            Latitude = 35.6762m,
            Longitude = 139.6503m,
            Accuracy = 8.0,
            Address = null
        };

        var timeEntry = CreateTestTimeEntry(user.Id, locationInfo);

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        var retrievedEntry = await _context.TimeEntries
            .FirstOrDefaultAsync(te => te.Id == timeEntry.Id);

        // Assert
        retrievedEntry.Should().NotBeNull();
        retrievedEntry!.LocationInfo.Should().NotBeNull();
        retrievedEntry.LocationInfo!.Address.Should().BeNull();
        retrievedEntry.LocationInfo.Latitude.Should().Be(locationInfo.Latitude);
        retrievedEntry.LocationInfo.Longitude.Should().Be(locationInfo.Longitude);
        retrievedEntry.LocationInfo.Accuracy.Should().Be(locationInfo.Accuracy);
    }

    [Fact]
    public async Task LocationInfo_ShouldHandleExtremeCoordinates()
    {
        // Arrange
        var user = CreateTestUser();
        var locationInfo = new LocationInfo
        {
            Latitude = -90.0m, // South Pole
            Longitude = 180.0m, // International Date Line
            Accuracy = 1000.0,
            Address = "South Pole"
        };

        var timeEntry = CreateTestTimeEntry(user.Id, locationInfo);

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        var retrievedEntry = await _context.TimeEntries
            .FirstOrDefaultAsync(te => te.Id == timeEntry.Id);

        // Assert
        retrievedEntry.Should().NotBeNull();
        retrievedEntry!.LocationInfo.Should().NotBeNull();
        retrievedEntry.LocationInfo!.Latitude.Should().Be(-90.0m);
        retrievedEntry.LocationInfo.Longitude.Should().Be(180.0m);
        retrievedEntry.LocationInfo.Accuracy.Should().Be(1000.0);
    }

    [Fact]
    public async Task LocationInfo_ShouldHandleMultipleEntriesWithDifferentLocationData()
    {
        // Arrange
        var user = CreateTestUser();
        
        var locations = new[]
        {
            new LocationInfo { Latitude = 52.520008m, Longitude = 13.404954m, Accuracy = 5.0, Address = "Berlin" },
            new LocationInfo { Latitude = 48.8566m, Longitude = 2.3522m, Accuracy = null, Address = "Paris" },
            new LocationInfo { Latitude = 51.5074m, Longitude = -0.1278m, Accuracy = 3.0, Address = null }
        };

        var timeEntries = locations.Select((loc, index) => new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = user.Id,
            EntryType = "start",
            TimestampEntry = DateTime.UtcNow.AddMinutes(index),
            WorkDate = DateTime.Today,
            LocationInfo = loc,
            Notes = $"Entry {index + 1}"
        }).ToList();

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.AddRange(timeEntries);
        await _context.SaveChangesAsync();

        var retrievedEntries = await _context.TimeEntries
            .Where(te => te.UserId == user.Id)
            .OrderBy(te => te.TimestampEntry)
            .ToListAsync();

        // Assert
        retrievedEntries.Should().HaveCount(3);
        
        for (int i = 0; i < 3; i++)
        {
            var retrieved = retrievedEntries[i];
            var original = locations[i];
            
            retrieved.LocationInfo.Should().NotBeNull();
            retrieved.LocationInfo!.Latitude.Should().Be(original.Latitude);
            retrieved.LocationInfo.Longitude.Should().Be(original.Longitude);
            retrieved.LocationInfo.Accuracy.Should().Be(original.Accuracy);
            retrieved.LocationInfo.Address.Should().Be(original.Address);
        }
    }

    [Theory]
    [InlineData("start")]
    [InlineData("end")]
    [InlineData("pause_start")]
    [InlineData("pause_end")]
    public async Task TimeEntry_ShouldAcceptValidEntryTypes(string entryType)
    {
        // Arrange
        var user = CreateTestUser();
        var timeEntry = CreateTestTimeEntry(user.Id, null);
        timeEntry.EntryType = entryType;

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        var retrievedEntry = await _context.TimeEntries
            .FirstOrDefaultAsync(te => te.Id == timeEntry.Id);

        // Assert
        retrievedEntry.Should().NotBeNull();
        retrievedEntry!.EntryType.Should().Be(entryType);
    }

    private User CreateTestUser()
    {
        return new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Test",
            Nachname = "User",
            PasswordHash = "hashedpassword"
        };
    }

    private TimeEntry CreateTestTimeEntry(string userId, LocationInfo? locationInfo)
    {
        return new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = userId,
            EntryType = "start",
            TimestampEntry = DateTime.UtcNow,
            WorkDate = DateTime.Today,
            LocationInfo = locationInfo,
            Notes = "Test entry"
        };
    }

    public void Dispose()
    {
        _context.Dispose();
    }
}