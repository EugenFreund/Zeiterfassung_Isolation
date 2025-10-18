# Multi-stage build für optimierte Container-Größe
FROM mcr.microsoft.com/dotnet/aspnet:9.0 AS base
WORKDIR /app
EXPOSE 8080
EXPOSE 8081

# Build-Stage
FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
ARG BUILD_CONFIGURATION=Release
WORKDIR /src

# Copy project files
COPY ["zeiterfassung_api/ZeiterfassungApi.csproj", "zeiterfassung_api/"]
COPY ["ZeiterfassungApi.Tests/ZeiterfassungApi.Tests.csproj", "ZeiterfassungApi.Tests/"]

# Restore dependencies
RUN dotnet restore "zeiterfassung_api/ZeiterfassungApi.csproj"

# Copy source code
COPY . .

# Build application
WORKDIR "/src/zeiterfassung_api"
RUN dotnet build "ZeiterfassungApi.csproj" -c $BUILD_CONFIGURATION -o /app/build

# Test-Stage (optional, kann übersprungen werden mit --target publish)
FROM build AS test
WORKDIR /src
RUN dotnet test "ZeiterfassungApi.Tests/ZeiterfassungApi.Tests.csproj" \
    --configuration $BUILD_CONFIGURATION \
    --no-build \
    --verbosity normal \
    --logger trx \
    --results-directory /app/test-results

# Publish-Stage
FROM build AS publish
ARG BUILD_CONFIGURATION=Release
RUN dotnet publish "ZeiterfassungApi.csproj" \
    -c $BUILD_CONFIGURATION \
    -o /app/publish \
    /p:UseAppHost=false \
    --no-restore

# Final runtime image
FROM base AS final
WORKDIR /app

# Create non-root user for security
RUN adduser --disabled-password --gecos '' --shell /bin/bash --uid 1001 appuser

# Create directories and set permissions
RUN mkdir -p /app/logs /app/logs/audit && \
    chown -R appuser:appuser /app

# Copy published application
COPY --from=publish /app/publish .

# Switch to non-root user
USER appuser

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8080/health/ping || exit 1

# Environment variables
ENV ASPNETCORE_ENVIRONMENT=Production
ENV ASPNETCORE_URLS=http://+:8080
ENV ASPNETCORE_HTTP_PORTS=8080

# Entry point
ENTRYPOINT ["dotnet", "ZeiterfassungApi.dll"]