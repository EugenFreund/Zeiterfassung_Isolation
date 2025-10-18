using Microsoft.OpenApi.Models;
using Swashbuckle.AspNetCore.SwaggerGen;
using System.Reflection;

namespace ZeiterfassungApi.Configuration;

/// <summary>
/// Swagger Operation Filter für Deprecation-Warnungen
/// </summary>
public class DeprecationOperationFilter : IOperationFilter
{
    public void Apply(OpenApiOperation operation, OperationFilterContext context)
    {
        // Prüfe auf Obsolete-Attribut
        var obsoleteAttribute = context.MethodInfo.GetCustomAttribute<ObsoleteAttribute>();
        if (obsoleteAttribute != null)
        {
            operation.Deprecated = true;
            
            // Füge Deprecation-Warnung zur Beschreibung hinzu
            var deprecationMessage = string.IsNullOrEmpty(obsoleteAttribute.Message) 
                ? "Diese API-Version ist veraltet und wird in einer zukünftigen Version entfernt."
                : obsoleteAttribute.Message;
                
            operation.Description = string.IsNullOrEmpty(operation.Description)
                ? $"⚠️ **DEPRECATED**: {deprecationMessage}"
                : $"{operation.Description}\n\n⚠️ **DEPRECATED**: {deprecationMessage}";
        }

        // Prüfe auf API-Version-Attribute
        var apiVersionAttributes = context.MethodInfo.DeclaringType?
            .GetCustomAttributes<Asp.Versioning.ApiVersionAttribute>();

        if (apiVersionAttributes != null)
        {
            var versions = apiVersionAttributes.SelectMany(attr => attr.Versions).ToList();
            
            if (versions.Any())
            {
                var versionInfo = string.Join(", ", versions.Select(v => $"v{v}"));
                
                // Füge Versionsinformationen zu den Tags hinzu
                if (operation.Tags == null)
                    operation.Tags = new List<OpenApiTag>();

                // Prüfe ob es sich um eine ältere Version handelt
                var latestVersion = versions.Max();
                var currentVersion = versions.FirstOrDefault();
                
                if (currentVersion != null && currentVersion < latestVersion)
                {
                    operation.Summary = $"[v{currentVersion}] {operation.Summary ?? ""}";
                    
                    if (!operation.Deprecated)
                    {
                        var upgradeMessage = $"Diese Version (v{currentVersion}) wird noch unterstützt, aber v{latestVersion} ist verfügbar.";
                        operation.Description = string.IsNullOrEmpty(operation.Description)
                            ? $"ℹ️ **VERSION INFO**: {upgradeMessage}"
                            : $"{operation.Description}\n\nℹ️ **VERSION INFO**: {upgradeMessage}";
                    }
                }
            }
        }
    }
}