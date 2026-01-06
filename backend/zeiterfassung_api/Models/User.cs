using System.ComponentModel.DataAnnotations;

namespace ZeiterfassungApi.Models;

public class User
{
    public string Id { get; set; } = Guid.NewGuid().ToString();
    
    [Required]
    [MaxLength(100)]
    public string FirstName { get; set; } = string.Empty;
    
    [Required]
    [MaxLength(100)]
    public string LastName { get; set; } = string.Empty;
    
    [Required]
    public string PasswordHash { get; set; } = string.Empty;
    
    [Required]
    [MaxLength(20)]
    public string Role { get; set; } = "user";
    
    public bool IsActivated { get; set; } = false;
    
    public bool PasswordResetRequired { get; set; } = true;
    
    public DateTime? PasswordResetAt { get; set; }
    
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    
    public DateTime? LastLogin { get; set; }
    
    // Soft-Delete Properties
    public bool IsDeleted { get; set; } = false;
    
    public DateTime? DeletedAt { get; set; }
    
    [MaxLength(255)]
    public string? DeletedBy { get; set; }
    
    // Navigation Properties
    public virtual ICollection<TimeEntry> TimeEntries { get; set; } = new List<TimeEntry>();
    
    // Computed Properties
    public string FullName => $"{FirstName} {LastName}";
    public bool IsAdmin => Role.Equals("admin", StringComparison.OrdinalIgnoreCase);
}