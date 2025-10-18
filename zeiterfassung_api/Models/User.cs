using System.ComponentModel.DataAnnotations;

namespace ZeiterfassungApi.Models;

public class User
{
    public string Id { get; set; } = Guid.NewGuid().ToString();
    
    [Required]
    [MaxLength(100)]
    public string Vorname { get; set; } = string.Empty;
    
    [Required]
    [MaxLength(100)]
    public string Nachname { get; set; } = string.Empty;
    
    [Required]
    public string PasswordHash { get; set; } = string.Empty;
    
    [Required]
    [MaxLength(20)]
    public string Rolle { get; set; } = "user";
    
    public bool IsActivated { get; set; } = false;
    
    public bool PasswordResetRequired { get; set; } = true;
    
    public DateTime? PasswordResetAt { get; set; }
    
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    
    public DateTime? LastLogin { get; set; }
    
    // Navigation Properties
    public virtual ICollection<TimeEntry> TimeEntries { get; set; } = new List<TimeEntry>();
    
    // Computed Properties
    public string FullName => $"{Vorname} {Nachname}";
    public bool IsAdmin => Rolle.Equals("admin", StringComparison.OrdinalIgnoreCase);
}