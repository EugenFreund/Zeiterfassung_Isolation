using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace ZeiterfassungApi.DTOs;

// Admin User Management Request DTOs
public class CreateUserRequest
{
    [Required(ErrorMessage = "Vorname ist erforderlich")]
    [StringLength(100, ErrorMessage = "Vorname darf maximal 100 Zeichen lang sein")]
    [JsonPropertyName("firstName")]
    public string FirstName { get; set; } = string.Empty;
    
    [Required(ErrorMessage = "Nachname ist erforderlich")]
    [StringLength(100, ErrorMessage = "Nachname darf maximal 100 Zeichen lang sein")]
    [JsonPropertyName("lastName")]
    public string LastName { get; set; } = string.Empty;
    
    [StringLength(20, ErrorMessage = "Rolle darf maximal 20 Zeichen lang sein")]
    [RegularExpression("^(user|admin)$", ErrorMessage = "Rolle muss 'user' oder 'admin' sein")]
    [JsonPropertyName("role")]
    public string Role { get; set; } = "user";
    
    [JsonPropertyName("isActivated")]
    public bool IsActivated { get; set; }
}

public class UpdateUserRequest
{
    [JsonPropertyName("userId")]
    public string UserId { get; set; } = string.Empty;
    
    [StringLength(100, ErrorMessage = "Vorname darf maximal 100 Zeichen lang sein")]
    [JsonPropertyName("firstName")]
    public string? FirstName { get; set; }
    
    [StringLength(100, ErrorMessage = "Nachname darf maximal 100 Zeichen lang sein")]
    [JsonPropertyName("lastName")]
    public string? LastName { get; set; }
    
    [StringLength(20, ErrorMessage = "Rolle darf maximal 20 Zeichen lang sein")]
    [RegularExpression("^(user|admin)$", ErrorMessage = "Rolle muss 'user' oder 'admin' sein")]
    [JsonPropertyName("role")]
    public string? Role { get; set; }
    
    [JsonPropertyName("isActivated")]
    public bool? IsActivated { get; set; }
}

public class ResetPasswordRequest
{
    [Required(ErrorMessage = "Benutzer-ID ist erforderlich")]
    [JsonPropertyName("userId")]
    public string UserId { get; set; } = string.Empty;
}

// Admin User Management Response DTOs
public class CreateUserResponse
{
    [JsonPropertyName("userId")]
    public string UserId { get; set; } = string.Empty;
    
    [JsonPropertyName("firstName")]
    public string FirstName { get; set; } = string.Empty;
    
    [JsonPropertyName("lastName")]
    public string LastName { get; set; } = string.Empty;
    
    [JsonPropertyName("role")]
    public string Role { get; set; } = string.Empty;
    
    [JsonPropertyName("temporaryPassword")]
    public string TemporaryPassword { get; set; } = string.Empty;
    
    [JsonPropertyName("createdAt")]
    public DateTime CreatedAt { get; set; }
}

public class AdminUserResponse
{
    [JsonPropertyName("id")]
    public string Id { get; set; } = string.Empty;
    
    [JsonPropertyName("firstName")]
    public string FirstName { get; set; } = string.Empty;
    
    [JsonPropertyName("lastName")]
    public string LastName { get; set; } = string.Empty;
    
    [JsonPropertyName("fullName")]
    public string FullName { get; set; } = string.Empty;
    
    [JsonPropertyName("role")]
    public string Role { get; set; } = string.Empty;
    
    [JsonPropertyName("isAdmin")]
    public bool IsAdmin { get; set; }
    
    [JsonPropertyName("isActivated")]
    public bool IsActivated { get; set; }
    
    [JsonPropertyName("passwordResetRequired")]
    public bool PasswordResetRequired { get; set; }
    
    [JsonPropertyName("createdAt")]
    public DateTime CreatedAt { get; set; }
    
    [JsonPropertyName("updatedAt")]
    public DateTime UpdatedAt { get; set; }
    
    [JsonPropertyName("lastLogin")]
    public DateTime? LastLogin { get; set; }
    
    [JsonPropertyName("passwordResetAt")]
    public DateTime? PasswordResetAt { get; set; }
    
    // Statistics for admin dashboard
    [JsonPropertyName("totalTimeEntries")]
    public int TotalTimeEntries { get; set; }
    
    [JsonPropertyName("lastTimeEntry")]
    public DateTime? LastTimeEntry { get; set; }
    
    // Soft-Delete Properties
    [JsonPropertyName("isDeleted")]
    public bool IsDeleted { get; set; }
    
    [JsonPropertyName("deletedAt")]
    public DateTime? DeletedAt { get; set; }
    
    [JsonPropertyName("deletedBy")]
    public string? DeletedBy { get; set; }
}

public class ResetPasswordResponse
{
    [JsonPropertyName("userId")]
    public string UserId { get; set; } = string.Empty;
    
    [JsonPropertyName("firstName")]
    public string FirstName { get; set; } = string.Empty;
    
    [JsonPropertyName("lastName")]
    public string LastName { get; set; } = string.Empty;
    
    [JsonPropertyName("temporaryPassword")]
    public string TemporaryPassword { get; set; } = string.Empty;
    
    [JsonPropertyName("resetAt")]
    public DateTime ResetAt { get; set; }
    
    [JsonPropertyName("message")]
    public string Message { get; set; } = string.Empty;
}

public class AdminUsersResponse
{
    [JsonPropertyName("success")]
    public bool Success { get; set; }
    
    [JsonPropertyName("users")]
    public List<AdminUserResponse> Users { get; set; } = new();
    
    [JsonPropertyName("totalCount")]
    public int TotalCount { get; set; }
    
    [JsonPropertyName("message")]
    public string? Message { get; set; }
    
    [JsonPropertyName("errorMessage")]
    public string? ErrorMessage { get; set; }
}

// Admin Time Entries Management DTOs
public class AdminTimeEntriesRequest
{
    [JsonPropertyName("userId")]
    public string? UserId { get; set; }
    
    [JsonPropertyName("startDate")]
    public DateTime? StartDate { get; set; }
    
    [JsonPropertyName("endDate")]
    public DateTime? EndDate { get; set; }
    
    [JsonPropertyName("entryType")]
    public string? EntryType { get; set; }
    
    [JsonPropertyName("page")]
    public int Page { get; set; } = 1;
    
    [JsonPropertyName("pageSize")]
    [Range(1, 100, ErrorMessage = "Seitengröße muss zwischen 1 und 100 liegen")]
    public int PageSize { get; set; } = 50;
}

public class AdminTimeEntriesResponse
{
    [JsonPropertyName("success")]
    public bool Success { get; set; }
    
    [JsonPropertyName("timeEntries")]
    public List<TimeEntryResponse> TimeEntries { get; set; } = new();
    
    [JsonPropertyName("totalCount")]
    public int TotalCount { get; set; }
    
    [JsonPropertyName("page")]
    public int Page { get; set; }
    
    [JsonPropertyName("pageSize")]
    public int PageSize { get; set; }
    
    [JsonPropertyName("totalPages")]
    public int TotalPages { get; set; }
    
    [JsonPropertyName("message")]
    public string? Message { get; set; }
    
    [JsonPropertyName("errorMessage")]
    public string? ErrorMessage { get; set; }
}

// Admin Dashboard Statistics DTOs
public class AdminDashboardResponse
{
    [JsonPropertyName("totalUsers")]
    public int TotalUsers { get; set; }
    
    [JsonPropertyName("activeUsers")]
    public int ActiveUsers { get; set; }
    
    [JsonPropertyName("totalTimeEntries")]
    public int TotalTimeEntries { get; set; }
    
    [JsonPropertyName("todayTimeEntries")]
    public int TodayTimeEntries { get; set; }
    
    [JsonPropertyName("usersNeedingPasswordReset")]
    public int UsersNeedingPasswordReset { get; set; }
    
    [JsonPropertyName("recentActivity")]
    public List<RecentActivityItem> RecentActivity { get; set; } = new();
}

public class RecentActivityItem
{
    [JsonPropertyName("type")]
    public string Type { get; set; } = string.Empty; // "user_created", "password_reset", "time_entry"
    
    [JsonPropertyName("userId")]
    public string UserId { get; set; } = string.Empty;
    
    [JsonPropertyName("userName")]
    public string UserName { get; set; } = string.Empty;
    
    [JsonPropertyName("description")]
    public string Description { get; set; } = string.Empty;
    
    [JsonPropertyName("timestamp")]
    public DateTime Timestamp { get; set; }
}