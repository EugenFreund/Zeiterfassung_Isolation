# Deployment Script für Zeiterfassung API (PowerShell)
# Deployt die ASP.NET API mit umgebungsspezifischen Konfigurationen

param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("development", "staging", "production")]
    [string]$Environment,
    
    [string]$ApiVersion = "latest",
    [string]$ConfigFile = ".github/workflows/environment-config.yml",
    [switch]$SkipTests,
    [switch]$SkipBackup,
    [switch]$DryRun
)

# Farben für Output
$Colors = @{
    Info = "Blue"
    Success = "Green"
    Warning = "Yellow"
    Error = "Red"
}

function Write-LogInfo {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor $Colors.Info
}

function Write-LogSuccess {
    param([string]$Message)
    Write-Host "[SUCCESS] $Message" -ForegroundColor $Colors.Success
}

function Write-LogWarning {
    param([string]$Message)
    Write-Host "[WARNING] $Message" -ForegroundColor $Colors.Warning
}

function Write-LogError {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor $Colors.Error
}

# Hauptdeployment
Write-Host "=== Zeiterfassung API Deployment ===" -ForegroundColor Cyan
Write-Host "Datum: $(Get-Date)" -ForegroundColor Cyan
Write-Host "Umgebung: $Environment" -ForegroundColor Cyan
Write-Host "API Version: $ApiVersion" -ForegroundColor Cyan
Write-Host "====================================" -ForegroundColor Cyan

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptDir

Write-LogInfo "Projekt-Root: $ProjectRoot"

# Umgebungskonfiguration laden
$ConfigPath = Join-Path $ProjectRoot $ConfigFile
if (-not (Test-Path $ConfigPath)) {
    Write-LogError "Konfigurationsdatei nicht gefunden: $ConfigPath"
    exit 1
}

Write-LogInfo "Lade Umgebungskonfiguration aus: $ConfigPath"

# Environment-spezifische Variablen setzen
switch ($Environment) {
    "development" {
        $ApiBaseUrl = "https://dev-api.zeiterfassung.com/api/v1"
        $DbHost = "dev-postgres.zeiterfassung.com"
        $DbName = "zeiterfassung_dev"
        $JwtIssuer = "ZeiterfassungApi-Dev"
        $JwtAudience = "ZeiterfassungApp-Dev"
        $CorsOrigins = "http://localhost:3000,http://localhost:8080,https://dev.zeiterfassung.com"
        $DockerComposeFile = "docker-compose.yml"
    }
    "staging" {
        $ApiBaseUrl = "https://staging-api.zeiterfassung.com/api/v1"
        $DbHost = "staging-postgres.zeiterfassung.com"
        $DbName = "zeiterfassung_staging"
        $JwtIssuer = "ZeiterfassungApi-Staging"
        $JwtAudience = "ZeiterfassungApp-Staging"
        $CorsOrigins = "https://staging.zeiterfassung.com"
        $DockerComposeFile = "docker-compose.yml"
    }
    "production" {
        $ApiBaseUrl = "https://api.zeiterfassung.com/api/v1"
        $DbHost = "prod-postgres.zeiterfassung.com"
        $DbName = "zeiterfassung_prod"
        $JwtIssuer = "ZeiterfassungApi"
        $JwtAudience = "ZeiterfassungApp"
        $CorsOrigins = "https://zeiterfassung.com,https://www.zeiterfassung.com"
        $DockerComposeFile = "docker-compose.prod.yml"
    }
}

Write-LogInfo "API Base URL: $ApiBaseUrl"
Write-LogInfo "Database Host: $DbHost"
Write-LogInfo "Docker Compose File: $DockerComposeFile"

# Validierung vor Deployment
Write-LogInfo "1. Führe Pre-Deployment-Validierung durch..."

# Prüfe erforderliche Dateien
$RequiredFiles = @(
    $DockerComposeFile,
    "Dockerfile",
    "zeiterfassung_api/ZeiterfassungApi.csproj"
)

foreach ($File in $RequiredFiles) {
    $FilePath = Join-Path $ProjectRoot $File
    if (-not (Test-Path $FilePath)) {
        Write-LogError "Erforderliche Datei nicht gefunden: $File"
        exit 1
    }
}

Write-LogSuccess "Alle erforderlichen Dateien gefunden"

# Prüfe Environment-Variablen
$RequiredEnvVars = @("DB_PASSWORD", "JWT_SECRET_KEY")
$MissingVars = @()

foreach ($EnvVar in $RequiredEnvVars) {
    if ([string]::IsNullOrEmpty([Environment]::GetEnvironmentVariable($EnvVar))) {
        $MissingVars += $EnvVar
    }
}

if ($MissingVars.Count -gt 0) {
    Write-LogError "Fehlende Environment-Variablen: $($MissingVars -join ', ')"
    Write-LogError "Setze diese Variablen vor dem Deployment"
    exit 1
}

Write-LogSuccess "Alle erforderlichen Environment-Variablen sind gesetzt"

# Tests ausführen (falls nicht übersprungen)
if (-not $SkipTests) {
    Write-LogInfo "2. Führe Tests durch..."
    
    # .NET API Tests
    Write-LogInfo "Führe .NET API Tests durch..."
    Set-Location (Join-Path $ProjectRoot "zeiterfassung_api")
    
    if ($DryRun) {
        Write-LogInfo "[DRY RUN] Würde .NET Tests ausführen"
    } else {
        $TestResult = dotnet test --configuration Release --no-build --verbosity normal
        if ($LASTEXITCODE -ne 0) {
            Write-LogError ".NET Tests fehlgeschlagen"
            exit 1
        }
        Write-LogSuccess ".NET Tests erfolgreich"
    }
    
    # Flutter Tests (falls vorhanden)
    $FlutterAppPath = Join-Path $ProjectRoot "zeiterfassung_app"
    if (Test-Path $FlutterAppPath) {
        Write-LogInfo "Führe Flutter Tests durch..."
        Set-Location $FlutterAppPath
        
        if ($DryRun) {
            Write-LogInfo "[DRY RUN] Würde Flutter Tests ausführen"
        } else {
            flutter test
            if ($LASTEXITCODE -ne 0) {
                Write-LogError "Flutter Tests fehlgeschlagen"
                exit 1
            }
            Write-LogSuccess "Flutter Tests erfolgreich"
        }
    }
    
    Set-Location $ProjectRoot
} else {
    Write-LogWarning "Tests übersprungen"
}

# Backup erstellen (falls nicht übersprungen und Production)
if (-not $SkipBackup -and $Environment -eq "production") {
    Write-LogInfo "3. Erstelle Backup..."
    
    if ($DryRun) {
        Write-LogInfo "[DRY RUN] Würde Backup erstellen"
    } else {
        $BackupTag = "backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        
        # Docker Image Backup
        docker tag zeiterfassung-api:current "zeiterfassung-api:$BackupTag"
        if ($LASTEXITCODE -ne 0) {
            Write-LogError "Docker Image Backup fehlgeschlagen"
            exit 1
        }
        
        Write-LogSuccess "Backup erstellt: $BackupTag"
    }
} else {
    Write-LogInfo "Backup übersprungen"
}

# Docker Images bauen
Write-LogInfo "4. Baue Docker Images..."

if ($DryRun) {
    Write-LogInfo "[DRY RUN] Würde Docker Images bauen"
} else {
    # API Image bauen
    docker build -t "zeiterfassung-api:$ApiVersion" -f Dockerfile .
    if ($LASTEXITCODE -ne 0) {
        Write-LogError "Docker Build fehlgeschlagen"
        exit 1
    }
    
    # Tag als current
    docker tag "zeiterfassung-api:$ApiVersion" "zeiterfassung-api:current"
    
    Write-LogSuccess "Docker Images erfolgreich gebaut"
}

# Services stoppen
Write-LogInfo "5. Stoppe aktuelle Services..."

if ($DryRun) {
    Write-LogInfo "[DRY RUN] Würde Services stoppen"
} else {
    docker-compose -f $DockerComposeFile down
    Write-LogSuccess "Services gestoppt"
}

# Environment-Variablen für Docker Compose setzen
Write-LogInfo "6. Setze Environment-Variablen..."

$env:API_BASE_URL = $ApiBaseUrl
$env:DB_HOST = $DbHost
$env:DB_NAME = $DbName
$env:JWT_ISSUER = $JwtIssuer
$env:JWT_AUDIENCE = $JwtAudience
$env:CORS_ALLOWED_ORIGINS = $CorsOrigins
$env:API_VERSION = $ApiVersion

Write-LogSuccess "Environment-Variablen gesetzt"

# Services starten
Write-LogInfo "7. Starte Services mit neuer Konfiguration..."

if ($DryRun) {
    Write-LogInfo "[DRY RUN] Würde Services starten"
} else {
    docker-compose -f $DockerComposeFile up -d
    if ($LASTEXITCODE -ne 0) {
        Write-LogError "Service-Start fehlgeschlagen"
        exit 1
    }
    
    Write-LogSuccess "Services gestartet"
}

# Warte auf Service-Bereitschaft
Write-LogInfo "8. Warte auf Service-Bereitschaft..."

if ($DryRun) {
    Write-LogInfo "[DRY RUN] Würde auf Services warten"
} else {
    $MaxWaitTime = 120  # 2 Minuten
    $WaitInterval = 5   # 5 Sekunden
    $ElapsedTime = 0
    
    do {
        Start-Sleep $WaitInterval
        $ElapsedTime += $WaitInterval
        
        try {
            $Response = Invoke-WebRequest -Uri "$ApiBaseUrl/health/ping" -Method Get -TimeoutSec 5 -ErrorAction Stop
            if ($Response.StatusCode -eq 200) {
                Write-LogSuccess "API ist bereit"
                break
            }
        } catch {
            Write-LogInfo "Warte auf API... ($ElapsedTime/$MaxWaitTime Sekunden)"
        }
        
        if ($ElapsedTime -ge $MaxWaitTime) {
            Write-LogError "Timeout beim Warten auf API-Bereitschaft"
            exit 1
        }
    } while ($true)
}

# Post-Deployment-Tests
Write-LogInfo "9. Führe Post-Deployment-Tests durch..."

if ($DryRun) {
    Write-LogInfo "[DRY RUN] Würde Post-Deployment-Tests ausführen"
} else {
    # Health Check Tests
    $HealthEndpoints = @(
        "/health/ping",
        "/health",
        "/health/ready",
        "/health/live"
    )
    
    foreach ($Endpoint in $HealthEndpoints) {
        try {
            $Response = Invoke-WebRequest -Uri "$ApiBaseUrl$Endpoint" -Method Get -TimeoutSec 10 -ErrorAction Stop
            if ($Response.StatusCode -eq 200) {
                Write-LogSuccess "Health Check erfolgreich: $Endpoint"
            } else {
                Write-LogWarning "Health Check unerwarteter Status: $Endpoint ($($Response.StatusCode))"
            }
        } catch {
            Write-LogError "Health Check fehlgeschlagen: $Endpoint ($($_.Exception.Message))"
            exit 1
        }
    }
    
    # API Connectivity Test
    try {
        $Response = Invoke-WebRequest -Uri "$ApiBaseUrl/api/v1/auth/verify" -Method Post -TimeoutSec 10 -ErrorAction Stop
        if ($Response.StatusCode -in @(400, 401)) {
            Write-LogSuccess "API Connectivity Test erfolgreich (erwarteter 400/401 Status)"
        } else {
            Write-LogWarning "API Connectivity Test unerwarteter Status: $($Response.StatusCode)"
        }
    } catch {
        if ($_.Exception.Response.StatusCode -in @(400, 401)) {
            Write-LogSuccess "API Connectivity Test erfolgreich (erwarteter 400/401 Status)"
        } else {
            Write-LogError "API Connectivity Test fehlgeschlagen: $($_.Exception.Message)"
            exit 1
        }
    }
}

# Cleanup alte Images (nur in Production)
if ($Environment -eq "production" -and -not $DryRun) {
    Write-LogInfo "10. Cleanup alte Docker Images..."
    
    # Behalte nur die letzten 5 Images
    $OldImages = docker images zeiterfassung-api --format "table {{.Tag}}" | grep -v "latest\|current\|backup" | tail -n +6
    if ($OldImages) {
        foreach ($Tag in $OldImages) {
            docker rmi "zeiterfassung-api:$Tag" -f
        }
        Write-LogSuccess "Alte Docker Images bereinigt"
    } else {
        Write-LogInfo "Keine alten Images zum Bereinigen"
    }
}

# Deployment-Zusammenfassung
Write-Host ""
Write-Host "====================================" -ForegroundColor Cyan
Write-LogInfo "Deployment abgeschlossen"
Write-Host "====================================" -ForegroundColor Cyan

Write-LogSuccess "✅ Umgebung: $Environment"
Write-LogSuccess "✅ API Version: $ApiVersion"
Write-LogSuccess "✅ API Base URL: $ApiBaseUrl"
Write-LogSuccess "✅ Services sind bereit"
Write-LogSuccess "✅ Health Checks erfolgreich"

Write-Host ""
Write-LogInfo "Nächste Schritte:"
Write-Host "    1. Überwache die Logs: docker-compose -f $DockerComposeFile logs -f"
Write-Host "    2. Teste die API: Invoke-WebRequest $ApiBaseUrl/health"
Write-Host "    3. Deploye die Flutter App mit neuer API URL"

Write-Host ""
if ($DryRun) {
    Write-LogInfo "DRY RUN abgeschlossen - keine Änderungen vorgenommen"
} else {
    Write-LogSuccess "Deployment erfolgreich abgeschlossen! 🚀"
}

# Rollback-Informationen ausgeben
if ($Environment -eq "production" -and -not $SkipBackup -and -not $DryRun) {
    Write-Host ""
    Write-LogInfo "Rollback-Informationen:"
    Write-Host "    Bei Problemen Rollback ausführen:"
    Write-Host "    docker tag zeiterfassung-api:$BackupTag zeiterfassung-api:current"
    Write-Host "    docker-compose -f $DockerComposeFile up -d"
}