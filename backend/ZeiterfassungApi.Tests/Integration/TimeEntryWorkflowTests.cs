using Microsoft.AspNetCore.Mvc.Testing;
using System.Net;
using System.Text.Json;
using Xunit;

namespace ZeiterfassungApi.Tests.Integration;

/// <summary>
/// End-to-End Tests für den kompletten Zeiterfassungs-Workflow
/// </summary>
public class TimeEntryWorkflowTests : ApiIntegrationTestBase
{
    public TimeEntryWorkflowTests(WebApplicationFactory<Program> factory) : base(factory)
    {
    }

    [Fact]
    public async Task CompleteTimeTrackingWorkflow_ShouldSucceed()
    {
        // Arrange: Benutzer erstellen und authentifizieren
        var user = await CreateTestUserAsync("Time", "Tracker");
        var token = await AuthenticateUserAsync("Time", "Tracker");
        SetAuthorizationHeader(token);

        var today = DateTime.Today;
        var startTime = today.AddHours(9); // 9:00 AM
        var pauseStartTime = today.AddHours(12); // 12:00 PM
        var pauseEndTime = today.AddHours(13); // 1:00 PM
        var endTime = today.AddHours(17); // 5:00 PM

        // Act 1: Arbeitsbeginn erfassen
        var startRequest = new
        {
            EntryType = "start",
            Timestamp = startTime,
            Notes = "Arbeitsbeginn",
            LocationInfo = new
            {
                Latitude = 52.5200,
                Longitude = 13.4050,
                Accuracy = 10.0,
                Address = "Berlin Office"
            },
            DeviceInfo = "iPhone 12"
        };

        var startResponse = await _client.PostAsync("/api/timeentries", CreateJsonContent(startRequest));
        
        // Assert 1: Start-Eintrag erfolgreich erstellt
        Assert.Equal(HttpStatusCode.Created, startResponse.StatusCode);
        var startResult = await DeserializeResponseAsync<JsonElement>(startResponse);
        var startEntryId = startResult.GetProperty("id").GetString();
        Assert.NotNull(startEntryId);

        // Act 2: Pausenbeginn erfassen
        var pauseStartRequest = new
        {
            EntryType = "pause_start",
            Timestamp = pauseStartTime,
            Notes = "Mittagspause",
            LocationInfo = new
            {
                Latitude = 52.5200,
                Longitude = 13.4050,
                Accuracy = 15.0,
                Address = "Berlin Office"
            },
            DeviceInfo = "iPhone 12"
        };

        var pauseStartResponse = await _client.PostAsync("/api/timeentries", CreateJsonContent(pauseStartRequest));
        
        // Assert 2: Pausenbeginn erfolgreich erfasst
        Assert.Equal(HttpStatusCode.Created, pauseStartResponse.StatusCode);

        // Act 3: Pausenende erfassen
        var pauseEndRequest = new
        {
            EntryType = "pause_end",
            Timestamp = pauseEndTime,
            Notes = "Zurück von der Pause",
            LocationInfo = new
            {
                Latitude = 52.5200,
                Longitude = 13.4050,
                Accuracy = 12.0,
                Address = "Berlin Office"
            },
            DeviceInfo = "iPhone 12"
        };

        var pauseEndResponse = await _client.PostAsync("/api/timeentries", CreateJsonContent(pauseEndRequest));
        
        // Assert 3: Pausenende erfolgreich erfasst
        Assert.Equal(HttpStatusCode.Created, pauseEndResponse.StatusCode);

        // Act 4: Arbeitsende erfassen
        var endRequest = new
        {
            EntryType = "end",
            Timestamp = endTime,
            Notes = "Arbeitsende",
            LocationInfo = new
            {
                Latitude = 52.5200,
                Longitude = 13.4050,
                Accuracy = 8.0,
                Address = "Berlin Office"
            },
            DeviceInfo = "iPhone 12"
        };

        var endResponse = await _client.PostAsync("/api/timeentries", CreateJsonContent(endRequest));
        
        // Assert 4: End-Eintrag erfolgreich erstellt
        Assert.Equal(HttpStatusCode.Created, endResponse.StatusCode);

        // Act 5: Zeiteinträge für den Tag abrufen
        var getEntriesResponse = await _client.GetAsync($"/api/timeentries?from={today:yyyy-MM-dd}&to={today:yyyy-MM-dd}");
        
        // Assert 5: Alle Einträge wurden korrekt abgerufen
        Assert.Equal(HttpStatusCode.OK, getEntriesResponse.StatusCode);
        
        var entriesResult = await DeserializeResponseAsync<JsonElement[]>(getEntriesResponse);
        Assert.Equal(4, entriesResult.Length);

        // Verify entry types and order
        var entryTypes = entriesResult.Select(e => e.GetProperty("entryType").GetString()).ToArray();
        Assert.Contains("start", entryTypes);
        Assert.Contains("pause_start", entryTypes);
        Assert.Contains("pause_end", entryTypes);
        Assert.Contains("end", entryTypes);

        // Verify timestamps are correct
        foreach (var entry in entriesResult)
        {
            var workDate = DateTime.Parse(entry.GetProperty("workDate").GetString()!);
            Assert.Equal(today, workDate.Date);
        }
    }

    [Fact]
    public async Task CreateTimeEntryWithInvalidData_ShouldReturnValidationError()
    {
        // Arrange
        var user = await CreateTestUserAsync("Invalid", "User");
        var token = await AuthenticateUserAsync("Invalid", "User");
        SetAuthorizationHeader(token);

        // Act: Zeiterfassungseintrag mit ungültigem EntryType
        var invalidRequest = new
        {
            EntryType = "invalid_type",
            Timestamp = DateTime.UtcNow,
            Notes = "Test",
            LocationInfo = new
            {
                Latitude = 52.5200,
                Longitude = 13.4050,
                Accuracy = 10.0,
                Address = "Test Location"
            }
        };

        var response = await _client.PostAsync("/api/timeentries", CreateJsonContent(invalidRequest));
        
        // Assert
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task CreateTimeEntryWithInvalidGPSCoordinates_ShouldReturnValidationError()
    {
        // Arrange
        var user = await CreateTestUserAsync("GPS", "User");
        var token = await AuthenticateUserAsync("GPS", "User");
        SetAuthorizationHeader(token);

        // Act: Zeiterfassungseintrag mit ungültigen GPS-Koordinaten
        var invalidGpsRequest = new
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            Notes = "Test",
            LocationInfo = new
            {
                Latitude = 200.0, // Ungültig: > 90
                Longitude = 13.4050,
                Accuracy = 10.0,
                Address = "Test Location"
            }
        };

        var response = await _client.PostAsync("/api/timeentries", CreateJsonContent(invalidGpsRequest));
        
        // Assert
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task GetTimeEntriesWithDateFilter_ShouldReturnFilteredResults()
    {
        // Arrange
        var user = await CreateTestUserAsync("Filter", "User");
        var token = await AuthenticateUserAsync("Filter", "User");
        SetAuthorizationHeader(token);

        var today = DateTime.Today;
        var yesterday = today.AddDays(-1);
        var tomorrow = today.AddDays(1);

        // Erstelle Einträge für verschiedene Tage
        await CreateTestTimeEntryAsync(user.Id, "start", yesterday.AddHours(9));
        await CreateTestTimeEntryAsync(user.Id, "start", today.AddHours(9));
        await CreateTestTimeEntryAsync(user.Id, "start", tomorrow.AddHours(9));

        // Act: Nur heutige Einträge abrufen
        var response = await _client.GetAsync($"/api/timeentries?from={today:yyyy-MM-dd}&to={today:yyyy-MM-dd}");
        
        // Assert
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        
        var entries = await DeserializeResponseAsync<JsonElement[]>(response);
        Assert.Single(entries);
        
        var workDate = DateTime.Parse(entries[0].GetProperty("workDate").GetString()!);
        Assert.Equal(today, workDate.Date);
    }

    [Fact]
    public async Task UserCanOnlyAccessOwnTimeEntries_ShouldEnforceAuthorization()
    {
        // Arrange: Zwei Benutzer erstellen
        var user1 = await CreateTestUserAsync("User", "One");
        var user2 = await CreateTestUserAsync("User", "Two");

        // Zeiteinträge für beide Benutzer erstellen
        await CreateTestTimeEntryAsync(user1.Id, "start");
        await CreateTestTimeEntryAsync(user2.Id, "start");

        // Act: Als User1 authentifizieren und Zeiteinträge abrufen
        var token1 = await AuthenticateUserAsync("User", "One");
        SetAuthorizationHeader(token1);
        
        var response = await _client.GetAsync("/api/timeentries");
        
        // Assert: User1 sieht nur seine eigenen Einträge
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        
        var entries = await DeserializeResponseAsync<JsonElement[]>(response);
        Assert.Single(entries);
        
        var entryUserId = entries[0].GetProperty("userId").GetString();
        Assert.Equal(user1.Id, entryUserId);
    }

    [Fact]
    public async Task CreateTimeEntryWithoutAuthentication_ShouldFail()
    {
        // Act: Zeiterfassungseintrag ohne Authentifizierung erstellen
        var request = new
        {
            EntryType = "start",
            Timestamp = DateTime.UtcNow,
            Notes = "Test",
            LocationInfo = new
            {
                Latitude = 52.5200,
                Longitude = 13.4050,
                Accuracy = 10.0,
                Address = "Test Location"
            }
        };

        var response = await _client.PostAsync("/api/timeentries", CreateJsonContent(request));
        
        // Assert
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Theory]
    [InlineData("start")]
    [InlineData("end")]
    [InlineData("pause_start")]
    [InlineData("pause_end")]
    public async Task CreateTimeEntryWithValidEntryTypes_ShouldSucceed(string entryType)
    {
        // Arrange
        var user = await CreateTestUserAsync("Valid", "Types");
        var token = await AuthenticateUserAsync("Valid", "Types");
        SetAuthorizationHeader(token);

        // Act
        var request = new
        {
            EntryType = entryType,
            Timestamp = DateTime.UtcNow,
            Notes = $"Test {entryType}",
            LocationInfo = new
            {
                Latitude = 52.5200,
                Longitude = 13.4050,
                Accuracy = 10.0,
                Address = "Test Location"
            },
            DeviceInfo = "Test Device"
        };

        var response = await _client.PostAsync("/api/timeentries", CreateJsonContent(request));
        
        // Assert
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        
        var result = await DeserializeResponseAsync<JsonElement>(response);
        Assert.Equal(entryType, result.GetProperty("entryType").GetString());
    }
}
