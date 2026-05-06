using Microsoft.EntityFrameworkCore;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Interfaces.Services;
using ZeiterfassungApi.Models;
using ZeiterfassungApi.Services;
using ZeiterfassungApi.Services.Interfaces;

namespace ZeiterfassungApi.Services.Implementations;

/// <summary>
/// Implementierung des Benutzerverwaltungsservices
/// </summary>
public class UserService : IUserService
{
    private readonly ZeiterfassungDbContext _context;
    private readonly ILogger<UserService> _logger;
    private readonly IAuditLoggingService _auditService;

    public UserService(
        ZeiterfassungDbContext context,
        ILogger<UserService> logger,
        IAuditLoggingService auditService)
    {
        _context = context ?? throw new ArgumentNullException(nameof(context));
        _logger = logger ?? throw new ArgumentNullException(nameof(logger));
        _auditService = auditService ?? throw new ArgumentNullException(nameof(auditService));
    }

    /// <summary>
    /// Ruft alle Benutzer für Admin-Ansicht ab (ohne gelöschte)
    /// </summary>
    public async Task<IEnumerable<User>> GetAllUsersAsync()
    {
        return await GetAllUsersAsync(includeDeleted: false);
    }

    /// <summary>
    /// Ruft alle Benutzer für Admin-Ansicht ab mit Option für gelöschte
    /// </summary>
    public async Task<IEnumerable<User>> GetAllUsersAsync(bool includeDeleted)
    {
        try
        {
            _logger.LogInformation("Abrufen aller Benutzer für Admin-Ansicht (includeDeleted: {IncludeDeleted})", includeDeleted);

            var query = _context.Users
                .Include(u => u.TimeEntries)
                .AsQueryable();

            if (!includeDeleted)
            {
                query = query.Where(u => !u.IsDeleted);
            }

            var users = await query
                .OrderBy(u => u.LastName)
                .ThenBy(u => u.FirstName)
                .ToListAsync();

            _logger.LogInformation("Erfolgreich {Count} Benutzer abgerufen", users.Count);
            return users;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen aller Benutzer");
            throw;
        }
    }

    /// <summary>
    /// Erstellt einen neuen Benutzer mit temporärem Passwort
    /// </summary>
    public async Task<CreateUserResponse> CreateUserAsync(CreateUserRequest request)
    {
        try
        {
            _logger.LogInformation("Erstelle neuen Benutzer: {FirstName} {LastName}", 
                request.FirstName, request.LastName);

            // Input-Validierung
            if (string.IsNullOrWhiteSpace(request.FirstName) || string.IsNullOrWhiteSpace(request.LastName))
            {
                throw new ArgumentException("Vor- und Nachname sind erforderlich");
            }

            // Prüfen ob Benutzer bereits existiert (Duplikatsprüfung)
            var existingUser = await GetUserByNameAsync(request.FirstName, request.LastName);
            if (existingUser != null)
            {
                _logger.LogWarning("Benutzer {FirstName} {LastName} existiert bereits", 
                    request.FirstName, request.LastName);
                throw new InvalidOperationException($"Benutzer {request.FirstName} {request.LastName} existiert bereits");
            }

            // Temporäres Passwort generieren
            var temporaryPassword = PasswordSecurityService.GenerateSecureTemporaryPassword();
            var hashedPassword = PasswordSecurityService.HashPassword(temporaryPassword);

            // Neuen Benutzer erstellen
            var user = new User
            {
                Id = Guid.NewGuid().ToString(),
                FirstName = request.FirstName.Trim(),
                LastName = request.LastName.Trim(),
                PasswordHash = hashedPassword,
                Role = request.Role?.ToLower() ?? "user",
                IsActivated = request.IsActivated,
                PasswordResetRequired = true,
                CreatedAt = DateTime.UtcNow,
                UpdatedAt = DateTime.UtcNow
            };

            // Benutzer in Datenbank speichern
            _context.Users.Add(user);
            await _context.SaveChangesAsync();

            _logger.LogInformation("Benutzer {UserId} erfolgreich erstellt: {FirstName} {LastName}", 
                user.Id, user.FirstName, user.LastName);

            // Response erstellen
            return new CreateUserResponse
            {
                UserId = user.Id,
                FirstName = user.FirstName,
                LastName = user.LastName,
                Role = user.Role,
                TemporaryPassword = temporaryPassword,
                CreatedAt = user.CreatedAt
            };
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Erstellen des Benutzers {FirstName} {LastName}", 
                request.FirstName, request.LastName);
            throw;
        }
    }

    /// <summary>
    /// Setzt das Passwort eines Benutzers zurück und generiert ein neues temporäres Passwort
    /// </summary>
    public async Task<ResetPasswordResponse> ResetUserPasswordAsync(string userId)
    {
        try
        {
            _logger.LogInformation("Passwort-Reset für Benutzer {UserId}", userId);

            // Input-Validierung
            if (string.IsNullOrWhiteSpace(userId))
            {
                throw new ArgumentException("Benutzer-ID ist erforderlich");
            }

            // Benutzer suchen
            var user = await GetUserByIdAsync(userId);
            if (user == null)
            {
                _logger.LogWarning("Benutzer {UserId} nicht gefunden für Passwort-Reset", userId);
                throw new InvalidOperationException("Benutzer nicht gefunden");
            }

            // Neues temporäres Passwort generieren
            var temporaryPassword = PasswordSecurityService.GenerateSecureTemporaryPassword();
            var hashedPassword = PasswordSecurityService.HashPassword(temporaryPassword);

            // Benutzer aktualisieren
            user.PasswordHash = hashedPassword;
            user.PasswordResetRequired = true;
            // user.IsActivated bleibt wie es ist - es steuert den Account-Status unabhängig vom Passwort-Reset
            user.PasswordResetAt = DateTime.UtcNow;
            user.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            _logger.LogInformation("Passwort erfolgreich zurückgesetzt für Benutzer {UserId}", userId);

            // Response erstellen
            return new ResetPasswordResponse
            {
                UserId = user.Id,
                FirstName = user.FirstName,
                LastName = user.LastName,
                TemporaryPassword = temporaryPassword,
                ResetAt = user.PasswordResetAt.Value,
                Message = "Passwort wurde erfolgreich zurückgesetzt. Der Benutzer muss sich mit dem temporären Passwort anmelden und ein neues Passwort setzen."
            };
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Passwort-Reset für Benutzer {UserId}", userId);
            throw;
        }
    }

    /// <summary>
    /// Sucht einen Benutzer anhand von Vor- und Nachname für Authentifizierung
    /// </summary>
    public async Task<User?> GetUserByNameAsync(string firstName, string lastName)
    {
        try
        {
            if (string.IsNullOrWhiteSpace(firstName) || string.IsNullOrWhiteSpace(lastName))
            {
                return null;
            }

            _logger.LogDebug("Suche Benutzer: {FirstName} {LastName}", firstName, lastName);

            var user = await _context.Users
                .Include(u => u.TimeEntries)
                .FirstOrDefaultAsync(u => u.FirstName == firstName.Trim() && u.LastName == lastName.Trim());

            if (user != null)
            {
                _logger.LogDebug("Benutzer {UserId} gefunden: {FirstName} {LastName}", 
                    user.Id, user.FirstName, user.LastName);
            }

            return user;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Suchen des Benutzers {FirstName} {LastName}", firstName, lastName);
            throw;
        }
    }

    /// <summary>
    /// Ruft einen Benutzer anhand der ID ab
    /// </summary>
    public async Task<User?> GetUserByIdAsync(string userId)
    {
        try
        {
            if (string.IsNullOrWhiteSpace(userId))
            {
                return null;
            }

            _logger.LogDebug("Suche Benutzer mit ID: {UserId}", userId);

            var user = await _context.Users
                .Include(u => u.TimeEntries)
                .FirstOrDefaultAsync(u => u.Id == userId);

            return user;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Abrufen des Benutzers {UserId}", userId);
            throw;
        }
    }

    /// <summary>
    /// Prüft ob ein Benutzer mit dem gegebenen Namen bereits existiert
    /// </summary>
    public async Task<bool> UserExistsAsync(string firstName, string lastName)
    {
        try
        {
            if (string.IsNullOrWhiteSpace(firstName) || string.IsNullOrWhiteSpace(lastName))
            {
                return false;
            }

            var exists = await _context.Users
                .AnyAsync(u => u.FirstName == firstName.Trim() && u.LastName == lastName.Trim());

            _logger.LogDebug("Benutzer {FirstName} {LastName} existiert: {Exists}", 
                firstName, lastName, exists);

            return exists;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Prüfen der Benutzerexistenz {FirstName} {LastName}", 
                firstName, lastName);
            throw;
        }
    }

    /// <summary>
    /// Aktualisiert einen Benutzer
    /// </summary>
    public async Task<User?> UpdateUserAsync(UpdateUserRequest request)
    {
        try
        {
            _logger.LogInformation("Aktualisiere Benutzer {UserId}", request.UserId);

            // Input-Validierung
            if (string.IsNullOrWhiteSpace(request.UserId))
            {
                throw new ArgumentException("Benutzer-ID ist erforderlich");
            }

            // Benutzer suchen
            var user = await GetUserByIdAsync(request.UserId);
            if (user == null)
            {
                _logger.LogWarning("Benutzer {UserId} nicht gefunden für Update", request.UserId);
                return null;
            }

            // Prüfen ob Name geändert wird und bereits existiert
            if (!string.IsNullOrWhiteSpace(request.FirstName) || !string.IsNullOrWhiteSpace(request.LastName))
            {
                var newFirstName = request.FirstName?.Trim() ?? user.FirstName;
                var newLastName = request.LastName?.Trim() ?? user.LastName;

                if (newFirstName != user.FirstName || newLastName != user.LastName)
                {
                    var existingUser = await GetUserByNameAsync(newFirstName, newLastName);
                    if (existingUser != null && existingUser.Id != user.Id)
                    {
                        _logger.LogWarning("Benutzer {FirstName} {LastName} existiert bereits", 
                            newFirstName, newLastName);
                        throw new InvalidOperationException($"Benutzer {newFirstName} {newLastName} existiert bereits");
                    }
                }

                user.FirstName = newFirstName;
                user.LastName = newLastName;
            }

            if (!string.IsNullOrWhiteSpace(request.Role))
            {
                user.Role = request.Role.ToLower();
            }

            if (request.IsActivated.HasValue)
            {
                user.IsActivated = request.IsActivated.Value;
            }

            user.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            _logger.LogInformation("Benutzer {UserId} erfolgreich aktualisiert", user.Id);
            return user;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Fehler beim Aktualisieren des Benutzers {UserId}", request.UserId);
            throw;
        }
    }

    /// <summary>
    /// Soft-Delete eines Benutzers
    /// </summary>
    public async Task<bool> SoftDeleteUserAsync(string userId, string adminId)
    {
        try
        {
            _logger.LogInformation("Soft-Delete für Benutzer {UserId} durch Admin {AdminId}", userId, adminId);

            if (string.IsNullOrWhiteSpace(userId))
            {
                throw new ArgumentException("Benutzer-ID ist erforderlich");
            }

            if (string.IsNullOrWhiteSpace(adminId))
            {
                throw new ArgumentException("Admin-ID ist erforderlich");
            }

            // Selbst-Löschung verhindern
            if (userId == adminId)
            {
                _logger.LogWarning("Admin {AdminId} versuchte sich selbst zu löschen", adminId);
                throw new InvalidOperationException("Sie können sich nicht selbst löschen");
            }

            // Benutzer suchen
            var user = await _context.Users.FirstOrDefaultAsync(u => u.Id == userId);
            if (user == null)
            {
                _logger.LogWarning("Benutzer {UserId} nicht gefunden für Soft-Delete", userId);
                throw new KeyNotFoundException("Benutzer nicht gefunden");
            }

            // Prüfen ob bereits gelöscht
            if (user.IsDeleted)
            {
                _logger.LogWarning("Benutzer {UserId} wurde bereits gelöscht", userId);
                throw new InvalidOperationException("Benutzer wurde bereits gelöscht");
            }

            // Soft-Delete durchführen
            user.IsDeleted = true;
            user.IsActivated = false;
            user.DeletedAt = DateTime.UtcNow;
            user.DeletedBy = adminId;
            user.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            // Audit-Log erstellen
            var admin = await _context.Users.FirstOrDefaultAsync(u => u.Id == adminId);
            var adminName = admin != null ? $"{admin.FirstName} {admin.LastName}" : adminId;

            await _auditService.LogAdminOperationAsync(
                operation: AuditOperations.UserDeleted,
                adminUserId: adminId,
                adminUserName: adminName,
                details: new { DeletedUserId = userId, DeletedUserName = $"{user.FirstName} {user.LastName}" },
                targetUserId: userId
            );

            _logger.LogInformation("Benutzer {UserId} erfolgreich soft-deleted durch Admin {AdminId}", userId, adminId);
            return true;
        }
        catch (Exception ex) when (ex is not ArgumentException && ex is not InvalidOperationException && ex is not KeyNotFoundException)
        {
            _logger.LogError(ex, "Fehler beim Soft-Delete des Benutzers {UserId}", userId);
            throw;
        }
    }
}