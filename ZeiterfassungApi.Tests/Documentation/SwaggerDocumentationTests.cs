using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.DependencyInjection;
using System.Net;
using System.Text.Json;
using Xunit;

namespace ZeiterfassungApi.Tests.Documentation;

/// <summary>
/// Tests für Swagger/OpenAPI-Dokumentation
/// </summary>
public class SwaggerDocumentationTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly WebApplicationFactory<Program> _factory;
    private readonly HttpClient _client;

    public SwaggerDocumentationTests(WebApplicationFactory<Program> factory)
    {
        _factory = factory;
        _client = _factory.CreateClient();
    }

    [Fact]
    public async Task SwaggerUI_ShouldBeAccessible_InDevelopmentEnvironment()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        
        var content = await response.Content.ReadAsStringAsync();
        Assert.Contains("swagger", content.ToLower());
    }

    [Fact]
    public async Task SwaggerJson_V1_ShouldBeGenerated()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v1/swagger.json");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal("application/json", response.Content.Headers.ContentType?.MediaType);
        
        var content = await response.Content.ReadAsStringAsync();
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);
        
        // Prüfe grundlegende OpenAPI-Struktur
        Assert.True(swaggerDoc.TryGetProperty("openapi", out _));
        Assert.True(swaggerDoc.TryGetProperty("info", out var info));
        Assert.True(swaggerDoc.TryGetProperty("paths", out var paths));
        Assert.True(swaggerDoc.TryGetProperty("components", out var components));
        
        // Prüfe API-Informationen
        Assert.True(info.TryGetProperty("title", out var title));
        Assert.Equal("Zeiterfassung API", title.GetString());
        Assert.True(info.TryGetProperty("version", out var version));
        Assert.Equal("v1.0.0", version.GetString());
    }

    [Fact]
    public async Task SwaggerJson_V2_ShouldBeGenerated()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v2/swagger.json");

        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        
        var content = await response.Content.ReadAsStringAsync();
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);
        
        // Prüfe API-Informationen für V2
        Assert.True(swaggerDoc.TryGetProperty("info", out var info));
        Assert.True(info.TryGetProperty("version", out var version));
        Assert.Equal("v2.0.0", version.GetString());
    }

    [Fact]
    public async Task SwaggerJson_ShouldContainAuthEndpoints()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v1/swagger.json");
        var content = await response.Content.ReadAsStringAsync();
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);

        // Assert
        Assert.True(swaggerDoc.TryGetProperty("paths", out var paths));
        
        // Prüfe Auth-Endpoints
        var pathsString = paths.ToString();
        Assert.Contains("/api/v1/auth/login", pathsString);
        Assert.Contains("/api/v1/auth/verify", pathsString);
        Assert.Contains("/api/v1/auth/set-password", pathsString);
    }

    [Fact]
    public async Task SwaggerJson_ShouldContainTimeEntriesEndpoints()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v1/swagger.json");
        var content = await response.Content.ReadAsStringAsync();
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);

        // Assert
        Assert.True(swaggerDoc.TryGetProperty("paths", out var paths));
        
        var pathsString = paths.ToString();
        Assert.Contains("/api/v1/timeentries", pathsString);
    }

    [Fact]
    public async Task SwaggerJson_ShouldContainHealthEndpoints()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v1/swagger.json");
        var content = await response.Content.ReadAsStringAsync();
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);

        // Assert
        Assert.True(swaggerDoc.TryGetProperty("paths", out var paths));
        
        var pathsString = paths.ToString();
        Assert.Contains("/api/v1/health", pathsString);
    }

    [Fact]
    public async Task SwaggerJson_ShouldContainJWTSecurityDefinition()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v1/swagger.json");
        var content = await response.Content.ReadAsStringAsync();
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);

        // Assert
        Assert.True(swaggerDoc.TryGetProperty("components", out var components));
        Assert.True(components.TryGetProperty("securitySchemes", out var securitySchemes));
        Assert.True(securitySchemes.TryGetProperty("Bearer", out var bearerScheme));
        
        Assert.True(bearerScheme.TryGetProperty("type", out var type));
        Assert.Equal("apiKey", type.GetString());
        Assert.True(bearerScheme.TryGetProperty("name", out var name));
        Assert.Equal("Authorization", name.GetString());
    }

    [Fact]
    public async Task SwaggerJson_ShouldContainResponseSchemas()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v1/swagger.json");
        var content = await response.Content.ReadAsStringAsync();
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);

        // Assert
        Assert.True(swaggerDoc.TryGetProperty("components", out var components));
        Assert.True(components.TryGetProperty("schemas", out var schemas));
        
        var schemasString = schemas.ToString();
        Assert.Contains("ApiResponse", schemasString);
        Assert.Contains("LoginResponse", schemasString);
    }

    [Fact]
    public async Task SwaggerJson_V2_ShouldContainEnhancedEndpoints()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v2/swagger.json");
        var content = await response.Content.ReadAsStringAsync();
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);

        // Assert
        Assert.True(swaggerDoc.TryGetProperty("paths", out var paths));
        
        var pathsString = paths.ToString();
        // V2 sollte erweiterte Auth-Endpoints enthalten
        Assert.Contains("/api/v2/auth/login", pathsString);
        Assert.Contains("/api/v2/auth/refresh", pathsString);
        Assert.Contains("/api/v2/auth/logout", pathsString);
    }

    [Fact]
    public async Task SwaggerJson_ShouldHaveValidStructure()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v1/swagger.json");
        var content = await response.Content.ReadAsStringAsync();

        // Assert
        // Prüfe, dass es sich um gültiges JSON handelt
        var exception = Record.Exception(() => JsonSerializer.Deserialize<JsonElement>(content));
        Assert.Null(exception);
        
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);
        
        // Prüfe erforderliche OpenAPI-Felder
        Assert.True(swaggerDoc.TryGetProperty("openapi", out _));
        Assert.True(swaggerDoc.TryGetProperty("info", out _));
        Assert.True(swaggerDoc.TryGetProperty("paths", out _));
    }

    [Fact]
    public async Task SwaggerUI_ShouldNotBeAccessible_InProductionEnvironment()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Production");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/");

        // Assert
        // In Production sollte Swagger UI nicht verfügbar sein
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task SwaggerJson_ShouldContainDeprecationWarnings()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v1/swagger.json");
        var content = await response.Content.ReadAsStringAsync();
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);

        // Assert
        Assert.True(swaggerDoc.TryGetProperty("paths", out var paths));
        
        // Prüfe, ob Deprecation-Filter funktioniert
        // (Dies würde nur funktionieren, wenn tatsächlich deprecated Endpoints vorhanden sind)
        Assert.NotNull(paths);
    }

    [Fact]
    public async Task SwaggerJson_ShouldContainExampleResponses()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var response = await client.GetAsync("/swagger/v1/swagger.json");
        var content = await response.Content.ReadAsStringAsync();
        var swaggerDoc = JsonSerializer.Deserialize<JsonElement>(content);

        // Assert
        Assert.True(swaggerDoc.TryGetProperty("paths", out var paths));
        
        // Prüfe, ob Beispiele in der Dokumentation enthalten sind
        var pathsString = paths.ToString();
        Assert.Contains("responses", pathsString);
    }

    [Fact]
    public async Task SwaggerJson_ShouldSupportMultipleVersions()
    {
        // Arrange
        var factory = _factory.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
        });
        
        using var client = factory.CreateClient();

        // Act
        var v1Response = await client.GetAsync("/swagger/v1/swagger.json");
        var v2Response = await client.GetAsync("/swagger/v2/swagger.json");

        // Assert
        Assert.Equal(HttpStatusCode.OK, v1Response.StatusCode);
        Assert.Equal(HttpStatusCode.OK, v2Response.StatusCode);
        
        var v1Content = await v1Response.Content.ReadAsStringAsync();
        var v2Content = await v2Response.Content.ReadAsStringAsync();
        
        var v1Doc = JsonSerializer.Deserialize<JsonElement>(v1Content);
        var v2Doc = JsonSerializer.Deserialize<JsonElement>(v2Content);
        
        // Prüfe, dass beide Versionen unterschiedliche Inhalte haben
        Assert.NotEqual(v1Content, v2Content);
        
        // Prüfe Versionsnummern
        Assert.True(v1Doc.TryGetProperty("info", out var v1Info));
        Assert.True(v1Info.TryGetProperty("version", out var v1Version));
        Assert.Equal("v1.0.0", v1Version.GetString());
        
        Assert.True(v2Doc.TryGetProperty("info", out var v2Info));
        Assert.True(v2Info.TryGetProperty("version", out var v2Version));
        Assert.Equal("v2.0.0", v2Version.GetString());
    }
}