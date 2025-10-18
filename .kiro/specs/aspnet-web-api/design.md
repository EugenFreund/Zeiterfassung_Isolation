# Design Document

## Overview

Die ASP.NET Core Web API wird als zentrale Backend-Lösung für das Zeiterfassung-System implementiert. Sie ersetzt die n8n-Workflows durch eine robuste, skalierbare und wartbare API-Lösung. Die Architektur folgt Clean Architecture-Prinzipien mit klarer Trennung von Concerns und Dependency Injection.

## Architecture

### Layered Architecture

```
┌─────────────────────────────────────┐
│           Presentation Layer        │
│         (Controllers, DTOs)         │
├─────────────────────────────────────┤
│           Application Layer         │
│        (Services, Interfaces)       │
├─────────────────────────────────────┤
│           Domain Layer              │
│         (Models, Entities)          │
├─────────────────────────────────────┤
│         Infrastructure Layer        │
│    (Data Access, External APIs)     │
└─────────────────────────────────────┘
```

### Technology Stack

- **Framework:** ASP.NET Core 8.0
- **Database:** PostgreSQL mit Entity Framework Core
- **Authentication:** JWT Bearer Tokens
- **Documentation:** Swagger/OpenAPI
- **Logging:** Serilog
- **Validation:** FluentValidation
- **Mapping:** AutoMapper

## Components and Interfaces

### 1. Controllers (Presentation Layer)

#### AuthController
```csharp
[ApiController]
[Route("api/[controller]")]
public class AuthController : ControllerBase
{
    // POST /api/auth/verify
    // POST /api/auth/set-password
    // POST /api/auth/login
}
```

#### TimeEntriesController
```csharp
[ApiController]
[Route("api/[controller]")]
[Authorize]
public class TimeEntriesController : ControllerBase
{
    // POST /api/timeentries
    // GET /api/timeentries
    // GET /api/timeentries/{id}
}
```

#### AdminController
```csharp
[ApiController]
[Route("api/[controller]")]
[Authorize(Roles = "admin")]
public class AdminController : ControllerBase
{
    // GET /api/admin/users
    // POST /api/admin/users
    // POST /api/admin/users/{id}/reset-password
    // GET /api/admin/timeentries
}
```

### 2. Services (Application Layer)

#### IAuthService
```csharp
public interface IAuthService
{
    Task<AuthResult> VerifyUserAsync(string firstName, string lastName, string initialPassword);
    Task<AuthResult> LoginAsync(string firstName, string lastName, string password);
    Task<bool> SetPasswordAsync(string userId, string newPassword);
    Task<string> GenerateJwtTokenAsync(User user);
}
```

#### ITimeEntryService
```csharp
public interface ITimeEntryService
{
    Task<TimeEntry> CreateTimeEntryAsync(CreateTimeEntryRequest request, string userId);
    Task<IEnumerable<TimeEntry>> GetUserTimeEntriesAsync(string userId, DateTime? from, DateTime? to);
    Task<IEnumerable<TimeEntry>> GetAllTimeEntriesAsync(DateTime? from, DateTime? to);
}
```

#### IUserService
```csharp
public interface IUserService
{
    Task<IEnumerable<User>> GetAllUsersAsync();
    Task<User> CreateUserAsync(CreateUserRequest request);
    Task<string> ResetUserPasswordAsync(string userId);
    Task<User> GetUserByNameAsync(string firstName, string lastName);
}
```

### 3. Data Transfer Objects (DTOs)

#### Authentication DTOs
```csharp
public class VerifyUserRequest
{
    public string FirstName { get; set; }
    public string LastName { get; set; }
    public string InitialPassword { get; set; }
}

public class AuthResponse
{
    public string Token { get; set; }
    public UserProfile Profile { get; set; }
    public DateTime ExpiresAt { get; set; }
}

public class UserProfile
{
    public string Id { get; set; }
    public string FirstName { get; set; }
    public string LastName { get; set; }
    public string Role { get; set; }
}
```

#### Time Entry DTOs
```csharp
public class CreateTimeEntryRequest
{
    public string EntryType { get; set; } // "start", "end", "pause_start", "pause_end"
    public DateTime Timestamp { get; set; }
    public string Notes { get; set; }
    public LocationInfoDto LocationInfo { get; set; }
    public string DeviceInfo { get; set; }
}

public class TimeEntryResponse
{
    public string Id { get; set; }
    public string EntryType { get; set; }
    public DateTime Timestamp { get; set; }
    public DateTime WorkDate { get; set; }
    public string Notes { get; set; }
    public LocationInfoDto LocationInfo { get; set; }
}
```

#### Admin DTOs
```csharp
public class CreateUserRequest
{
    public string FirstName { get; set; }
    public string LastName { get; set; }
    public string Role { get; set; } = "user";
}

public class CreateUserResponse
{
    public string UserId { get; set; }
    public string TemporaryPassword { get; set; }
}

public class AdminUserResponse
{
    public string Id { get; set; }
    public string FirstName { get; set; }
    public string LastName { get; set; }
    public string Role { get; set; }
    public bool IsActivated { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? LastLogin { get; set; }
}
```

## Data Models

### Enhanced Entity Models

Die bestehenden Models werden für Entity Framework erweitert:

```csharp
public class User
{
    public string Id { get; set; } = Guid.NewGuid().ToString();
    public string Vorname { get; set; }
    public string Nachname { get; set; }
    public string PasswordHash { get; set; }
    public string Rolle { get; set; } = "user";
    public bool IsActivated { get; set; } = true;
    public bool PasswordResetRequired { get; set; } = true;
    public DateTime? PasswordResetAt { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? LastLogin { get; set; }
    
    // Navigation Properties
    public virtual ICollection<TimeEntry> TimeEntries { get; set; } = new List<TimeEntry>();
}

public class TimeEntry
{
    public string Id { get; set; } = Guid.NewGuid().ToString();
    public string UserId { get; set; }
    public string EntryType { get; set; }
    public DateTime TimestampEntry { get; set; }
    public DateTime WorkDate { get; set; }
    public string Notes { get; set; }
    public LocationInfo LocationInfo { get; set; }
    public string DeviceInfo { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    
    // Navigation Properties
    public virtual User User { get; set; }
}
```

### DbContext Configuration

```csharp
public class ZeiterfassungDbContext : DbContext
{
    public DbSet<User> Users { get; set; }
    public DbSet<TimeEntry> TimeEntries { get; set; }
    
    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        // User Configuration
        modelBuilder.Entity<User>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Vorname).IsRequired().HasMaxLength(100);
            entity.Property(e => e.Nachname).IsRequired().HasMaxLength(100);
            entity.Property(e => e.Rolle).HasMaxLength(20).HasDefaultValue("user");
            entity.HasIndex(e => new { e.Vorname, e.Nachname }).IsUnique();
        });
        
        // TimeEntry Configuration
        modelBuilder.Entity<TimeEntry>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.EntryType).IsRequired().HasMaxLength(20);
            entity.Property(e => e.LocationInfo).HasConversion(
                v => JsonSerializer.Serialize(v, (JsonSerializerOptions)null),
                v => JsonSerializer.Deserialize<LocationInfo>(v, (JsonSerializerOptions)null));
            
            entity.HasOne(e => e.User)
                  .WithMany(u => u.TimeEntries)
                  .HasForeignKey(e => e.UserId);
        });
    }
}
```

## Error Handling

### Global Exception Handling

```csharp
public class GlobalExceptionMiddleware
{
    public async Task InvokeAsync(HttpContext context, RequestDelegate next)
    {
        try
        {
            await next(context);
        }
        catch (Exception ex)
        {
            await HandleExceptionAsync(context, ex);
        }
    }
    
    private async Task HandleExceptionAsync(HttpContext context, Exception exception)
    {
        var response = exception switch
        {
            ValidationException => new ErrorResponse 
            { 
                StatusCode = 400, 
                Message = "Validation failed",
                Details = exception.Message 
            },
            UnauthorizedAccessException => new ErrorResponse 
            { 
                StatusCode = 401, 
                Message = "Unauthorized access" 
            },
            NotFoundException => new ErrorResponse 
            { 
                StatusCode = 404, 
                Message = "Resource not found" 
            },
            _ => new ErrorResponse 
            { 
                StatusCode = 500, 
                Message = "Internal server error" 
            }
        };
        
        context.Response.StatusCode = response.StatusCode;
        await context.Response.WriteAsync(JsonSerializer.Serialize(response));
    }
}
```

### Custom Exceptions

```csharp
public class ValidationException : Exception
{
    public ValidationException(string message) : base(message) { }
}

public class NotFoundException : Exception
{
    public NotFoundException(string message) : base(message) { }
}

public class UnauthorizedAccessException : Exception
{
    public UnauthorizedAccessException(string message) : base(message) { }
}
```

## Testing Strategy

### Unit Testing

- **Services:** Mock dependencies (IRepository, ILogger)
- **Controllers:** Mock services, test HTTP responses
- **Validators:** Test validation rules with various inputs
- **Mappers:** Test DTO ↔ Entity conversions

### Integration Testing

- **API Endpoints:** Test complete request/response cycles
- **Database Operations:** Test with in-memory database
- **Authentication:** Test JWT token generation and validation
- **Authorization:** Test role-based access control

### Test Structure

```
Tests/
├── Unit/
│   ├── Services/
│   ├── Controllers/
│   └── Validators/
├── Integration/
│   ├── Controllers/
│   └── Database/
└── TestUtilities/
    ├── Fixtures/
    └── Builders/
```

## Security Considerations

### JWT Configuration

```csharp
services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = configuration["Jwt:Issuer"],
            ValidAudience = configuration["Jwt:Audience"],
            IssuerSigningKey = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(configuration["Jwt:Key"]))
        };
    });
```

### Password Security

- **Hashing:** BCrypt mit Salt
- **Validation:** Minimum 8 Zeichen, Mixed Case, Zahlen
- **Temporary Passwords:** Automatisch generiert, 12 Zeichen

### API Security

- **HTTPS Only:** Redirect HTTP zu HTTPS
- **CORS:** Konfiguriert für Flutter-App
- **Rate Limiting:** Schutz vor Brute-Force-Attacken
- **Input Validation:** FluentValidation für alle Inputs

## Performance Considerations

### Database Optimization

- **Indexing:** Auf häufig abgefragte Felder
- **Connection Pooling:** Entity Framework Standard
- **Async Operations:** Alle Database-Calls asynchron

### Caching Strategy

- **Memory Cache:** Für User-Rollen und häufige Abfragen
- **Response Caching:** Für statische Admin-Daten

### Monitoring

- **Health Checks:** Database, External Services
- **Metrics:** Response Times, Error Rates
- **Logging:** Structured Logging mit Serilog