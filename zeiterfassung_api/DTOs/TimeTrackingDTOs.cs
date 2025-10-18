using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace ZeiterfassungApi.DTOs;

// Time Entry Request DTOs
public class CreateTimeEntryRequest
{
    [Required(ErrorMessage = "Eintragstyp ist erforderlich")]
    [RegularExpression("^(start|end|pause_start|pause_end)$", 
        ErrorMessage = "Eintragstyp muss 'start', 'end', 'pause_start' oder 'pause_end' sein")]
    [JsonPropertyName("entryType")]
    public string EntryType { get; set; } = string.Empty;
    
    [Required(ErrorMessage = "Zeitstempel ist erforderlich")]
    [JsonPropertyName("timestamp")]
    public DateTime Timestamp { get; set; }
    
    [StringLength(500, ErrorMessage = "Notizen dürfen maximal 500 Zeichen lang sein")]
    [JsonPropertyName("notes")]
    public string? Notes { get; set; }
    
    [Required(ErrorMessage = "Standortinformationen sind erforderlich")]
    [JsonPropertyName("locationInfo")]
    public LocationInfoDto LocationInfo { get; set; } = new();
    
    [StringLength(200, ErrorMessage = "Geräteinformationen dürfen maximal 200 Zeichen lang sein")]
    [JsonPropertyName("deviceInfo")]
    public string? DeviceInfo { get; set; }
}

public class GetTimeEntriesRequest
{
    [JsonPropertyName("startDate")]
    public DateTime? StartDate { get; set; }
    
    [JsonPropertyName("endDate")]
    public DateTime? EndDate { get; set; }
    
    [JsonPropertyName("userId")]
    public string? UserId { get; set; } // For admin access to specific user data
}

// Time Entry Response DTOs
public class TimeEntryResponse
{
    [JsonPropertyName("id")]
    public string Id { get; set; } = string.Empty;
    
    [JsonPropertyName("userId")]
    public string UserId { get; set; } = string.Empty;
    
    [JsonPropertyName("entryType")]
    public string EntryType { get; set; } = string.Empty;
    
    [JsonPropertyName("timestamp")]
    public DateTime Timestamp { get; set; }
    
    [JsonPropertyName("workDate")]
    public DateTime WorkDate { get; set; }
    
    [JsonPropertyName("notes")]
    public string? Notes { get; set; }
    
    [JsonPropertyName("locationInfo")]
    public LocationInfoDto? LocationInfo { get; set; }
    
    [JsonPropertyName("deviceInfo")]
    public string? DeviceInfo { get; set; }
    
    [JsonPropertyName("createdAt")]
    public DateTime CreatedAt { get; set; }
    
    [JsonPropertyName("updatedAt")]
    public DateTime UpdatedAt { get; set; }
    
    // User information for admin views
    [JsonPropertyName("userFirstName")]
    public string? UserFirstName { get; set; }
    
    [JsonPropertyName("userLastName")]
    public string? UserLastName { get; set; }
}

public class LocationInfoDto
{
    [Required(ErrorMessage = "Breitengrad ist erforderlich")]
    [Range(-90, 90, ErrorMessage = "Breitengrad muss zwischen -90 und 90 liegen")]
    [JsonPropertyName("latitude")]
    public decimal Latitude { get; set; }
    
    [Required(ErrorMessage = "Längengrad ist erforderlich")]
    [Range(-180, 180, ErrorMessage = "Längengrad muss zwischen -180 und 180 liegen")]
    [JsonPropertyName("longitude")]
    public decimal Longitude { get; set; }
    
    [Range(0, double.MaxValue, ErrorMessage = "Genauigkeit muss positiv sein")]
    [JsonPropertyName("accuracy")]
    public double? Accuracy { get; set; }
    
    [StringLength(200, ErrorMessage = "Adresse darf maximal 200 Zeichen lang sein")]
    [JsonPropertyName("address")]
    public string? Address { get; set; }
}

public class TimeEntriesResponse
{
    [JsonPropertyName("success")]
    public bool Success { get; set; }
    
    [JsonPropertyName("timeEntries")]
    public List<TimeEntryResponse> TimeEntries { get; set; } = new();
    
    [JsonPropertyName("totalCount")]
    public int TotalCount { get; set; }
    
    [JsonPropertyName("message")]
    public string? Message { get; set; }
    
    [JsonPropertyName("errorMessage")]
    public string? ErrorMessage { get; set; }
}

// Legacy DTOs (keeping for backward compatibility)
public class CreateTimeEntryLegacyRequest
{
    [Required]
    [JsonPropertyName("userId")]
    public string UserId { get; set; } = string.Empty;
    
    [Required]
    [JsonPropertyName("aktion")]
    public string Aktion { get; set; } = string.Empty; // "start", "end", "pause"
    
    [Required]
    [JsonPropertyName("timestamp")]
    public DateTime Timestamp { get; set; }
    
    [Required]
    [Range(-90, 90)]
    [JsonPropertyName("lat")]
    public decimal Lat { get; set; }
    
    [Required]
    [Range(-180, 180)]
    [JsonPropertyName("lon")]
    public decimal Lon { get; set; }
    
    [JsonPropertyName("accuracy")]
    public double? Accuracy { get; set; }
    
    [JsonPropertyName("notes")]
    public string? Notes { get; set; }
}