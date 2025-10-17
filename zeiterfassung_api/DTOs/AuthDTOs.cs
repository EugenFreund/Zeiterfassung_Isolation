using System.ComponentModel.DataAnnotations;

namespace ZeiterfassungApi.DTOs;

// Request DTOs
public class UserCheckRequest
{
    [Required]
    public string FirstName { get; set; } = string.Empty;
    
    [Required]
    public string LastName { get; set; } = string.Empty;
}

public class UserLoginRequest
{
    [Required]
    public string FirstName { get; set; } = string.Empty;
    
    [Required]
    public string LastName { get; set; } = string.Empty;
    
    [Required]
    public string Password { get; set; } = string.Empty;
}

public class VerifyUserRequest
{
    [Required]
    public string FirstName { get; set; } = string.Empty;
    
    [Required]
    public string LastName { get; set; } = string.Empty;
    
    [Required]
    public string InitialPassword { get; set; } = string.Empty;
}

public class SetPasswordRequest
{
    [Required]
    public string UserId { get; set; } = string.Empty;
    
    [Required]
    [MinLength(6)]
    public string NewPassword { get; set; } = string.Empty;
}

// Response DTOs
public class UserCheckResponse
{
    public bool Success { get; set; }
    public bool UserExists { get; set; }
    public bool IsActivated { get; set; }
    public bool NeedsInitialSetup { get; set; }
    public bool NeedsLogin { get; set; }
    public string? Rolle { get; set; }
    public bool IsAdmin { get; set; }
    public string Message { get; set; } = string.Empty;
}

public class LoginResponse
{
    public bool Success { get; set; }
    public string? Token { get; set; }
    public string? UserId { get; set; }
    public string? Vorname { get; set; }
    public string? Nachname { get; set; }
    public string? Rolle { get; set; }
    public bool IsAdmin { get; set; }
    public string Message { get; set; } = string.Empty;
    public DateTime? ExpiresAt { get; set; }
}

public class ApiResponse<T>
{
    public bool Success { get; set; }
    public T? Data { get; set; }
    public string Message { get; set; } = string.Empty;
    public string? ErrorMessage { get; set; }
}