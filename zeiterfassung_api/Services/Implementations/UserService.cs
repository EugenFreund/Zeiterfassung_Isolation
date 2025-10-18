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
    /// Ruft alle Benutzer für Admin-Ansicht ab
    /// </summary>
    public async Task<IEnumerable<User>> GetAllUsersAsync()
    {
        try
        {
            _logger.LogInformation("Abrufen aller Benutzer für Admin-Ansicht");

            var users = await _context.Users
                .Include(u => u.TimeEntries)
                .OrderBy(u => u.Nachname)
                .ThenBy(u => u.Vorname)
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
                Vorname = request.FirstName.Trim(),
                Nachname = request.LastName.Trim(),
                PasswordHash = hashedPassword,
                Rolle = request.Role?.ToLower() ?? "user",
                IsActivated = false, // Benutzer muss erst Passwort setzen
                PasswordResetRequired = true,
                CreatedAt = DateTime.UtcNow,
                UpdatedAt = DateTime.UtcNow
            };

            // Benutzer in Datenbank speichern
            _context.Users.Add(user);
            await _context.SaveChangesAsync();

            _logger.LogInformation("Benutzer {UserId} erfolgreich erstellt: {FirstName} {LastName}", 
                user.Id, user.Vorname, user.Nachname);

            // Response erstellen
            return new CreateUserResponse
            {
                UserId = user.Id,
                FirstName = user.Vorname,
                LastName = user.Nachname,
                Role = user.Rolle,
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
            user.IsActivated = false; // Benutzer muss Passwort neu setzen
            user.PasswordResetAt = DateTime.UtcNow;
            user.UpdatedAt = DateTime.UtcNow;

            await _context.SaveChangesAsync();

            _logger.LogInformation("Passwort erfolgreich zurückgesetzt für Benutzer {UserId}", userId);

            // Response erstellen
            return new ResetPasswordResponse
            {
                UserId = user.Id,
                FirstName = user.Vorname,
                LastName = user.Nachname,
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
                .FirstOrDefaultAsync(u => u.Vorname == firstName.Trim() && u.Nachname == lastName.Trim());

            if (user != null)
            {
                _logger.LogDebug("Benutzer {UserId} gefunden: {FirstName} {LastName}", 
                    user.Id, user.Vorname, user.Nachname);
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
                .AnyAsync(u => u.Vorname == firstName.Trim() && u.Nachname == lastName.Trim());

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
                var newFirstName = request.FirstName?.Trim() ?? user.Vorname;
                var newLastName = request.LastName?.Trim() ?? user.Nachname;

                // Nur prüfen wenn sich der Name tatsächlich ändert
                if (newFirstName != user.Vorname || newLastName != user.Nachname)
                {
                    var existingUser = await GetUserByNameAsync(newFirstName, newLastName);
                    if (existingUser != null && existingUser.Id != user.Id)
                    {
                        _logger.LogWarning("Benutzer {FirstName} {LastName} existiert bereits", 
                            newFirstName, newLastName);
                        throw new InvalidOperationException($"Benutzer {newFirstName} {newLastName} existiert bereits");
                    }
                }

                user.Vorname = newFirstName;
                user.Nachname = newLastName;
            }

            // Weitere Felder aktualisieren
            if (!string.IsNullOrWhiteSpace(request.Role))
            {
                user.Rolle = request.Role.ToLower();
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
}