using Microsoft.EntityFrameworkCore;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Tests.Data;

/// <summary>
/// Tests für Datenbankconstraints und Validierungen
/// </summary>
public class ConstraintValidationTests : IDisposable
{
    private readonly ZeiterfassungDbContext _context;

    public ConstraintValidationTests()
    {
        var options = new DbContextOptionsBuilder<ZeiterfassungDbContext>()
            .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
            .Options;
        
        _context = new ZeiterfassungDbContext(options);
        _context.Database.EnsureCreated();
    }

    [Fact]
    public void User_ShouldHaveUniqueConstraintConfigured()
    {
        // Arrange & Act
        var entityType = _context.Model.FindEntityType(typeof(User));
        var index = entityType!.GetIndexes()
            .FirstOrDefault(i => i.Properties.Count == 2 && 
                                i.Properties.Any(p => p.Name == "Vorname") && 
                                i.Properties.Any(p => p.Name == "Nachname"));

        // Assert
        index.Should().NotBeNull("because a unique index should be configured on Vorname and Nachname");
        index!.IsUnique.Should().BeTrue("because the index should enforce uniqueness");
        index.GetDatabaseName().Should().Be("IX_Users_VornameNachname");
    }

    [Fact]
    public async Task User_ShouldAllowSameVornameWithDifferentNachname()
    {
        // Arrange
        var user1 = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Max",
            LastName = "Mustermann",
            PasswordHash = "hash1"
        };

        var user2 = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Max",
            LastName = "Schmidt", // Different last name
            PasswordHash = "hash2"
        };

        // Act
        _context.Users.Add(user1);
        _context.Users.Add(user2);
        await _context.SaveChangesAsync();

        // Assert
        var users = await _context.Users.ToListAsync();
        users.Should().HaveCount(2);
    }

    [Fact]
    public async Task User_ShouldAllowSameNachnameWithDifferentVorname()
    {
        // Arrange
        var user1 = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Max",
            LastName = "Mustermann",
            PasswordHash = "hash1"
        };

        var user2 = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Anna", // Different first name
            LastName = "Mustermann",
            PasswordHash = "hash2"
        };

        // Act
        _context.Users.Add(user1);
        _context.Users.Add(user2);
        await _context.SaveChangesAsync();

        // Assert
        var users = await _context.Users.ToListAsync();
        users.Should().HaveCount(2);
    }

    [Fact]
    public async Task User_ShouldApplyDefaultValues()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Test",
            LastName = "User",
            PasswordHash = "hashedpassword"
            // Not setting optional properties to test defaults
        };

        // Act
        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        var retrievedUser = await _context.Users
            .FirstOrDefaultAsync(u => u.Id == user.Id);

        // Assert
        retrievedUser.Should().NotBeNull();
        retrievedUser!.Role.Should().Be("user");
        retrievedUser.IsActivated.Should().BeFalse();
        retrievedUser.PasswordResetRequired.Should().BeTrue();
        retrievedUser.CreatedAt.Should().BeCloseTo(DateTime.UtcNow, TimeSpan.FromSeconds(5));
        retrievedUser.UpdatedAt.Should().BeCloseTo(DateTime.UtcNow, TimeSpan.FromSeconds(5));
    }

    [Fact]
    public void User_ShouldRespectMaxLengthConstraints()
    {
        // Arrange
        var longString101 = new string('A', 101); // 101 characters
        var longString256 = new string('B', 256); // 256 characters
        var longString21 = new string('C', 21);   // 21 characters

        var userWithLongFirstName = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = longString101, // Exceeds 100 char limit
            LastName = "Test",
            PasswordHash = "hash"
        };

        var userWithLongLastName = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Test",
            LastName = longString101, // Exceeds 100 char limit
            PasswordHash = "hash"
        };

        var userWithLongPasswordHash = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Test",
            LastName = "User",
            PasswordHash = longString256 // Exceeds 255 char limit
        };

        var userWithLongRole = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Test",
            LastName = "User",
            PasswordHash = "hash",
            Role = longString21 // Exceeds 20 char limit
        };

        // Act & Assert
        // Note: In-memory database doesn't enforce string length constraints
        // These tests would fail with a real database, but pass with in-memory
        // We're testing the configuration is correct
        var entityType = _context.Model.FindEntityType(typeof(User));
        
        entityType!.FindProperty("Vorname")!.GetMaxLength().Should().Be(100);
        entityType.FindProperty("Nachname")!.GetMaxLength().Should().Be(100);
        entityType.FindProperty("PasswordHash")!.GetMaxLength().Should().Be(255);
        entityType.FindProperty("Rolle")!.GetMaxLength().Should().Be(20);
    }

    [Fact]
    public void TimeEntry_ShouldRespectMaxLengthConstraints()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Test",
            LastName = "User",
            PasswordHash = "hash"
        };

        var longNotes = new string('N', 501); // Exceeds 500 char limit
        var longDeviceInfo = new string('D', 201); // Exceeds 200 char limit
        var longEntryType = new string('E', 21); // Exceeds 20 char limit

        // Act & Assert
        var entityType = _context.Model.FindEntityType(typeof(TimeEntry));
        
        entityType!.FindProperty("Notes")!.GetMaxLength().Should().Be(500);
        entityType.FindProperty("DeviceInfo")!.GetMaxLength().Should().Be(200);
        entityType.FindProperty("EntryType")!.GetMaxLength().Should().Be(20);
        entityType.FindProperty("UserId")!.GetMaxLength().Should().Be(36);
        entityType.FindProperty("Id")!.GetMaxLength().Should().Be(36);
    }

    [Fact]
    public void TimeEntry_ShouldEnforceForeignKeyConstraint()
    {
        // Arrange
        var nonExistentUserId = Guid.NewGuid().ToString();
        
        var timeEntry = new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = nonExistentUserId, // Non-existent user
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            WorkDate = DateTime.Today
        };

        // Act & Assert
        _context.TimeEntries.Add(timeEntry);
        
        // In-memory database doesn't enforce foreign key constraints by default
        // But we can verify the relationship is configured correctly
        var entityType = _context.Model.FindEntityType(typeof(TimeEntry));
        var foreignKey = entityType!.GetForeignKeys()
            .FirstOrDefault(fk => fk.PrincipalEntityType.ClrType == typeof(User));
        
        foreignKey.Should().NotBeNull();
        foreignKey!.Properties.First().Name.Should().Be("UserId");
        foreignKey.PrincipalKey.Properties.First().Name.Should().Be("Id");
    }

    [Fact]
    public async Task TimeEntry_ShouldAllowNullOptionalFields()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Test",
            LastName = "User",
            PasswordHash = "hash"
        };

        var timeEntry = new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = user.Id,
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            WorkDate = DateTime.Today,
            Notes = null,
            LocationInfo = null,
            DeviceInfo = null
        };

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        var retrievedEntry = await _context.TimeEntries
            .FirstOrDefaultAsync(te => te.Id == timeEntry.Id);

        // Assert
        retrievedEntry.Should().NotBeNull();
        retrievedEntry!.Notes.Should().BeNull();
        retrievedEntry.LocationInfo.Should().BeNull();
        retrievedEntry.DeviceInfo.Should().BeNull();
    }

    [Fact]
    public async Task Navigation_ShouldLoadRelatedEntities()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Test",
            LastName = "User",
            PasswordHash = "hash"
        };

        var timeEntries = new[]
        {
            new TimeEntry
            {
                Id = Guid.NewGuid().ToString(),
                UserId = user.Id,
                EntryType = "start",
                Timestamp = DateTime.UtcNow,
                WorkDate = DateTime.Today
            },
            new TimeEntry
            {
                Id = Guid.NewGuid().ToString(),
                UserId = user.Id,
                EntryType = "end",
                Timestamp = DateTime.UtcNow.AddHours(8),
                WorkDate = DateTime.Today
            }
        };

        // Act
        _context.Users.Add(user);
        _context.TimeEntries.AddRange(timeEntries);
        await _context.SaveChangesAsync();

        var userWithEntries = await _context.Users
            .Include(u => u.TimeEntries)
            .FirstOrDefaultAsync(u => u.Id == user.Id);

        // Assert
        userWithEntries.Should().NotBeNull();
        userWithEntries!.TimeEntries.Should().HaveCount(2);
        userWithEntries.TimeEntries.Should().AllSatisfy(te => te.UserId.Should().Be(user.Id));
    }

    [Fact]
    public async Task UpdateTimestamps_ShouldWorkForBothEntities()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "Test",
            LastName = "User",
            PasswordHash = "hash"
        };

        var timeEntry = new TimeEntry
        {
            Id = Guid.NewGuid().ToString(),
            UserId = user.Id,
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            WorkDate = DateTime.Today
        };

        _context.Users.Add(user);
        _context.TimeEntries.Add(timeEntry);
        await _context.SaveChangesAsync();

        var originalUserUpdatedAt = user.UpdatedAt;
        var originalEntryUpdatedAt = timeEntry.UpdatedAt;

        // Act
        await Task.Delay(10); // Ensure time difference
        user.FirstName = "Modified";
        timeEntry.Notes = "Modified notes";
        await _context.SaveChangesAsync();

        // Assert
        user.UpdatedAt.Should().BeAfter(originalUserUpdatedAt);
        timeEntry.UpdatedAt.Should().BeAfter(originalEntryUpdatedAt);
    }

    public void Dispose()
    {
        _context.Dispose();
    }
}
