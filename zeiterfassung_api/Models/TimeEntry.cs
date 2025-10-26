using System.ComponentModel.DataAnnotations;

namespace ZeiterfassungApi.Models;

public class TimeEntry
{
    public string Id { get; set; } = Guid.NewGuid().ToString();
    
    [Required]
    public string UserId { get; set; } = string.Empty;
    
    [Required]
    [MaxLength(20)]
    public string EntryType { get; set; } = string.Empty;
    
    [Required]
    public DateTime Timestamp { get; set; }
    
    public DateTime WorkDate { get; set; }
    
    [MaxLength(500)]
    public string? Notes { get; set; }
    
    public LocationInfo? LocationInfo { get; set; }
    
    [MaxLength(200)]
    public string? DeviceInfo { get; set; }
    
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    
    public virtual User User { get; set; } = null!;
}

public class LocationInfo
{
    public decimal Latitude { get; set; }
    public decimal Longitude { get; set; }
    public double? Accuracy { get; set; }
    public string? Address { get; set; }
}