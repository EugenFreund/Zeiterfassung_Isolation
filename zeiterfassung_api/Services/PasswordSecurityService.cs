using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;

namespace ZeiterfassungApi.Services;

/// <summary>
/// Service für Passwort-Sicherheitsfunktionen
/// </summary>
public static class PasswordSecurityService
{
    private const int BcryptWorkFactor = 12; // Sicherheitsfaktor für BCrypt
    private const int TemporaryPasswordLength = 12;
    
    // Zeichen für temporäre Passwörter (ohne verwirrende Zeichen wie 0, O, l, I)
    private const string PasswordChars = "ABCDEFGHJKMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789!@#$%&*";

    /// <summary>
    /// Hasht ein Passwort mit BCrypt und Salt
    /// </summary>
    /// <param name="password">Das zu hashende Passwort</param>
    /// <returns>Gehashtes Passwort</returns>
    public static string HashPassword(string password)
    {
        if (string.IsNullOrWhiteSpace(password))
            throw new ArgumentException("Passwort darf nicht leer sein", nameof(password));

        return BCrypt.Net.BCrypt.HashPassword(password, BcryptWorkFactor);
    }

    /// <summary>
    /// Verifiziert ein Passwort gegen einen Hash
    /// </summary>
    /// <param name="password">Das zu verifizierende Passwort</param>
    /// <param name="hash">Der gespeicherte Hash</param>
    /// <returns>True wenn das Passwort korrekt ist</returns>
    public static bool VerifyPassword(string password, string hash)
    {
        if (string.IsNullOrWhiteSpace(password) || string.IsNullOrWhiteSpace(hash))
            return false;

        try
        {
            return BCrypt.Net.BCrypt.Verify(password, hash);
        }
        catch
        {
            return false;
        }
    }

    /// <summary>
    /// Validiert die Stärke eines Passworts
    /// </summary>
    /// <param name="password">Das zu validierende Passwort</param>
    /// <returns>PasswordValidationResult mit Validierungsergebnis</returns>
    public static PasswordValidationResult ValidatePasswordStrength(string password)
    {
        var result = new PasswordValidationResult();

        if (string.IsNullOrWhiteSpace(password))
        {
            result.IsValid = false;
            result.Errors.Add("Passwort darf nicht leer sein");
            return result;
        }

        // Mindestlänge prüfen
        if (password.Length < 8)
        {
            result.IsValid = false;
            result.Errors.Add("Passwort muss mindestens 8 Zeichen lang sein");
        }

        // Großbuchstaben prüfen
        if (!Regex.IsMatch(password, @"[A-Z]"))
        {
            result.IsValid = false;
            result.Errors.Add("Passwort muss mindestens einen Großbuchstaben enthalten");
        }

        // Kleinbuchstaben prüfen
        if (!Regex.IsMatch(password, @"[a-z]"))
        {
            result.IsValid = false;
            result.Errors.Add("Passwort muss mindestens einen Kleinbuchstaben enthalten");
        }

        // Zahlen prüfen
        if (!Regex.IsMatch(password, @"[0-9]"))
        {
            result.IsValid = false;
            result.Errors.Add("Passwort muss mindestens eine Zahl enthalten");
        }

        // Sonderzeichen prüfen (optional, aber empfohlen)
        if (!Regex.IsMatch(password, @"[!@#$%^&*()_+\-=\[\]{};':""\\|,.<>\/?]"))
        {
            result.Warnings.Add("Passwort sollte mindestens ein Sonderzeichen enthalten für erhöhte Sicherheit");
        }

        // Maximallänge prüfen (verhindert DoS-Attacken)
        if (password.Length > 128)
        {
            result.IsValid = false;
            result.Errors.Add("Passwort darf nicht länger als 128 Zeichen sein");
        }

        result.IsValid = result.Errors.Count == 0;
        return result;
    }

    /// <summary>
    /// Generiert ein sicheres temporäres Passwort
    /// </summary>
    /// <returns>Temporäres Passwort mit 12 Zeichen</returns>
    public static string GenerateTemporaryPassword()
    {
        using var rng = RandomNumberGenerator.Create();
        var password = new StringBuilder(TemporaryPasswordLength);
        var buffer = new byte[4];

        for (int i = 0; i < TemporaryPasswordLength; i++)
        {
            rng.GetBytes(buffer);
            var randomIndex = Math.Abs(BitConverter.ToInt32(buffer, 0)) % PasswordChars.Length;
            password.Append(PasswordChars[randomIndex]);
        }

        // Sicherstellen, dass das generierte Passwort die Anforderungen erfüllt
        var generatedPassword = password.ToString();
        var validation = ValidatePasswordStrength(generatedPassword);
        
        // Falls das generierte Passwort nicht stark genug ist, erneut generieren
        if (!validation.IsValid)
        {
            return GenerateTemporaryPassword(); // Rekursiver Aufruf
        }

        return generatedPassword;
    }

    /// <summary>
    /// Generiert ein sicheres temporäres Passwort mit garantierten Anforderungen
    /// </summary>
    /// <returns>Temporäres Passwort das alle Sicherheitsanforderungen erfüllt</returns>
    public static string GenerateSecureTemporaryPassword()
    {
        using var rng = RandomNumberGenerator.Create();
        var password = new StringBuilder(TemporaryPasswordLength);

        // Mindestens ein Zeichen aus jeder Kategorie garantieren
        var uppercase = "ABCDEFGHJKMNPQRSTUVWXYZ";
        var lowercase = "abcdefghjkmnpqrstuvwxyz";
        var numbers = "23456789";
        var special = "!@#$%&*";

        // Ein Zeichen aus jeder Kategorie hinzufügen
        password.Append(GetRandomChar(rng, uppercase));
        password.Append(GetRandomChar(rng, lowercase));
        password.Append(GetRandomChar(rng, numbers));
        password.Append(GetRandomChar(rng, special));

        // Restliche Zeichen zufällig aus allen Kategorien
        for (int i = 4; i < TemporaryPasswordLength; i++)
        {
            password.Append(GetRandomChar(rng, PasswordChars));
        }

        // Zeichen mischen für bessere Sicherheit
        return ShuffleString(rng, password.ToString());
    }

    /// <summary>
    /// Prüft ob ein Passwort zurückgesetzt werden muss
    /// </summary>
    /// <param name="user">Der zu prüfende Benutzer</param>
    /// <returns>True wenn ein Passwort-Reset erforderlich ist</returns>
    public static bool IsPasswordResetRequired(Models.User user)
    {
        if (user == null)
            return false;

        // Passwort-Reset erforderlich wenn explizit markiert
        if (user.PasswordResetRequired)
            return true;

        // Passwort-Reset erforderlich wenn Passwort älter als 90 Tage
        if (user.PasswordResetAt.HasValue && 
            user.PasswordResetAt.Value.AddDays(90) < DateTime.UtcNow)
            return true;

        return false;
    }

    private static char GetRandomChar(RandomNumberGenerator rng, string chars)
    {
        var buffer = new byte[4];
        rng.GetBytes(buffer);
        var randomIndex = Math.Abs(BitConverter.ToInt32(buffer, 0)) % chars.Length;
        return chars[randomIndex];
    }

    private static string ShuffleString(RandomNumberGenerator rng, string input)
    {
        var chars = input.ToCharArray();
        var buffer = new byte[4];

        for (int i = chars.Length - 1; i > 0; i--)
        {
            rng.GetBytes(buffer);
            var randomIndex = Math.Abs(BitConverter.ToInt32(buffer, 0)) % (i + 1);
            (chars[i], chars[randomIndex]) = (chars[randomIndex], chars[i]);
        }

        return new string(chars);
    }
}

/// <summary>
/// Ergebnis einer Passwort-Validierung
/// </summary>
public class PasswordValidationResult
{
    /// <summary>
    /// Gibt an, ob das Passwort gültig ist
    /// </summary>
    public bool IsValid { get; set; } = true;

    /// <summary>
    /// Liste der Validierungsfehler
    /// </summary>
    public List<string> Errors { get; set; } = new();

    /// <summary>
    /// Liste der Warnungen (nicht kritisch)
    /// </summary>
    public List<string> Warnings { get; set; } = new();

    /// <summary>
    /// Kombinierte Fehlermeldung
    /// </summary>
    public string ErrorMessage => string.Join("; ", Errors);

    /// <summary>
    /// Kombinierte Warnmeldung
    /// </summary>
    public string WarningMessage => string.Join("; ", Warnings);
}