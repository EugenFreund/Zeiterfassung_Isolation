using System.Security.Claims;
using ZeiterfassungApi.Data;
using Microsoft.EntityFrameworkCore;

namespace ZeiterfassungApi.Middleware;

/// <summary>
/// Middleware to check if the authenticated user is still activated in the database.
/// This prevents deactivated users with long-lived tokens from accessing the API.
/// </summary>
public class UserStatusMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<UserStatusMiddleware> _logger;

    public UserStatusMiddleware(RequestDelegate next, ILogger<UserStatusMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context, ZeiterfassungDbContext dbContext)
    {
        if (context.User.Identity?.IsAuthenticated == true)
        {
            var userId = context.User.FindFirst("user_id")?.Value ?? 
                         context.User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

            if (!string.IsNullOrEmpty(userId))
            {
                // Check if user is still active in the database
                var isActivated = await dbContext.Users
                    .Where(u => u.Id == userId)
                    .Select(u => u.IsActivated)
                    .FirstOrDefaultAsync();

                if (!isActivated)
                {
                    _logger.LogWarning("Authenticated user {UserId} is deactivated. Blocking request.", userId);
                    
                    context.Response.StatusCode = StatusCodes.Status401Unauthorized;
                    context.Response.ContentType = "application/json";
                    await context.Response.WriteAsJsonAsync(new 
                    { 
                        success = false, 
                        message = "Benutzerkonto ist deaktiviert oder wurde gelöscht.",
                        isDeactivated = true
                    });
                    return;
                }
            }
        }

        await _next(context);
    }
}
