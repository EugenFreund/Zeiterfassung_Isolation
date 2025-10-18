using System.ComponentModel.DataAnnotations;

namespace ZeiterfassungApi.Configuration;

/// <summary>
/// Validator für Anwendungskonfiguration beim Startup
/// </summary>
public static class ConfigurationValidator
{
    /// <summary>
    /// Validiert alle kritischen Konfigurationseinstellungen
    /// </summary>
    /// <param name="configuration">Die zu validierende Konfiguration</param>
    /// <param name="environment">Die aktuelle Umgebung</param>
    /// <exception cref="InvalidOperationException">Wird ausgelöst, wenn die Konfiguration ungültig ist</exception>
    public static void ValidateConfiguration(IConfiguration configuration, IWebHostEnvironment environment)
    {
        var errors = new List<string>();

        // Connection String validieren
        ValidateConnectionString(configuration, errors);
        
        // JWT-Einstellungen validieren
        ValidateJwtSettings(configuration, errors, environment);
        
        // CORS-Einstellungen validieren
        ValidateCorsSettings(configuration, errors, environment);
        
        // Database-Einstellungen validieren
        ValidateDatabaseSettings(configuration, errors);
        
        // Health Check-Einstellungen validieren
        ValidateHealthCheckSettings(configuration, errors);

        if (errors.Any())
        {
            var errorMessage = "Konfigurationsfehler gefunden:\n" + string.Join("\n", errors);
            throw new InvalidOperationException(errorMessage);
        }
    }

    private static void ValidateConnectionString(IConfiguration configuration, List<string> errors)
    {
        var connectionString = configuration.GetConnectionString("DefaultConnection");
        
        if (string.IsNullOrWhiteSpace(connectionString))
        {
            errors.Add("- DefaultConnection ConnectionString ist nicht konfiguriert");
            return;
        }

        // Überprüfe, ob Connection String Environment Variables verwendet
        if (connectionString.Contains("${") && connectionString.Contains("}"))
        {
            // Environment Variable Format erkannt - validiere, dass sie gesetzt sind
            var envVarPattern = @"\$\{([^}]+)\}";
            var matches = System.Text.RegularExpressions.Regex.Matches(connectionString, envVarPattern);
            
            foreach (System.Text.RegularExpressions.Match match in matches)
            {
                var envVarName = match.Groups[1].Value;
                var envVarValue = Environment.GetEnvironmentVariable(envVarName);
                
                if (string.IsNullOrWhiteSpace(envVarValue))
                {
                    errors.Add($"- Environment Variable '{envVarName}' ist nicht gesetzt");
                }
            }
        }
    }

    private static void ValidateJwtSettings(IConfiguration configuration, List<string> errors, IWebHostEnvironment environment)
    {
        var jwtSettings = configuration.GetSection(JwtSettings.SectionName).Get<JwtSettings>();
        
        if (jwtSettings == null)
        {
            errors.Add("- JWT-Einstellungen sind nicht konfiguriert");
            return;
        }

        if (string.IsNullOrWhiteSpace(jwtSettings.SecretKey))
        {
            errors.Add("- JWT SecretKey ist nicht konfiguriert");
        }
        else if (jwtSettings.SecretKey.Length < 32)
        {
            errors.Add("- JWT SecretKey muss mindestens 32 Zeichen lang sein");
        }

        if (string.IsNullOrWhiteSpace(jwtSettings.Issuer))
        {
            errors.Add("- JWT Issuer ist nicht konfiguriert");
        }

        if (string.IsNullOrWhiteSpace(jwtSettings.Audience))
        {
            errors.Add("- JWT Audience ist nicht konfiguriert");
        }

        if (jwtSettings.ExpirationInMinutes <= 0)
        {
            errors.Add("- JWT ExpirationInMinutes muss größer als 0 sein");
        }

        // In Production sollte der SecretKey nicht der Default-Wert sein
        if (environment.IsProduction() && 
            (jwtSettings.SecretKey.Contains("your-super-secret") || 
             jwtSettings.SecretKey.Contains("development")))
        {
            errors.Add("- JWT SecretKey sollte in Production nicht der Default-Wert sein");
        }
    }

    private static void ValidateCorsSettings(IConfiguration configuration, List<string> errors, IWebHostEnvironment environment)
    {
        var corsSettings = configuration.GetSection(CorsSettings.SectionName).Get<CorsSettings>();
        
        if (corsSettings == null)
        {
            errors.Add("- CORS-Einstellungen sind nicht konfiguriert");
            return;
        }

        // In Production sollten spezifische Origins konfiguriert sein
        if (environment.IsProduction())
        {
            if (corsSettings.AllowedOrigins == null || corsSettings.AllowedOrigins.Length == 0)
            {
                errors.Add("- CORS AllowedOrigins müssen in Production konfiguriert sein");
            }
            else if (corsSettings.AllowedOrigins.Any(origin => origin == "*"))
            {
                errors.Add("- CORS AllowedOrigins sollten in Production nicht '*' enthalten");
            }
        }
    }

    private static void ValidateDatabaseSettings(IConfiguration configuration, List<string> errors)
    {
        var databaseSettings = configuration.GetSection(DatabaseSettings.SectionName).Get<DatabaseSettings>();
        
        if (databaseSettings != null)
        {
            var validationContext = new ValidationContext(databaseSettings);
            var validationResults = new List<ValidationResult>();
            
            if (!Validator.TryValidateObject(databaseSettings, validationContext, validationResults, true))
            {
                foreach (var validationResult in validationResults)
                {
                    errors.Add($"- Database Settings: {validationResult.ErrorMessage}");
                }
            }
        }
    }

    private static void ValidateHealthCheckSettings(IConfiguration configuration, List<string> errors)
    {
        var healthCheckSettings = configuration.GetSection(HealthCheckSettings.SectionName).Get<HealthCheckSettings>();
        
        if (healthCheckSettings != null)
        {
            var validationContext = new ValidationContext(healthCheckSettings);
            var validationResults = new List<ValidationResult>();
            
            if (!Validator.TryValidateObject(healthCheckSettings, validationContext, validationResults, true))
            {
                foreach (var validationResult in validationResults)
                {
                    errors.Add($"- Health Check Settings: {validationResult.ErrorMessage}");
                }
            }
        }
    }
}