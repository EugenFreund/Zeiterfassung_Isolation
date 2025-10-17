using System.ComponentModel.DataAnnotations;

namespace ZeiterfassungApi.DTOs;

// Request DTOs
public class CreateTimeEntryRequest
{
    [Required]
    public string UserId { get; set; } = string.Empty;
    
    [Required]
    public string Aktion { get; set; } = string.Empty; // "start", "end", "pause"
    
    [Required]
    public DateTime Timestamp { get; set; }
    
    [Required]
    [Range(-90, 90)]
    public decimal Lat { get; set; }
    
    [Required]
    [Range(-180, 180)]
    public decimal Lon { get; set; }
    
    public double? Accuracy { get; set; }
    public string? Notes { get; set; }
}

public class GetTimeEntriesRequest
{
    [Required]
    public string UserId { get; set; } = string.Empty;
    
    public DateTime? StartDate { get; set; }
    public DateTime? EndDate { get; set; }
}

// Response DTOs
public class TimeEntryResponse
{
    public int Id { get; set; }
    public string UserId { get; set; } = string.Empty;
    public string EntryType { get; set; } = string.Empty;
    public DateTime TimestampEntry { get; set; }
    public DateTime WorkDate { get; set; }
    public LocationInfoDto? LocationInfo { get; set; }
    public string? Notes { get; set; }
    public string? DeviceInfo { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class LocationInfoDto
{
    public decimal Latitude { get; set; }
    public decimal Longitude { get; set; }
    public double? Accuracy { get; set; }
    public string? Address { get; set; }
}

public class TimeEntriesResponse
{
    public bool Success { get; set; }
    public List<TimeEntryResponse> TimeEntries { get; set; } = new();
    public int TotalCount { get; set; }
    public string? Message { get; set; }
}