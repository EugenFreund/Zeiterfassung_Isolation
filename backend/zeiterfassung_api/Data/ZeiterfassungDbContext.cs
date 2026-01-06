using Microsoft.EntityFrameworkCore;
using System.Text.Json;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Data;

/// <summary>
/// Haupt-Datenbankkontext für die Zeiterfassungsanwendung
/// </summary>
public class ZeiterfassungDbContext : DbContext
{
    public ZeiterfassungDbContext(DbContextOptions<ZeiterfassungDbContext> options) : base(options)
    {
    }

    public DbSet<User> Users { get; set; }
    public DbSet<TimeEntry> TimeEntries { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);
        
        ConfigureUserEntity(modelBuilder);
        ConfigureTimeEntryEntity(modelBuilder);
    }

    private static void ConfigureUserEntity(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<User>(entity =>
        {
            // Primary Key
            entity.HasKey(e => e.Id);
            
            // Properties
            entity.Property(e => e.Id)
                .IsRequired()
                .HasMaxLength(36);
                
            entity.Property(e => e.FirstName)
                .IsRequired()
                .HasMaxLength(100)
                .HasColumnName("FirstName");
                
            entity.Property(e => e.LastName)
                .IsRequired()
                .HasMaxLength(100)
                .HasColumnName("LastName");
                
            entity.Property(e => e.PasswordHash)
                .IsRequired()
                .HasMaxLength(255);
                
            entity.Property(e => e.Role)
                .IsRequired()
                .HasMaxLength(20)
                .HasDefaultValue("user")
                .HasColumnName("Role");
                
            entity.Property(e => e.IsActivated)
                .HasDefaultValue(false);
                
            entity.Property(e => e.PasswordResetRequired)
                .HasDefaultValue(true);
                
            entity.Property(e => e.CreatedAt)
                .IsRequired()
                .HasDefaultValueSql("CURRENT_TIMESTAMP");
                
            entity.Property(e => e.UpdatedAt)
                .IsRequired()
                .HasDefaultValueSql("CURRENT_TIMESTAMP");
                
            entity.Property(e => e.LastLogin);
            
            // Indexes
            entity.HasIndex(e => new { e.FirstName, e.LastName })
                .IsUnique()
                .HasDatabaseName("IX_Users_FirstNameLastName");
                
            entity.HasIndex(e => e.Role)
                .HasDatabaseName("IX_Users_Role");
            
            // Soft-Delete Properties
            entity.Property(e => e.IsDeleted)
                .HasDefaultValue(false);
                
            entity.Property(e => e.DeletedAt);
            
            entity.Property(e => e.DeletedBy)
                .HasMaxLength(255);
            
            entity.HasIndex(e => e.IsDeleted)
                .HasDatabaseName("IX_Users_IsDeleted");
            
            // Table Name
            entity.ToTable("Users");
        });
    }

    private static void ConfigureTimeEntryEntity(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<TimeEntry>(entity =>
        {
            // Primary Key
            entity.HasKey(e => e.Id);
            
            // Properties
            entity.Property(e => e.Id)
                .IsRequired()
                .HasMaxLength(36);
                
            entity.Property(e => e.UserId)
                .IsRequired()
                .HasMaxLength(36);
                
            entity.Property(e => e.EntryType)
                .IsRequired()
                .HasMaxLength(20);
                
            entity.Property(e => e.Timestamp)
                .IsRequired()
                .HasColumnName("Timestamp");
                
            entity.Property(e => e.WorkDate)
                .IsRequired();
                
            entity.Property(e => e.Notes)
                .HasMaxLength(500);
                
            entity.Property(e => e.DeviceInfo)
                .HasMaxLength(200);
                
            entity.Property(e => e.CreatedAt)
                .IsRequired()
                .HasDefaultValueSql("CURRENT_TIMESTAMP");
                
            entity.Property(e => e.UpdatedAt)
                .IsRequired()
                .HasDefaultValueSql("CURRENT_TIMESTAMP");
            
            // JSON serialization for LocationInfo complex type
            entity.Property(e => e.LocationInfo)
                .HasConversion(
                    v => v == null ? null : JsonSerializer.Serialize(v, (JsonSerializerOptions?)null),
                    v => v == null ? null : JsonSerializer.Deserialize<LocationInfo>(v, (JsonSerializerOptions?)null))
                .HasColumnType("jsonb");
            
            // Foreign Key Relationship
            entity.HasOne(e => e.User)
                .WithMany(u => u.TimeEntries)
                .HasForeignKey(e => e.UserId)
                .OnDelete(DeleteBehavior.Cascade)
                .HasConstraintName("FK_TimeEntries_Users_UserId");
            
            // Indexes
            entity.HasIndex(e => e.UserId)
                .HasDatabaseName("IX_TimeEntries_UserId");
                
            entity.HasIndex(e => e.WorkDate)
                .HasDatabaseName("IX_TimeEntries_WorkDate");
                
            entity.HasIndex(e => e.EntryType)
                .HasDatabaseName("IX_TimeEntries_EntryType");
                
            entity.HasIndex(e => new { e.UserId, e.WorkDate })
                .HasDatabaseName("IX_TimeEntries_UserId_WorkDate");
            
            // Table Name
            entity.ToTable("TimeEntries");
        });
    }

    /// <summary>
    /// Automatische Aktualisierung der UpdatedAt-Felder beim Speichern
    /// </summary>
    public override async Task<int> SaveChangesAsync(CancellationToken cancellationToken = default)
    {
        UpdateTimestamps();
        return await base.SaveChangesAsync(cancellationToken);
    }

    /// <summary>
    /// Automatische Aktualisierung der UpdatedAt-Felder beim Speichern (synchron)
    /// </summary>
    public override int SaveChanges()
    {
        UpdateTimestamps();
        return base.SaveChanges();
    }

    private void UpdateTimestamps()
    {
        var entries = ChangeTracker.Entries()
            .Where(e => e.Entity is User || e.Entity is TimeEntry)
            .Where(e => e.State == EntityState.Modified);

        foreach (var entry in entries)
        {
            if (entry.Entity is User user)
            {
                user.UpdatedAt = DateTime.UtcNow;
            }
            else if (entry.Entity is TimeEntry timeEntry)
            {
                timeEntry.UpdatedAt = DateTime.UtcNow;
            }
        }
    }
}