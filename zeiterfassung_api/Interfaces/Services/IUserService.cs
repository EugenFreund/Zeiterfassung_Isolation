using ZeiterfassungApi.DTOs;
using ZeiterfassungApi.Models;

namespace ZeiterfassungApi.Interfaces.Services;

/// <summary>
/// Interface für Benutzerverwaltungsservices
/// </summary>
public interface IUserService
{
    /// <summary>
    /// Ruft alle Benutzer für Admin-Ansicht ab
    /// </summary>
    /// <returns>Liste aller Benutzer mit Admin-Informationen</returns>
    Task<IEnumerable<User>> GetAllUsersAsync();

    /// <summary>
    /// Erstellt einen neuen Benutzer mit temporärem Passwort
    /// </summary>
    /// <param name="request">Benutzer-Erstellungsanfrage</param>
    /// <returns>Erstellter Benutzer mit temporärem Passwort</returns>
    Task<CreateUserResponse> CreateUserAsync(CreateUserRequest request);

    /// <summary>
    /// Setzt das Passwort eines Benutzers zurück und generiert ein neues temporäres Passwort
    /// </summary>
    /// <param name="userId">ID des Benutzers</param>
    /// <returns>Neues temporäres Passwort</returns>
    Task<ResetPasswordResponse> ResetUserPasswordAsync(string userId);

    /// <summary>
    /// Sucht einen Benutzer anhand von Vor- und Nachname für Authentifizierung
    /// </summary>
    /// <param name="firstName">Vorname des Benutzers</param>
    /// <param name="lastName">Nachname des Benutzers</param>
    /// <returns>Gefundener Benutzer oder null</returns>
    Task<User?> GetUserByNameAsync(string firstName, string lastName);

    /// <summary>
    /// Ruft einen Benutzer anhand der ID ab
    /// </summary>
    /// <param name="userId">ID des Benutzers</param>
    /// <returns>Gefundener Benutzer oder null</returns>
    Task<User?> GetUserByIdAsync(string userId);

    /// <summary>
    /// Prüft ob ein Benutzer mit dem gegebenen Namen bereits existiert
    /// </summary>
    /// <param name="firstName">Vorname</param>
    /// <param name="lastName">Nachname</param>
    /// <returns>True wenn Benutzer bereits existiert</returns>
    Task<bool> UserExistsAsync(string firstName, string lastName);

    /// <summary>
    /// Aktualisiert einen Benutzer
    /// </summary>
    /// <param name="request">Update-Anfrage</param>
    /// <returns>Aktualisierter Benutzer</returns>
    Task<User?> UpdateUserAsync(UpdateUserRequest request);
}