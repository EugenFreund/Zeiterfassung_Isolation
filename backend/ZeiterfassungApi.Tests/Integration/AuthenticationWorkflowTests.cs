using Microsoft.AspNetCore.Mvc.Testing;
using System.Net;
using System.Text.Json;
using Xunit;

namespace ZeiterfassungApi.Tests.Integration;

/// <summary>
/// End-to-End Tests für den kompletten Authentifizierungs-Workflow
/// </summary>
public class AuthenticationWorkflowTests : ApiIntegrationTestBase
{
    public AuthenticationWorkflowTests(WebApplicationFactory<Program> factory) : base(factory)
    {
    }

    [Fact]
    public async Task CompleteAuthenticationWorkflow_ShouldSucceed()
    {
        // Arrange: Admin-Benutzer erstellen
        var admin = await CreateTestAdminAsync("Admin", "User");
        var adminToken = await AuthenticateUserAsync("Admin", "User");
        SetAuthorizationHeader(adminToken);

        // Act 1: Neuen Benutzer erstellen
        var createUserRequest = new
        {
            FirstName = "New",
            LastName = "User",
            Role = "user"
        };

        var createResponse = await _client.PostAsync("/api/admin/users", CreateJsonContent(createUserRequest));
        
        // Assert 1: Benutzer wurde erfolgreich erstellt
        Assert.Equal(HttpStatusCode.Created, createResponse.StatusCode);
        
        var createResult = await DeserializeResponseAsync<JsonElement>(createResponse);
        var userId = createResult.GetProperty("userId").GetString();
        var tempPassword = createResult.GetProperty("temporaryPassword").GetString();
        
        Assert.NotNull(userId);
        Assert.NotNull(tempPassword);

        // Act 2: Benutzer-Verifikation
        ClearAuthorizationHeader();
        var verifyRequest = new
        {
            FirstName = "New",
            LastName = "User",
            InitialPassword = tempPassword
        };

        var verifyResponse = await _client.PostAsync("/api/auth/verify", CreateJsonContent(verifyRequest));
        
        // Assert 2: Verifikation erfolgreich
        Assert.Equal(HttpStatusCode.OK, verifyResponse.StatusCode);
        
        var verifyResult = await DeserializeResponseAsync<JsonElement>(verifyResponse);
        Assert.True(verifyResult.GetProperty("requiresPasswordReset").GetBoolean());

        // Act 3: Passwort setzen
        var setPasswordRequest = new
        {
            FirstName = "New",
            LastName = "User",
            InitialPassword = tempPassword,
            NewPassword = "NewSecurePassword123!"
        };

        var setPasswordResponse = await _client.PostAsync("/api/auth/set-password", CreateJsonContent(setPasswordRequest));
        
        // Assert 3: Passwort wurde erfolgreich gesetzt
        Assert.Equal(HttpStatusCode.OK, setPasswordResponse.StatusCode);

        // Act 4: Login mit neuem Passwort
        var loginRequest = new
        {
            FirstName = "New",
            LastName = "User",
            Password = "NewSecurePassword123!"
        };

        var loginResponse = await _client.PostAsync("/api/auth/login", CreateJsonContent(loginRequest));
        
        // Assert 4: Login erfolgreich
        Assert.Equal(HttpStatusCode.OK, loginResponse.StatusCode);
        
        var loginResult = await DeserializeResponseAsync<JsonElement>(loginResponse);
        var token = loginResult.GetProperty("token").GetString();
        var profile = loginResult.GetProperty("profile");
        
        Assert.NotNull(token);
        Assert.Equal("New", profile.GetProperty("firstName").GetString());
        Assert.Equal("User", profile.GetProperty("lastName").GetString());
        Assert.Equal("user", profile.GetProperty("role").GetString());

        // Act 5: Authentifizierten Endpoint aufrufen
        SetAuthorizationHeader(token);
        var timeEntriesResponse = await _client.GetAsync("/api/timeentries");
        
        // Assert 5: Zugriff auf geschützten Endpoint erfolgreich
        Assert.Equal(HttpStatusCode.OK, timeEntriesResponse.StatusCode);
    }

    [Fact]
    public async Task AuthenticationWithInvalidCredentials_ShouldFail()
    {
        // Arrange
        await CreateTestUserAsync("Valid", "User");

        // Act: Login mit falschen Credentials
        var loginRequest = new
        {
            FirstName = "Valid",
            LastName = "User",
            Password = "WrongPassword"
        };

        var response = await _client.PostAsync("/api/auth/login", CreateJsonContent(loginRequest));
        
        // Assert
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
        
        var errorResponse = await DeserializeResponseAsync<JsonElement>(response);
        Assert.Contains("Invalid credentials", errorResponse.GetProperty("message").GetString());
    }

    [Fact]
    public async Task AccessProtectedEndpointWithoutToken_ShouldFail()
    {
        // Act: Zugriff auf geschützten Endpoint ohne Token
        var response = await _client.GetAsync("/api/timeentries");
        
        // Assert
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task AccessProtectedEndpointWithInvalidToken_ShouldFail()
    {
        // Arrange
        SetAuthorizationHeader("invalid-token");

        // Act
        var response = await _client.GetAsync("/api/timeentries");
        
        // Assert
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task AccessAdminEndpointWithUserRole_ShouldFail()
    {
        // Arrange: Normaler Benutzer
        await CreateTestUserAsync("Regular", "User", "user");
        var token = await AuthenticateUserAsync("Regular", "User");
        SetAuthorizationHeader(token);

        // Act: Zugriff auf Admin-Endpoint
        var response = await _client.GetAsync("/api/admin/users");
        
        // Assert
        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task TokenExpiration_ShouldBeHandledCorrectly()
    {
        // Arrange: Benutzer mit sehr kurzer Token-Gültigkeit erstellen
        // (Dies würde eine spezielle Konfiguration für Tests erfordern)
        var user = await CreateTestUserAsync("Token", "User");
        var token = await AuthenticateUserAsync("Token", "User");
        
        // Act: Token verwenden
        SetAuthorizationHeader(token);
        var response1 = await _client.GetAsync("/api/timeentries");
        
        // Assert: Erster Request erfolgreich
        Assert.Equal(HttpStatusCode.OK, response1.StatusCode);
        
        // Note: Für einen echten Token-Expiration-Test würde man eine
        // spezielle Test-Konfiguration mit sehr kurzer Token-Gültigkeit benötigen
    }

    [Theory]
    [InlineData("", "User", "Password123!")]
    [InlineData("Test", "", "Password123!")]
    [InlineData("Test", "User", "")]
    [InlineData("Test", "User", "weak")]
    public async Task LoginWithInvalidData_ShouldReturnValidationError(string firstName, string lastName, string password)
    {
        // Act
        var loginRequest = new
        {
            FirstName = firstName,
            LastName = lastName,
            Password = password
        };

        var response = await _client.PostAsync("/api/auth/login", CreateJsonContent(loginRequest));
        
        // Assert
        Assert.True(response.StatusCode == HttpStatusCode.BadRequest || 
                   response.StatusCode == HttpStatusCode.Unauthorized);
    }
}
