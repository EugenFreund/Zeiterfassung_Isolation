using Microsoft.AspNetCore.Mvc.Testing;
using System.Net;
using System.Text.Json;
using Xunit;

namespace ZeiterfassungApi.Tests.Integration;

/// <summary>
/// End-to-End Tests für den kompletten Admin-Workflow
/// </summary>
public class AdminWorkflowTests : ApiIntegrationTestBase
{
    public AdminWorkflowTests(WebApplicationFactory<Program> factory) : base(factory)
    {
    }

    [Fact]
    public async Task CompleteUserManagementWorkflow_ShouldSucceed()
    {
        // Arrange: Admin-Benutzer erstellen und authentifizieren
        var admin = await CreateTestAdminAsync("Super", "Admin");
        var adminToken = await AuthenticateUserAsync("Super", "Admin");
        SetAuthorizationHeader(adminToken);

        // Act 1: Alle Benutzer abrufen (sollte nur Admin enthalten)
        var getUsersResponse1 = await _client.GetAsync("/api/admin/users");
        
        // Assert 1: Admin kann Benutzerliste abrufen
        Assert.Equal(HttpStatusCode.OK, getUsersResponse1.StatusCode);
        
        var initialUsers = await DeserializeResponseAsync<JsonElement[]>(getUsersResponse1);
        Assert.Single(initialUsers); // Nur der Admin

        // Act 2: Neuen Benutzer erstellen
        var createUserRequest = new
        {
            FirstName = "New",
            LastName = "Employee",
            Role = "user"
        };

        var createUserResponse = await _client.PostAsync("/api/admin/users", CreateJsonContent(createUserRequest));
        
        // Assert 2: Benutzer wurde erfolgreich erstellt
        Assert.Equal(HttpStatusCode.Created, createUserResponse.StatusCode);
        
        var createResult = await DeserializeResponseAsync<JsonElement>(createUserResponse);
        var newUserId = createResult.GetProperty("userId").GetString();
        var tempPassword = createResult.GetProperty("temporaryPassword").GetString();
        
        Assert.NotNull(newUserId);
        Assert.NotNull(tempPassword);
        Assert.True(tempPassword.Length >= 12); // Temporäres Passwort sollte mindestens 12 Zeichen haben

        // Act 3: Benutzerliste erneut abrufen
        var getUsersResponse2 = await _client.GetAsync("/api/admin/users");
        
        // Assert 3: Neuer Benutzer ist in der Liste
        Assert.Equal(HttpStatusCode.OK, getUsersResponse2.StatusCode);
        
        var updatedUsers = await DeserializeResponseAsync<JsonElement[]>(getUsersResponse2);
        Assert.Equal(2, updatedUsers.Length);
        
        var newUser = updatedUsers.FirstOrDefault(u => u.GetProperty("id").GetString() == newUserId);
        Assert.True(newUser.ValueKind != JsonValueKind.Undefined);
        Assert.Equal("New", newUser.GetProperty("firstName").GetString());
        Assert.Equal("Employee", newUser.GetProperty("lastName").GetString());
        Assert.Equal("user", newUser.GetProperty("role").GetString());
        Assert.False(newUser.GetProperty("isActivated").GetBoolean()); // Sollte noch nicht aktiviert sein

        // Act 4: Passwort des neuen Benutzers zurücksetzen
        var resetPasswordResponse = await _client.PostAsync($"/api/admin/users/{newUserId}/reset-password", null);
        
        // Assert 4: Passwort wurde erfolgreich zurückgesetzt
        Assert.Equal(HttpStatusCode.OK, resetPasswordResponse.StatusCode);
        
        var resetResult = await DeserializeResponseAsync<JsonElement>(resetPasswordResponse);
        var newTempPassword = resetResult.GetProperty("temporaryPassword").GetString();
        
        Assert.NotNull(newTempPassword);
        Assert.NotEqual(tempPassword, newTempPassword); // Neues Passwort sollte anders sein

        // Act 5: Alle Zeiterfassungsdaten abrufen (Admin-Berechtigung)
        var allTimeEntriesResponse = await _client.GetAsync("/api/admin/timeentries");
        
        // Assert 5: Admin kann alle Zeiterfassungsdaten abrufen
        Assert.Equal(HttpStatusCode.OK, allTimeEntriesResponse.StatusCode);
        
        var allTimeEntries = await DeserializeResponseAsync<JsonElement[]>(allTimeEntriesResponse);
        // Sollte leer sein, da noch keine Zeiteinträge erstellt wurden
        Assert.Empty(allTimeEntries);

        // Act 6: Zeiteinträge für verschiedene Benutzer erstellen und dann abrufen
        await CreateTestTimeEntryAsync(admin.Id, "start");
        await CreateTestTimeEntryAsync(newUserId, "start");

        var allTimeEntriesResponse2 = await _client.GetAsync("/api/admin/timeentries");
        
        // Assert 6: Admin sieht alle Zeiteinträge
        Assert.Equal(HttpStatusCode.OK, allTimeEntriesResponse2.StatusCode);
        
        var allTimeEntries2 = await DeserializeResponseAsync<JsonElement[]>(allTimeEntriesResponse2);
        Assert.Equal(2, allTimeEntries2.Length);
        
        var userIds = allTimeEntries2.Select(e => e.GetProperty("userId").GetString()).ToHashSet();
        Assert.Contains(admin.Id, userIds);
        Assert.Contains(newUserId, userIds);
    }

    [Fact]
    public async Task CreateDuplicateUser_ShouldReturnConflict()
    {
        // Arrange
        var admin = await CreateTestAdminAsync("Admin", "User");
        var adminToken = await AuthenticateUserAsync("Admin", "User");
        SetAuthorizationHeader(adminToken);

        // Ersten Benutzer erstellen
        var createUserRequest = new
        {
            FirstName = "Duplicate",
            LastName = "User",
            Role = "user"
        };

        var firstResponse = await _client.PostAsync("/api/admin/users", CreateJsonContent(createUserRequest));
        Assert.Equal(HttpStatusCode.Created, firstResponse.StatusCode);

        // Act: Versuch, denselben Benutzer erneut zu erstellen
        var secondResponse = await _client.PostAsync("/api/admin/users", CreateJsonContent(createUserRequest));
        
        // Assert
        Assert.Equal(HttpStatusCode.Conflict, secondResponse.StatusCode);
        
        var errorResponse = await DeserializeResponseAsync<JsonElement>(secondResponse);
        Assert.Contains("already exists", errorResponse.GetProperty("message").GetString());
    }

    [Fact]
    public async Task NonAdminUserAccessingAdminEndpoints_ShouldReturnForbidden()
    {
        // Arrange: Normaler Benutzer erstellen
        var user = await CreateTestUserAsync("Regular", "User", "user");
        var userToken = await AuthenticateUserAsync("Regular", "User");
        SetAuthorizationHeader(userToken);

        // Act & Assert: Verschiedene Admin-Endpoints testen
        var endpoints = new[]
        {
            "/api/admin/users",
            "/api/admin/timeentries"
        };

        foreach (var endpoint in endpoints)
        {
            var response = await _client.GetAsync(endpoint);
            Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        }

        // POST-Endpoints testen
        var createUserRequest = new
        {
            FirstName = "Test",
            LastName = "User",
            Role = "user"
        };

        var createResponse = await _client.PostAsync("/api/admin/users", CreateJsonContent(createUserRequest));
        Assert.Equal(HttpStatusCode.Forbidden, createResponse.StatusCode);
    }

    [Fact]
    public async Task ResetPasswordForNonExistentUser_ShouldReturnNotFound()
    {
        // Arrange
        var admin = await CreateTestAdminAsync("Admin", "User");
        var adminToken = await AuthenticateUserAsync("Admin", "User");
        SetAuthorizationHeader(adminToken);

        var nonExistentUserId = Guid.NewGuid().ToString();

        // Act
        var response = await _client.PostAsync($"/api/admin/users/{nonExistentUserId}/reset-password", null);
        
        // Assert
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Theory]
    [InlineData("", "LastName", "user")]
    [InlineData("FirstName", "", "user")]
    [InlineData("FirstName", "LastName", "")]
    [InlineData("FirstName", "LastName", "invalid_role")]
    public async Task CreateUserWithInvalidData_ShouldReturnBadRequest(string firstName, string lastName, string role)
    {
        // Arrange
        var admin = await CreateTestAdminAsync("Admin", "User");
        var adminToken = await AuthenticateUserAsync("Admin", "User");
        SetAuthorizationHeader(adminToken);

        // Act
        var createUserRequest = new
        {
            FirstName = firstName,
            LastName = lastName,
            Role = role
        };

        var response = await _client.PostAsync("/api/admin/users", CreateJsonContent(createUserRequest));
        
        // Assert
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task AdminCanViewAllTimeEntriesWithDateFilter_ShouldReturnFilteredResults()
    {
        // Arrange
        var admin = await CreateTestAdminAsync("Admin", "User");
        var user1 = await CreateTestUserAsync("User", "One");
        var user2 = await CreateTestUserAsync("User", "Two");
        
        var adminToken = await AuthenticateUserAsync("Admin", "User");
        SetAuthorizationHeader(adminToken);

        var today = DateTime.Today;
        var yesterday = today.AddDays(-1);

        // Zeiteinträge für verschiedene Tage und Benutzer erstellen
        await CreateTestTimeEntryAsync(user1.Id, "start", today.AddHours(9));
        await CreateTestTimeEntryAsync(user1.Id, "start", yesterday.AddHours(9));
        await CreateTestTimeEntryAsync(user2.Id, "start", today.AddHours(10));

        // Act: Nur heutige Einträge abrufen
        var response = await _client.GetAsync($"/api/admin/timeentries?from={today:yyyy-MM-dd}&to={today:yyyy-MM-dd}");
        
        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        
        var entries = await DeserializeResponseAsync<JsonElement[]>(response);
        Assert.Equal(2, entries.Length); // Nur die heutigen Einträge
        
        foreach (var entry in entries)
        {
            var workDate = DateTime.Parse(entry.GetProperty("workDate").GetString()!);
            Assert.Equal(today, workDate.Date);
        }
    }

    [Fact]
    public async Task AdminAccessWithoutAuthentication_ShouldReturnUnauthorized()
    {
        // Act: Admin-Endpoint ohne Authentifizierung aufrufen
        var response = await _client.GetAsync("/api/admin/users");
        
        // Assert
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task CreateUserWithAdminRole_ShouldSucceed()
    {
        // Arrange
        var admin = await CreateTestAdminAsync("Super", "Admin");
        var adminToken = await AuthenticateUserAsync("Super", "Admin");
        SetAuthorizationHeader(adminToken);

        // Act: Neuen Admin-Benutzer erstellen
        var createAdminRequest = new
        {
            FirstName = "New",
            LastName = "Admin",
            Role = "admin"
        };

        var response = await _client.PostAsync("/api/admin/users", CreateJsonContent(createAdminRequest));
        
        // Assert
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        
        var result = await DeserializeResponseAsync<JsonElement>(response);
        var userId = result.GetProperty("userId").GetString();
        
        // Verify the user was created with admin role
        var getUsersResponse = await _client.GetAsync("/api/admin/users");
        var users = await DeserializeResponseAsync<JsonElement[]>(getUsersResponse);
        
        var newAdmin = users.FirstOrDefault(u => u.GetProperty("id").GetString() == userId);
        Assert.True(newAdmin.ValueKind != JsonValueKind.Undefined);
        Assert.Equal("admin", newAdmin.GetProperty("role").GetString());
    }
}
