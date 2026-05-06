using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using Serilog;
using System.Security.Claims;
using System.Text;
using FluentValidation;
using FluentValidation.AspNetCore;
using ZeiterfassungApi.Configuration;
using ZeiterfassungApi.Data;
using ZeiterfassungApi.Middleware;

// Konfiguration mit Environment Variables laden
var configuration = new ConfigurationBuilder()
    .SetBasePath(Directory.GetCurrentDirectory())
    .AddJsonFile("appsettings.json")
    .AddJsonFile($"appsettings.{Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT") ?? "Production"}.json", optional: true)
    .AddEnvironmentVariables()
    .Build();

// Connection String mit Environment Variables erweitern
var connectionString = configuration.GetConnectionString("DefaultConnection");
if (!string.IsNullOrEmpty(connectionString))
{
    connectionString = ExpandEnvironmentVariables(connectionString);
    configuration["ConnectionStrings:DefaultConnection"] = connectionString;
}

Log.Logger = new LoggerConfiguration()
    .ReadFrom.Configuration(configuration)
    .Enrich.FromLogContext()
    .Enrich.WithProperty("Application", "ZeiterfassungApi")
    .Enrich.WithProperty("Version", System.Reflection.Assembly.GetExecutingAssembly().GetName().Version?.ToString() ?? "Unknown")
    .CreateLogger();

try
{
    Log.Information("Starte Zeiterfassung API...");

    var builder = WebApplication.CreateBuilder(args);

    // URL-Konfiguration explizit setzen (überschreibt launchSettings.json)
    var urls = builder.Configuration["ASPNETCORE_URLS"] ?? "http://localhost:5000";
    builder.WebHost.UseUrls(urls);

    // Environment Variables zu Configuration hinzufügen
    builder.Configuration.AddEnvironmentVariables();

    // Konfiguration validieren
    ZeiterfassungApi.Configuration.ConfigurationValidator.ValidateConfiguration(builder.Configuration, builder.Environment);

    // Serilog als Logging-Provider hinzufügen
    builder.Host.UseSerilog();

    // Konfigurationsklassen registrieren
    builder.Services.Configure<JwtSettings>(builder.Configuration.GetSection(JwtSettings.SectionName));
    builder.Services.Configure<CorsSettings>(builder.Configuration.GetSection(CorsSettings.SectionName));
    builder.Services.Configure<RateLimitSettings>(builder.Configuration.GetSection(RateLimitSettings.SectionName));
    builder.Services.Configure<ZeiterfassungApi.Configuration.DatabaseSettings>(builder.Configuration.GetSection(ZeiterfassungApi.Configuration.DatabaseSettings.SectionName));
    builder.Services.Configure<ZeiterfassungApi.Configuration.HealthCheckSettings>(builder.Configuration.GetSection(ZeiterfassungApi.Configuration.HealthCheckSettings.SectionName));

    // JWT-Einstellungen für DI laden
    var jwtSettings = builder.Configuration.GetSection(JwtSettings.SectionName).Get<JwtSettings>();
    if (jwtSettings == null || string.IsNullOrEmpty(jwtSettings.SecretKey))
    {
        throw new InvalidOperationException("JWT-Einstellungen sind nicht korrekt konfiguriert.");
    }

    // CORS-Einstellungen laden
    var corsSettings = builder.Configuration.GetSection(CorsSettings.SectionName).Get<CorsSettings>();

    // Rate Limiting-Einstellungen laden
    var rateLimitSettings = builder.Configuration.GetSection(RateLimitSettings.SectionName).Get<RateLimitSettings>();

    // Database-Einstellungen laden
    var databaseSettings = builder.Configuration.GetSection(ZeiterfassungApi.Configuration.DatabaseSettings.SectionName).Get<ZeiterfassungApi.Configuration.DatabaseSettings>() 
        ?? new ZeiterfassungApi.Configuration.DatabaseSettings();

    // Entity Framework Core mit PostgreSQL und Optimierungen konfigurieren
    // Entity Framework Core mit PostgreSQL oder InMemory für Tests konfigurieren
    if (builder.Environment.IsEnvironment("Testing"))
    {
        builder.Services.AddDbContext<ZeiterfassungDbContext>(options =>
        {
            var dbName = builder.Configuration["TestDatabaseName"] ?? "ZeiterfassungTestDb";
            options.UseInMemoryDatabase(dbName);
            options.EnableSensitiveDataLogging();
        });
    }
    else
    {
        builder.Services.AddDbContext<ZeiterfassungDbContext>(options =>
        {
            var connectionString = builder.Configuration.GetConnectionString("DefaultConnection");
            
            // Connection String mit Pool-Einstellungen erweitern
            var connectionStringBuilder = new Npgsql.NpgsqlConnectionStringBuilder(connectionString)
            {
                MaxPoolSize = databaseSettings.MaxPoolSize,
                MinPoolSize = databaseSettings.MinPoolSize,
                ConnectionLifetime = databaseSettings.ConnectionLifetime,
                CommandTimeout = databaseSettings.CommandTimeout
            };
            
            options.UseNpgsql(connectionStringBuilder.ConnectionString, npgsqlOptions =>
            {
                // Retry-Policy für transiente Fehler konfigurieren
                npgsqlOptions.EnableRetryOnFailure(
                    maxRetryCount: databaseSettings.MaxRetryCount,
                    maxRetryDelay: databaseSettings.MaxRetryDelay,
                    errorCodesToAdd: null);
                    
                // Command Timeout setzen
                npgsqlOptions.CommandTimeout(databaseSettings.CommandTimeout);
            });
            
            // Development-spezifische Einstellungen
            if (builder.Environment.IsDevelopment())
            {
                if (databaseSettings.EnableSensitiveDataLogging)
                {
                    options.EnableSensitiveDataLogging();
                }
                
                if (databaseSettings.EnableDetailedErrors)
                {
                    options.EnableDetailedErrors();
                }
                
                // Query-Logging in Development
                options.LogTo(Console.WriteLine, LogLevel.Information);
            }
            
            // Performance-Optimierungen
            options.EnableServiceProviderCaching();
            options.EnableSensitiveDataLogging(databaseSettings.EnableSensitiveDataLogging);
            
            // Query-Tracking-Verhalten optimieren
            options.UseQueryTrackingBehavior(QueryTrackingBehavior.TrackAll);
        });
    }

    // Services registrieren
    builder.Services.AddScoped<ZeiterfassungApi.Interfaces.Services.IAuthService, ZeiterfassungApi.Services.Implementations.AuthService>();
    builder.Services.AddScoped<ZeiterfassungApi.Interfaces.Services.IUserService, ZeiterfassungApi.Services.Implementations.UserService>();
    builder.Services.AddScoped<ZeiterfassungApi.Interfaces.Services.ITimeEntryService, ZeiterfassungApi.Services.Implementations.TimeEntryService>();
    builder.Services.AddScoped<ZeiterfassungApi.Interfaces.Services.IBusinessValidationService, ZeiterfassungApi.Services.Implementations.BusinessValidationService>();
    builder.Services.AddSingleton<ZeiterfassungApi.Services.Interfaces.IPerformanceMonitoringService, ZeiterfassungApi.Services.Implementations.PerformanceMonitoringService>();
    builder.Services.AddSingleton<ZeiterfassungApi.Services.Interfaces.IAuditLoggingService, ZeiterfassungApi.Services.Implementations.AuditLoggingService>();
    builder.Services.AddSingleton<ZeiterfassungApi.Services.Interfaces.IDatabasePerformanceService, ZeiterfassungApi.Services.Implementations.DatabasePerformanceService>();

    // JWT-Authentifizierung konfigurieren mit erweiterten Validierungsparametern
    builder.Services.AddAuthentication(options =>
    {
        options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
        options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
        options.DefaultScheme = JwtBearerDefaults.AuthenticationScheme;
    })
    .AddJwtBearer(options =>
    {
        options.SaveToken = true;
        options.RequireHttpsMetadata = !builder.Environment.IsDevelopment(); // HTTPS nur in Production
        
        options.TokenValidationParameters = new TokenValidationParameters
        {
            // Issuer-Validierung
            ValidateIssuer = true,
            ValidIssuer = jwtSettings.Issuer,
            
            // Audience-Validierung
            ValidateAudience = true,
            ValidAudience = jwtSettings.Audience,
            
            // Lifetime-Validierung
            ValidateLifetime = true,
            RequireExpirationTime = true,
            
            // Signing Key-Validierung
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSettings.SecretKey)),
            
            // Zusätzliche Sicherheitsparameter
            RequireSignedTokens = true,
            ClockSkew = TimeSpan.Zero, // Keine Toleranz für Zeitabweichungen
            
            // Token-Format-Validierung
            ValidAlgorithms = new[] { SecurityAlgorithms.HmacSha256 }
        };

        // Event-Handler für erweiterte Logging und Fehlerbehandlung
        options.Events = new JwtBearerEvents
        {
            OnAuthenticationFailed = context =>
            {
                var logger = context.HttpContext.RequestServices.GetRequiredService<ILogger<Program>>();
                logger.LogWarning("JWT-Authentifizierung fehlgeschlagen: {Exception}", context.Exception.Message);
                
                if (context.Exception is SecurityTokenExpiredException)
                {
                    context.Response.Headers.Append("Token-Expired", "true");
                }
                
                return Task.CompletedTask;
            },
            
            OnTokenValidated = context =>
            {
                var logger = context.HttpContext.RequestServices.GetRequiredService<ILogger<Program>>();
                var userId = context.Principal?.FindFirst("user_id")?.Value;
                var userName = context.Principal?.FindFirst(ClaimTypes.Name)?.Value;
                
                logger.LogDebug("JWT-Token erfolgreich validiert für Benutzer {UserName} ({UserId})", userName, userId);
                return Task.CompletedTask;
            },
            
            OnChallenge = context =>
            {
                var logger = context.HttpContext.RequestServices.GetRequiredService<ILogger<Program>>();
                logger.LogWarning("JWT-Challenge ausgelöst: {Error} - {ErrorDescription}", 
                    context.Error, context.ErrorDescription);
                return Task.CompletedTask;
            }
        };
    });

    // Authorization mit rollenbasierten Policies hinzufügen
    builder.Services.AddAuthorization(options =>
    {
        // Standard-Policy für authentifizierte Benutzer
        options.AddPolicy("RequireAuthentication", policy =>
            policy.RequireAuthenticatedUser());

        // Admin-Policy
        options.AddPolicy("RequireAdminRole", policy =>
            policy.RequireRole("admin"));

        // User-Policy
        options.AddPolicy("RequireUserRole", policy =>
            policy.RequireRole("user"));

        // Admin oder User Policy
        options.AddPolicy("RequireUserOrAdmin", policy =>
            policy.RequireRole("user", "admin"));

        // Custom Policy für Admin-Zugriff
        options.AddPolicy("AdminAccess", policy =>
            policy.RequireAuthenticatedUser()
                  .RequireClaim("is_admin", "true"));

        // Custom Policy für aktivierte Benutzer
        options.AddPolicy("RequireActivatedUser", policy =>
            policy.RequireAuthenticatedUser()
                  .RequireClaim("is_activated", "true"));
    });

    // CORS konfigurieren
    if (corsSettings != null)
    {
        builder.Services.AddCors(options =>
        {
            options.AddPolicy("DefaultCorsPolicy", policy =>
            {
                policy.WithOrigins(corsSettings.AllowedOrigins)
                      .WithMethods(corsSettings.AllowedMethods)
                      .WithHeaders(corsSettings.AllowedHeaders);

                if (corsSettings.AllowCredentials)
                {
                    policy.AllowCredentials();
                }
            });
        });
    }

    // Controllers hinzufügen
    builder.Services.AddControllers();

    // API Versioning konfigurieren (vereinfacht für Development)
    builder.Services.AddApiVersioning(options =>
    {
        options.DefaultApiVersion = new Asp.Versioning.ApiVersion(1, 0);
        options.AssumeDefaultVersionWhenUnspecified = true;
        options.ApiVersionReader = Asp.Versioning.ApiVersionReader.Combine(
            new Asp.Versioning.UrlSegmentApiVersionReader(),
            new Asp.Versioning.QueryStringApiVersionReader("version"),
            new Asp.Versioning.HeaderApiVersionReader("X-API-Version")
        );
    }).AddApiExplorer(options =>
    {
        options.GroupNameFormat = "'v'VVV";
        options.SubstituteApiVersionInUrl = true;
    });

    // FluentValidation hinzufügen
    builder.Services.AddFluentValidationAutoValidation();
    builder.Services.AddValidatorsFromAssemblyContaining<Program>();

    // AutoMapper hinzufügen
    builder.Services.AddAutoMapper(typeof(Program));

    // Health Checks konfigurieren
    builder.Services.AddHealthChecks()
        .AddCheck<ZeiterfassungApi.HealthChecks.DatabaseHealthCheck>(
            "database", 
            tags: new[] { "database", "ready" })
        .AddCheck<ZeiterfassungApi.HealthChecks.ApplicationHealthCheck>(
            "application", 
            tags: new[] { "application", "ready" })
        .AddDbContextCheck<ZeiterfassungDbContext>(
            "ef_database", 
            tags: new[] { "database", "ef", "ready" })
        .AddNpgSql(
            builder.Configuration.GetConnectionString("DefaultConnection")!,
            name: "postgresql",
            tags: new[] { "database", "postgresql", "ready" });

    // Health Checks UI (nur in Development) - Temporarily disabled for testing
    // if (builder.Environment.IsDevelopment())
    // {
    //     builder.Services.AddHealthChecksUI(options =>
    //     {
    //         options.SetEvaluationTimeInSeconds(30);
    //         options.MaximumHistoryEntriesPerEndpoint(50);
    //         options.AddHealthCheckEndpoint("Zeiterfassung API", "/health");
    //     });
    // }

    // Middleware-Services registrieren
    if (rateLimitSettings != null)
    {
        builder.Services.AddSingleton(rateLimitSettings.ToRateLimitOptions());
    }

    // Swagger/OpenAPI konfigurieren
    builder.Services.AddEndpointsApiExplorer();
    builder.Services.AddSwaggerGen(c =>
    {
        // Einzelne API-Version konfigurieren
        c.SwaggerDoc("v1", new OpenApiInfo
        {
            Title = "Zeiterfassung API",
            Version = "v1.0.0",
            Description = "Eine umfassende REST API für die Zeiterfassungsanwendung mit Benutzerauthentifizierung, Zeiterfassung und administrativen Funktionen.",
            Contact = new OpenApiContact
            {
                Name = "Zeiterfassung Team",
                Email = "support@zeiterfassung.com"
            },
            License = new OpenApiLicense
            {
                Name = "MIT License",
                Url = new Uri("https://opensource.org/licenses/MIT")
            }
        });

        // XML-Dokumentation einbinden
        var xmlFile = $"{System.Reflection.Assembly.GetExecutingAssembly().GetName().Name}.xml";
        var xmlPath = Path.Combine(AppContext.BaseDirectory, xmlFile);
        if (File.Exists(xmlPath))
        {
            c.IncludeXmlComments(xmlPath);
        }

        // JWT-Authentifizierung in Swagger konfigurieren
        c.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
        {
            Description = @"JWT Authorization header mit Bearer Schema. 
                          Geben Sie 'Bearer' [Leerzeichen] und dann Ihr Token ein.
                          Beispiel: 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...'",
            Name = "Authorization",
            In = ParameterLocation.Header,
            Type = SecuritySchemeType.ApiKey,
            Scheme = "Bearer",
            BearerFormat = "JWT"
        });

        c.AddSecurityRequirement(new OpenApiSecurityRequirement
        {
            {
                new OpenApiSecurityScheme
                {
                    Reference = new OpenApiReference
                    {
                        Type = ReferenceType.SecurityScheme,
                        Id = "Bearer"
                    },
                    Scheme = "oauth2",
                    Name = "Bearer",
                    In = ParameterLocation.Header
                },
                new List<string>()
            }
        });

        // Beispiele für Request/Response-Modelle hinzufügen
        c.EnableAnnotations();
        
        // API-Versioning für Swagger konfigurieren - Simplified approach
        c.DocInclusionPredicate((docName, apiDesc) =>
        {
            // Include all endpoints for now - versioning will be handled by route templates
            return true;
        });

        // Operationen nach Tags gruppieren
        c.TagActionsBy(api => new[] { api.GroupName ?? api.ActionDescriptor.RouteValues["controller"] });

        // Custom Schema IDs für bessere Lesbarkeit
        c.CustomSchemaIds(type => type.FullName?.Replace("+", "."));

        // Deprecation-Warnungen hinzufügen
        c.OperationFilter<DeprecationOperationFilter>();
    });

    var app = builder.Build();

    // HTTP-Request-Pipeline konfigurieren
    if (app.Environment.IsDevelopment())
    {
        app.UseSwagger();
        app.UseSwaggerUI(c =>
        {
            c.SwaggerEndpoint("/swagger/v1/swagger.json", "Zeiterfassung API v1.0");
            c.RoutePrefix = string.Empty; // Swagger UI als Startseite
            
            // Zusätzliche UI-Konfiguration
            c.DisplayRequestDuration();
            c.EnableDeepLinking();
            c.EnableFilter();
            c.ShowExtensions();
            c.EnableValidator();
            c.SupportedSubmitMethods(new[] { 
                Swashbuckle.AspNetCore.SwaggerUI.SubmitMethod.Get, 
                Swashbuckle.AspNetCore.SwaggerUI.SubmitMethod.Post, 
                Swashbuckle.AspNetCore.SwaggerUI.SubmitMethod.Put, 
                Swashbuckle.AspNetCore.SwaggerUI.SubmitMethod.Delete 
            });
            
            // Standard auf v1 setzen
            c.DefaultModelExpandDepth(2);
            c.DefaultModelRendering(Swashbuckle.AspNetCore.SwaggerUI.ModelRendering.Example);
            c.DocExpansion(Swashbuckle.AspNetCore.SwaggerUI.DocExpansion.None);
        });
    }

    // Correlation ID Middleware (muss sehr früh in der Pipeline stehen)
    app.UseMiddleware<CorrelationIdMiddleware>();

    // Globale Exception-Behandlung (muss früh in der Pipeline stehen)
    app.UseMiddleware<GlobalExceptionMiddleware>();

    // Sicherheits-Header hinzufügen
    app.UseMiddleware<SecurityHeadersMiddleware>();

    // Rate Limiting für geschützte Endpoints
    if (rateLimitSettings != null)
    {
        app.UseMiddleware<RateLimitingMiddleware>();
    }

    // Performance-Monitoring (vor Request-Logging für vollständige Metriken)
    app.UseMiddleware<PerformanceMonitoringMiddleware>();

    // Request-Logging (nach Rate Limiting, um auch blockierte Requests zu loggen)
    app.UseMiddleware<RequestLoggingMiddleware>();

    // Serilog Request Logging (zusätzlich für strukturierte Logs)
    app.UseSerilogRequestLogging(options =>
    {
        options.MessageTemplate = "HTTP {RequestMethod} {RequestPath} responded {StatusCode} in {Elapsed:0.0000} ms";
        options.EnrichDiagnosticContext = (diagnosticContext, httpContext) =>
        {
            diagnosticContext.Set("RequestHost", httpContext.Request.Host.Value);
            diagnosticContext.Set("RequestScheme", httpContext.Request.Scheme);
            diagnosticContext.Set("UserAgent", httpContext.Request.Headers["User-Agent"].FirstOrDefault());
            diagnosticContext.Set("CorrelationId", httpContext.Request.Headers["X-Correlation-ID"].FirstOrDefault() ?? httpContext.TraceIdentifier);
            
            var userId = httpContext.User?.FindFirst("user_id")?.Value;
            if (!string.IsNullOrEmpty(userId))
            {
                diagnosticContext.Set("UserId", userId);
                diagnosticContext.Set("UserName", httpContext.User?.FindFirst("name")?.Value);
                diagnosticContext.Set("UserRole", httpContext.User?.FindFirst("role")?.Value);
            }
        };
    });

    // HTTPS Redirect nur in Production aktivieren
    if (!app.Environment.IsDevelopment())
    {
        app.UseHttpsRedirection();
    }

    // CORS vor Authentication verwenden
    if (corsSettings != null)
    {
        app.UseCors("DefaultCorsPolicy");
    }

    app.UseAuthentication();
    app.UseMiddleware<UserStatusMiddleware>();
    app.UseAuthorization();

    // Health Check Endpoints konfigurieren
    app.MapHealthChecks("/health", new Microsoft.AspNetCore.Diagnostics.HealthChecks.HealthCheckOptions
    {
        ResponseWriter = async (context, report) =>
        {
            context.Response.ContentType = "application/json";
            
            var response = new
            {
                status = report.Status.ToString().ToLower(),
                totalDuration = report.TotalDuration.TotalMilliseconds,
                timestamp = DateTime.UtcNow,
                checks = report.Entries.Select(entry => new
                {
                    name = entry.Key,
                    status = entry.Value.Status.ToString().ToLower(),
                    description = entry.Value.Description,
                    duration = entry.Value.Duration.TotalMilliseconds,
                    data = entry.Value.Data,
                    exception = entry.Value.Exception?.Message
                })
            };
            
            await context.Response.WriteAsync(System.Text.Json.JsonSerializer.Serialize(response, new System.Text.Json.JsonSerializerOptions
            {
                PropertyNamingPolicy = System.Text.Json.JsonNamingPolicy.CamelCase,
                WriteIndented = true
            }));
        }
    });

    // Einfacher Health Check für Load Balancer
    app.MapHealthChecks("/health/ping", new Microsoft.AspNetCore.Diagnostics.HealthChecks.HealthCheckOptions
    {
        Predicate = _ => false // Keine Health Checks ausführen, nur HTTP 200 zurückgeben
    });

    // Readiness Check für Kubernetes
    app.MapHealthChecks("/health/ready", new Microsoft.AspNetCore.Diagnostics.HealthChecks.HealthCheckOptions
    {
        Predicate = check => check.Tags.Contains("ready")
    });

    // Liveness Check für Kubernetes
    app.MapHealthChecks("/health/live", new Microsoft.AspNetCore.Diagnostics.HealthChecks.HealthCheckOptions
    {
        Predicate = _ => false // Nur HTTP 200 für Liveness
    });

    // Health Checks UI (nur in Development) - Temporarily disabled for testing
    // if (app.Environment.IsDevelopment())
    // {
    //     app.MapHealthChecksUI(options =>
    //     {
    //         options.UIPath = "/health-ui";
    //         options.ApiPath = "/health-ui-api";
    //     });
    // }

    app.MapControllers();

    Log.Information("Zeiterfassung API erfolgreich gestartet");
    app.Run();
}
catch (Exception ex)
{
    Log.Fatal(ex, "Anwendung konnte nicht gestartet werden");
}
finally
{
    Log.CloseAndFlush();
}

// Erweitert Environment Variables in Connection Strings
static string ExpandEnvironmentVariables(string connectionString)
{
    if (string.IsNullOrEmpty(connectionString))
        return connectionString;

    // Pattern: ${VAR_NAME} oder ${VAR_NAME:-default_value}
    var pattern = @"\$\{([^}:]+)(?::-(.*?))?\}";
    
    return System.Text.RegularExpressions.Regex.Replace(connectionString, pattern, match =>
    {
        var varName = match.Groups[1].Value;
        var defaultValue = match.Groups[2].Success ? match.Groups[2].Value : string.Empty;
        
        var envValue = Environment.GetEnvironmentVariable(varName);
        return !string.IsNullOrEmpty(envValue) ? envValue : defaultValue;
    });
}

// Make Program class accessible for integration tests
public partial class Program { }
