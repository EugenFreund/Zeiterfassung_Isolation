using AutoMapper;
using ZeiterfassungApi.Models;
using ZeiterfassungApi.DTOs;

namespace ZeiterfassungApi.Profiles;

public class MappingProfile : Profile
{
    public MappingProfile()
    {
        CreateUserMappings();
        CreateTimeEntryMappings();
        CreateLocationMappings();
    }

    private void CreateUserMappings()
    {
        // User to UserProfile mapping
        CreateMap<User, UserProfile>()
            .ForMember(dest => dest.FirstName, opt => opt.MapFrom(src => src.Vorname))
            .ForMember(dest => dest.LastName, opt => opt.MapFrom(src => src.Nachname))
            .ForMember(dest => dest.FullName, opt => opt.MapFrom(src => src.FullName))
            .ForMember(dest => dest.Role, opt => opt.MapFrom(src => src.Rolle))
            .ForMember(dest => dest.IsAdmin, opt => opt.MapFrom(src => src.IsAdmin));

        // User to AdminUserResponse mapping
        CreateMap<User, AdminUserResponse>()
            .ForMember(dest => dest.FirstName, opt => opt.MapFrom(src => src.Vorname))
            .ForMember(dest => dest.LastName, opt => opt.MapFrom(src => src.Nachname))
            .ForMember(dest => dest.FullName, opt => opt.MapFrom(src => src.FullName))
            .ForMember(dest => dest.Role, opt => opt.MapFrom(src => src.Rolle))
            .ForMember(dest => dest.IsAdmin, opt => opt.MapFrom(src => src.IsAdmin))
            .ForMember(dest => dest.TotalTimeEntries, opt => opt.MapFrom(src => src.TimeEntries.Count))
            .ForMember(dest => dest.LastTimeEntry, opt => opt.MapFrom(src => 
                src.TimeEntries.Any() ? src.TimeEntries.Max(te => te.TimestampEntry) : (DateTime?)null));

        // CreateUserRequest to User mapping
        CreateMap<CreateUserRequest, User>()
            .ForMember(dest => dest.Vorname, opt => opt.MapFrom(src => src.FirstName))
            .ForMember(dest => dest.Nachname, opt => opt.MapFrom(src => src.LastName))
            .ForMember(dest => dest.Rolle, opt => opt.MapFrom(src => src.Role))
            .ForMember(dest => dest.Id, opt => opt.MapFrom(src => Guid.NewGuid().ToString()))
            .ForMember(dest => dest.IsActivated, opt => opt.MapFrom(src => false))
            .ForMember(dest => dest.PasswordResetRequired, opt => opt.MapFrom(src => true))
            .ForMember(dest => dest.CreatedAt, opt => opt.MapFrom(src => DateTime.UtcNow))
            .ForMember(dest => dest.UpdatedAt, opt => opt.MapFrom(src => DateTime.UtcNow))
            .ForMember(dest => dest.PasswordHash, opt => opt.Ignore()) // Set manually in service
            .ForMember(dest => dest.PasswordResetAt, opt => opt.Ignore())
            .ForMember(dest => dest.LastLogin, opt => opt.Ignore())
            .ForMember(dest => dest.TimeEntries, opt => opt.Ignore());

        // User to CreateUserResponse mapping
        CreateMap<User, CreateUserResponse>()
            .ForMember(dest => dest.UserId, opt => opt.MapFrom(src => src.Id))
            .ForMember(dest => dest.FirstName, opt => opt.MapFrom(src => src.Vorname))
            .ForMember(dest => dest.LastName, opt => opt.MapFrom(src => src.Nachname))
            .ForMember(dest => dest.Role, opt => opt.MapFrom(src => src.Rolle))
            .ForMember(dest => dest.TemporaryPassword, opt => opt.Ignore()); // Set manually in service

        // User to ResetPasswordResponse mapping
        CreateMap<User, ResetPasswordResponse>()
            .ForMember(dest => dest.UserId, opt => opt.MapFrom(src => src.Id))
            .ForMember(dest => dest.FirstName, opt => opt.MapFrom(src => src.Vorname))
            .ForMember(dest => dest.LastName, opt => opt.MapFrom(src => src.Nachname))
            .ForMember(dest => dest.ResetAt, opt => opt.MapFrom(src => src.PasswordResetAt ?? DateTime.UtcNow))
            .ForMember(dest => dest.TemporaryPassword, opt => opt.Ignore()) // Set manually in service
            .ForMember(dest => dest.Message, opt => opt.MapFrom(src => 
                $"Passwort für {src.Vorname} {src.Nachname} wurde zurückgesetzt"));
    }

    private void CreateTimeEntryMappings()
    {
        // CreateTimeEntryRequest to TimeEntry mapping
        CreateMap<CreateTimeEntryRequest, TimeEntry>()
            .ForMember(dest => dest.Id, opt => opt.MapFrom(src => Guid.NewGuid().ToString()))
            .ForMember(dest => dest.TimestampEntry, opt => opt.MapFrom(src => src.Timestamp))
            .ForMember(dest => dest.WorkDate, opt => opt.MapFrom(src => src.Timestamp.Date))
            .ForMember(dest => dest.CreatedAt, opt => opt.MapFrom(src => DateTime.UtcNow))
            .ForMember(dest => dest.UpdatedAt, opt => opt.MapFrom(src => DateTime.UtcNow))
            .ForMember(dest => dest.UserId, opt => opt.Ignore()) // Set from JWT token
            .ForMember(dest => dest.User, opt => opt.Ignore()); // Navigation property

        // TimeEntry to TimeEntryResponse mapping
        CreateMap<TimeEntry, TimeEntryResponse>()
            .ForMember(dest => dest.Timestamp, opt => opt.MapFrom(src => src.TimestampEntry))
            .ForMember(dest => dest.UserFirstName, opt => opt.MapFrom(src => src.User != null ? src.User.Vorname : null))
            .ForMember(dest => dest.UserLastName, opt => opt.MapFrom(src => src.User != null ? src.User.Nachname : null));

        // Legacy mapping for backward compatibility
        CreateMap<CreateTimeEntryLegacyRequest, TimeEntry>()
            .ForMember(dest => dest.Id, opt => opt.MapFrom(src => Guid.NewGuid().ToString()))
            .ForMember(dest => dest.EntryType, opt => opt.MapFrom(src => MapLegacyActionToEntryType(src.Aktion)))
            .ForMember(dest => dest.TimestampEntry, opt => opt.MapFrom(src => src.Timestamp))
            .ForMember(dest => dest.WorkDate, opt => opt.MapFrom(src => src.Timestamp.Date))
            .ForMember(dest => dest.LocationInfo, opt => opt.MapFrom(src => new LocationInfo
            {
                Latitude = src.Lat,
                Longitude = src.Lon,
                Accuracy = src.Accuracy
            }))
            .ForMember(dest => dest.CreatedAt, opt => opt.MapFrom(src => DateTime.UtcNow))
            .ForMember(dest => dest.UpdatedAt, opt => opt.MapFrom(src => DateTime.UtcNow))
            .ForMember(dest => dest.DeviceInfo, opt => opt.Ignore()) // Not available in legacy request
            .ForMember(dest => dest.User, opt => opt.Ignore()); // Navigation property
    }

    private void CreateLocationMappings()
    {
        // LocationInfo to LocationInfoDto mapping (bidirectional)
        CreateMap<LocationInfo, LocationInfoDto>().ReverseMap();
    }

    // Helper method for legacy action mapping
    private static string MapLegacyActionToEntryType(string aktion)
    {
        return aktion.ToLower() switch
        {
            "start" => "start",
            "end" => "end",
            "pause" => "pause_start",
            "resume" => "pause_end",
            _ => aktion
        };
    }
}

// Separate profile for conditional mappings based on user roles
public class ConditionalMappingProfile : Profile
{
    public ConditionalMappingProfile()
    {
        // This profile is for future use when we need role-based conditional mappings
        // For now, we'll use the main MappingProfile for all mappings
    }
}

// Value resolvers for computed properties
public class FullNameResolver : IValueResolver<User, UserProfile, string>
{
    public string Resolve(User source, UserProfile destination, string destMember, ResolutionContext context)
    {
        return $"{source.Vorname} {source.Nachname}";
    }
}

public class IsAdminResolver : IValueResolver<User, UserProfile, bool>
{
    public bool Resolve(User source, UserProfile destination, bool destMember, ResolutionContext context)
    {
        return source.Rolle.Equals("admin", StringComparison.OrdinalIgnoreCase);
    }
}

public class TimeEntryCountResolver : IValueResolver<User, AdminUserResponse, int>
{
    public int Resolve(User source, AdminUserResponse destination, int destMember, ResolutionContext context)
    {
        return source.TimeEntries?.Count ?? 0;
    }
}

public class LastTimeEntryResolver : IValueResolver<User, AdminUserResponse, DateTime?>
{
    public DateTime? Resolve(User source, AdminUserResponse destination, DateTime? destMember, ResolutionContext context)
    {
        return source.TimeEntries?.Any() == true 
            ? source.TimeEntries.Max(te => te.TimestampEntry) 
            : null;
    }
}