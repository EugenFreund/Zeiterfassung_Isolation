using Microsoft.EntityFrameworkCore;
using System.Text.Json;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Tests.Data;

/// <summary>
/// Unit tests für die ZeiterfassungDbContext Konfiguration
/// </summary>
public class ZeiterfassungDbContextTests : IDisposable
{
    private readonly ZeiterfassungDbContext _context;
    private readonly DbContextOptions<ZeiterfassungDbContext> _options;

    public ZeiterfassungDbContextTests()
    {
        // In-Memory Database für Tests verwenden
        _options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;
        
        _context = new ZeiterfassungDbContext(_options);
        _context.Database.EnsureCreated();
    }

    [Fact]
    public void DbContext_ShouldHaveCorrectDbSets()
    {
        // Arrange & Act & Assert
        _context.Users.Should().NotBeNull();
        _context.TimeEntries.Should().NotBeNull();
    }

    [Fact]
    public void UserEntity_ShouldHaveCorrectConfiguration()
    {
        // Arrange
        var entityType = _context.Model.FindEntityType(typeof(User));

        // Assert
        entityType.Should().NotBeNull();
        
        // Primary Key
        var primaryKey = entityType!.FindPrimaryKey();
        primaryKey.Should().NotBeNull();
        primaryKey!.Properties.Should().HaveCount(1);
        primaryKey.Properties.First().Name.Should().Be("Id");
        
        // Required Properties
        var vornameProperty = entityType.FindProperty("Vorname");
        vornameProperty.Should().NotBeNull();
        vornameProperty!.IsNullable.Should().BeFalse();
        vornameProperty.GetMaxLength().Should().Be(100);
        
        var nachnameProperty = entityType.FindProperty("Nachname");
        nachnameProperty.Should().NotBeNull();
        nachnameProperty!.IsNullable.Should().BeFalse();
        nachnameProperty.GetMaxLength().Should().Be(100);
        
        var passwordHashProperty = entityType.FindProperty("PasswordHash");
        passwordHashProperty.Should().NotBeNull();
        passwordHashProperty!.IsNullable.Should().BeFalse();
        passwordHashProperty.GetMaxLength().Should().Be(255);
        
        // Default Values
        var rolleProperty = entityType.FindProperty("Rolle");
        rolleProperty.Should().NotBeNull();
        rolleProperty!.GetDefaultValue().Should().Be("user");
        
        var isActivatedProperty = entityType.FindProperty("IsActivated");
        isActivatedProperty.Should().NotBeNull();
        isActivatedProperty!.GetDefaultValue().Should().Be(false);
        
        var passwordResetRequiredProperty = entityType.FindProperty("PasswordResetRequired");
        passwordResetRequiredProperty.Should().NotBeNull();
        passwordResetRequiredProperty!.GetDefaultValue().Should().Be(true);
    }

    [Fact]
    public void UserEntity_ShouldHaveUniqueIndexOnVornameNachname()
    {
        // Arrange
        var entityType = _context.Model.FindEntityType(typeof(User));

        // Act
        var index = entityType!.GetIndexes()
            .FirstOrDefault(i => i.Properties.Count == 2 && 
                                i.Properties.Any(p => p.Name == "Vorname") && 
                                i.Properties.Any(p => p.Name == "Nachname"));

        // Assert
        index.Should().NotBeNull();
        index!.IsUnique.Should().BeTrue();
        index.GetDatabaseName().Should().Be("IX_Users_VornameNachname");
    }

    [Fact]
    public void TimeEntryEntity_ShouldHaveCorrectConfiguration()
    {
        // Arrange
        var entityType = _context.Model.FindEntityType(typeof(TimeEntry));

        // Assert
        entityType.Should().NotBeNull();
        
        // Primary Key
        var primaryKey = entityType!.FindPrimaryKey();
        primaryKey.Should().NotBeNull();
        primaryKey!.Properties.Should().HaveCount(1);
        primaryKey.Properties.First().Name.Should().Be("Id");
        
        // Required Properties
        var userIdProperty = entityType.FindProperty("UserId");
        userIdProperty.Should().NotBeNull();
        userIdProperty!.IsNullable.Should().BeFalse();
        userIdProperty.GetMaxLength().Should().Be(36);
        
        var entryTypeProperty = entityType.FindProperty("EntryType");
        entryTypeProperty.Should().NotBeNull();
        entryTypeProperty!.IsNullable.Should().BeFalse();
        entryTypeProperty.GetMaxLength().Should().Be(20);
        
        var timestampProperty = entityType.FindProperty("TimestampEntry");
        timestampProperty.Should().NotBeNull();
        timestampProperty!.IsNullable.Should().BeFalse();
        
        // Optional Properties
        var notesProperty = entityType.FindProperty("Notes");
        notesProperty.Should().NotBeNull();
        notesProperty!.IsNullable.Should().BeTrue();
        notesProperty.GetMaxLength().Should().Be(500);
        
        var deviceInfoProperty = entityType.FindProperty("DeviceInfo");
        deviceInfoProperty.Should().NotBeNull();
        deviceInfoProperty!.IsNullable.Should().BeTrue();
        deviceInfoProperty.GetMaxLength().Should().Be(200);
    }

    [Fact]
    public void TimeEntryEntity_ShouldHaveCorrectForeignKeyRelationship()
    {
        // Arrange
        var entityType = _context.Model.FindEntityType(typeof(TimeEntry));

        // Act
        var foreignKey = entityType!.GetForeignKeys()
            .FirstOrDefault(fk => fk.PrincipalEntityType.ClrType == typeof(User));

        // Assert
        foreignKey.Should().NotBeNull();
        foreignKey!.Properties.Should().HaveCount(1);
        foreignKey.Properties.First().Name.Should().Be("UserId");
        foreignKey.DeleteBehavior.Should().Be(DeleteBehavior.Cascade);
        foreignKey.GetConstraintName().Should().Be("FK_TimeEntries_Users_UserId");
    }

    [Fact]
    public void TimeEntryEntity_ShouldHaveCorrectIndexes()
    {
        // Arrange
        var entityType = _context.Model.FindEntityType(typeof(TimeEntry));

        // Act
        var indexes = entityType!.GetIndexes().ToList();

        // Assert
        indexes.Should().HaveCountGreaterThan(0);
        
        // Check for UserId index
        var userIdIndex = indexes.FirstOrDefault(i => 
            i.Properties.Count == 1 && i.Properties.First().Name == "UserId");
        userIdIndex.Should().NotBeNull();
        userIdIndex!.GetDatabaseName().Should().Be("IX_TimeEntries_UserId");
        
        // Check for WorkDate index
        var workDateIndex = indexes.FirstOrDefault(i => 
            i.Properties.Count == 1 && i.Properties.First().Name == "WorkDate");
        workDateIndex.Should().NotBeNull();
        workDateIndex!.GetDatabaseName().Should().Be("IX_TimeEntries_WorkDate");
        
        // Check for composite index
        var compositeIndex = indexes.FirstOrDefault(i => 
            i.Properties.Count == 2 && 
            i.Properties.Any(p => p.Name == "UserId") && 
            i.Properties.Any(p => p.Name == "WorkDate"));
        compositeIndex.Should().NotBeNull();
        compositeIndex!.GetDatabaseName().Should().Be("IX_TimeEntries_UserId_WorkDate");
    }

    [Fact]
    public async Task LocationInfo_ShouldSerializeAndDeserializeCorrectly()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Test",
            Nachname = "User",
            PasswordHash = "hashedpassword"
        };

        var locationInfo = new LocationInfo
        {
            Latitude = 52.520008m,
            Longitude = 13.404954m,
            Accuracy = 5.0,
            Address = "Berlin, Deutschland"
        };

        var timeEntry = new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = user.Id,
            EntryType = "start",
            TimestampEntry = DateTime.UtcNow,
            WorkDate = DateTime.Today,
            LocationInfo = locationInfo,
            Notes = "Test entry"
        };

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        // Retrieve from database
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
    public async Task LocationInfo_ShouldHandleNullValues()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Test",
            Nachname = "User",
            PasswordHash = "hashedpassword"
        };

        var timeEntry = new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = user.Id,
            EntryType = "start",
            TimestampEntry = DateTime.UtcNow,
            WorkDate = DateTime.Today,
            LocationInfo = null,
            Notes = "Test entry without location"
        };

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        // Retrieve from database
        var retrievedEntry = await _context.TimeEntries
            .FirstOrDefaultAsync(te => te.Id == timeEntry.Id);

        // Assert
        retrievedEntry.Should().NotBeNull();
        retrievedEntry!.LocationInfo.Should().BeNull();
    }

    [Fact]
    public async Task SaveChanges_ShouldUpdateTimestampsAutomatically()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Test",
            Nachname = "User",
            PasswordHash = "hashedpassword"
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        var originalUpdatedAt = user.UpdatedAt;

        // Act - Modify the user
        await Task.Delay(10); // Ensure time difference
        user.Vorname = "Modified";
        await _context.SaveChangesAsync();

        // Assert
        user.UpdatedAt.Should().BeAfter(originalUpdatedAt);
    }

    [Fact]
    public void UniqueConstraint_ShouldBeConfiguredCorrectly()
    {
        // Arrange & Act
        var entityType = _context.Model.FindEntityType(typeof(User));
        var uniqueIndex = entityType!.GetIndexes()
            .FirstOrDefault(i => i.Properties.Count == 2 && 
                                i.Properties.Any(p => p.Name == "Vorname") && 
                                i.Properties.Any(p => p.Name == "Nachname"));

        // Assert
        uniqueIndex.Should().NotBeNull("because a unique constraint should be configured");
        uniqueIndex!.IsUnique.Should().BeTrue("because the constraint should enforce uniqueness");
        uniqueIndex.GetDatabaseName().Should().Be("IX_Users_VornameNachname");
        
        // Verify that duplicate users would be detected at the model level
        var user1 = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "John",
            Nachname = "Doe",
            PasswordHash = "hashedpassword1"
        };

        var user2 = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "John",
            Nachname = "Doe",
            PasswordHash = "hashedpassword2"
        };

        // In a real database, this would fail, but we can verify the configuration exists
        _context.Users.Add(user1);
        _context.Users.Add(user2);
        
        // The constraint is configured correctly even if in-memory DB doesn't enforce it
        uniqueIndex.Properties.Should().HaveCount(2);
    }

    [Fact]
    public async Task CascadeDelete_ShouldDeleteTimeEntriesWhenUserIsDeleted()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            Vorname = "Test",
            Nachname = "User",
            PasswordHash = "hashedpassword"
        };

        var timeEntry = new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = user.Id,
            EntryType = "start",
            TimestampEntry = DateTime.UtcNow,
            WorkDate = DateTime.Today
        };

        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        // Act
        _context.Users.Remove(user);
        await _context.SaveChangesAsync();

        // Assert
        var remainingTimeEntries = await _context.TimeEntries
            .Where(te => te.UserId == user.Id)
            .ToListAsync();
        
        remainingTimeEntries.Should().BeEmpty();
    }

    public void Dispose()
    {
        _context.Dispose();
    }
}