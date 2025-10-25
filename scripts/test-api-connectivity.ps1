# API Connectivity Test Script für CI/CD Pipeline
# Testet die Konnektivität und Funktionalität der ASP.NET API

param(
    [Parameter(Mandatory=$true)]
    [string]$ApiBaseUrl,
    
    [int]$TimeoutSeconds = 30,
    [int]$RetryAttempts = 3,
    [int]$RetryDelaySeconds = 5,
    [switch]$Verbose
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

function Test-ApiEndpoint {
    param(
        [string]$Url,
        [string]$Method = "GET",
        [hashtable]$Headers = @{},
        [string]$Body = $null,
        [int[]]$ExpectedStatusCodes = @(200),
        [string]$Description = ""
    )
    
    $TestName = if ($Description) { $Description } else { "$Method $Url" }
    
    for ($attempt = 1; $attempt -le $RetryAttempts; $attempt++) {
        try {
            $requestParams = @{
                Uri = $Url
                Method = $Method
                TimeoutSec = $TimeoutSeconds
                ErrorAction = 'Stop'
            }
            
            if ($Headers.Count -gt 0) {
                $requestParams.Headers = $Headers
            }
            
            if ($Body) {
                $requestParams.Body = $Body
                $requestParams.ContentType = "application/json"
            }
            
            if ($Verbose) {
                Write-LogInfo "Teste: $TestName (Versuch $attempt/$RetryAttempts)"
            }
            
            $response = Invoke-WebRequest @requestParams
            
            if ($response.StatusCode -in $ExpectedStatusCodes) {
                Write-LogSuccess "✅ $TestName - Status: $($response.StatusCode)"
                return @{ Success = $true; StatusCode = $response.StatusCode; Content = $response.Content }
            } else {
                Write-LogWarning "⚠️ $TestName - Unerwarteter Status: $($response.StatusCode)"
                return @{ Success = $false; StatusCode = $response.StatusCode; Content = $response.Content }
            }
        }
        catch {
            $statusCode = $null
            if ($_.Exception.Response) {
                $statusCode = [int]$_.Exception.Response.StatusCode
            }
            
            if ($statusCode -and $statusCode -in $ExpectedStatusCodes) {
                Write-LogSuccess "✅ $TestName - Status: $statusCode (erwartet)"
                return @{ Success = $true; StatusCode = $statusCode; Content = $null }
            }
            
            if ($attempt -eq $RetryAttempts) {
                Write-LogError "❌ $TestName - Fehler: $($_.Exception.Message)"
                return @{ Success = $false; StatusCode = $statusCode; Error = $_.Exception.Message }
            } else {
                Write-LogWarning "⚠️ $TestName - Versuch $attempt fehlgeschlagen, wiederhole in $RetryDelaySeconds Sekunden..."
                Start-Sleep $RetryDelaySeconds
            }
        }
    }
}

# Haupttest
Write-Host "=== API Connectivity Tests ===" -ForegroundColor Cyan
Write-Host "API Base URL: $ApiBaseUrl" -ForegroundColor Cyan
Write-Host "Timeout: $TimeoutSeconds Sekunden" -ForegroundColor Cyan
Write-Host "Retry Attempts: $RetryAttempts" -ForegroundColor Cyan
Write-Host "==============================" -ForegroundColor Cyan

$TestResults = @()
$FailedTests = 0

# 1. Health Check Tests
Write-LogInfo "1. Health Check Tests"

# Ping Endpoint (einfachster Test)
$result = Test-ApiEndpoint -Url "$ApiBaseUrl/health/ping" -Description "Health Ping"
$TestResults += $result
if (-not $result.Success) { $FailedTests++ }

# Detailed Health Check
$result = Test-ApiEndpoint -Url "$ApiBaseUrl/health" -Description "Detailed Health Check"
$TestResults += $result
if (-not $result.Success) { $FailedTests++ }

# Readiness Check
$result = Test-ApiEndpoint -Url "$ApiBaseUrl/health/ready" -Description "Readiness Check"
$TestResults += $result
if (-not $result.Success) { $FailedTests++ }

# Liveness Check
$result = Test-ApiEndpoint -Url "$ApiBaseUrl/health/live" -Description "Liveness Check"
$TestResults += $result
if (-not $result.Success) { $FailedTests++ }

# 2. API Endpoint Tests
Write-LogInfo "2. API Endpoint Tests"

# Auth Verify Endpoint (sollte 400/401 zurückgeben ohne Token)
$result = Test-ApiEndpoint -Url "$ApiBaseUrl/api/v1/auth/verify" -Method "POST" -ExpectedStatusCodes @(400, 401) -Description "Auth Verify (ohne Token)"
$TestResults += $result
if (-not $result.Success) { $FailedTests++ }

# Auth Login Endpoint (sollte 400/401 zurückgeben ohne Credentials)
$result = Test-ApiEndpoint -Url "$ApiBaseUrl/api/v1/auth/login" -Method "POST" -ExpectedStatusCodes @(400, 401) -Description "Auth Login (ohne Credentials)"
$TestResults += $result
if (-not $result.Success) { $FailedTests++ }

# Time Entries Endpoint (sollte 401 zurückgeben ohne Token)
$result = Test-ApiEndpoint -Url "$ApiBaseUrl/api/v1/timeentries" -Method "GET" -ExpectedStatusCodes @(401) -Description "Time Entries (ohne Token)"
$TestResults += $result
if (-not $result.Success) { $FailedTests++ }

# 3. CORS Tests (falls möglich)
Write-LogInfo "3. CORS Tests"

# Preflight Request Test
$corsHeaders = @{
    "Origin" = "https://zeiterfassung.com"
    "Access-Control-Request-Method" = "POST"
    "Access-Control-Request-Headers" = "Content-Type,Authorization"
}

$result = Test-ApiEndpoint -Url "$ApiBaseUrl/api/v1/auth/login" -Method "OPTIONS" -Headers $corsHeaders -ExpectedStatusCodes @(200, 204) -Description "CORS Preflight"
$TestResults += $result
if (-not $result.Success) { $FailedTests++ }

# 4. API Versioning Tests
Write-LogInfo "4. API Versioning Tests"

# Test verschiedene API-Versionen
$versionTests = @(
    @{ Version = "v1"; Expected = @(200, 400, 401) },
    @{ Version = "v2"; Expected = @(200, 400, 401, 404) }
)

foreach ($versionTest in $versionTests) {
    $result = Test-ApiEndpoint -Url "$ApiBaseUrl/api/$($versionTest.Version)/auth/verify" -Method "POST" -ExpectedStatusCodes $versionTest.Expected -Description "API Version $($versionTest.Version)"
    $TestResults += $result
    if (-not $result.Success) { $FailedTests++ }
}

# 5. Performance Tests (einfache Response-Zeit-Messung)
Write-LogInfo "5. Performance Tests"

$performanceTests = @(
    "$ApiBaseUrl/health/ping",
    "$ApiBaseUrl/health",
    "$ApiBaseUrl/api/v1/auth/verify"
)

foreach ($url in $performanceTests) {
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    
    try {
        $response = Invoke-WebRequest -Uri $url -Method GET -TimeoutSec $TimeoutSeconds -ErrorAction Stop
        $stopwatch.Stop()
        $responseTime = $stopwatch.ElapsedMilliseconds
        
        if ($responseTime -lt 1000) {
            Write-LogSuccess "✅ Performance Test - $url: ${responseTime}ms"
        } elseif ($responseTime -lt 5000) {
            Write-LogWarning "⚠️ Performance Test - $url: ${responseTime}ms (langsam)"
        } else {
            Write-LogError "❌ Performance Test - $url: ${responseTime}ms (zu langsam)"
            $FailedTests++
        }
    }
    catch {
        $stopwatch.Stop()
        # Für Auth-Endpoints sind 400/401 Fehler erwartet
        if ($url -like "*auth*" -and $_.Exception.Response.StatusCode -in @(400, 401)) {
            $responseTime = $stopwatch.ElapsedMilliseconds
            Write-LogSuccess "✅ Performance Test - $url: ${responseTime}ms (erwarteter Auth-Fehler)"
        } else {
            Write-LogError "❌ Performance Test - $url: Fehler - $($_.Exception.Message)"
            $FailedTests++
        }
    }
}

# 6. Security Tests (grundlegende Checks)
Write-LogInfo "6. Security Tests"

# Test auf Security Headers
try {
    $response = Invoke-WebRequest -Uri "$ApiBaseUrl/health" -Method GET -TimeoutSec $TimeoutSeconds -ErrorAction Stop
    
    $securityHeaders = @(
        "X-Content-Type-Options",
        "X-Frame-Options",
        "X-XSS-Protection"
    )
    
    foreach ($header in $securityHeaders) {
        if ($response.Headers[$header]) {
            Write-LogSuccess "✅ Security Header vorhanden: $header"
        } else {
            Write-LogWarning "⚠️ Security Header fehlt: $header"
        }
    }
}
catch {
    Write-LogWarning "⚠️ Security Header Test fehlgeschlagen: $($_.Exception.Message)"
}

# Test auf Server-Informationen (sollten in Production versteckt sein)
try {
    $response = Invoke-WebRequest -Uri "$ApiBaseUrl/health" -Method GET -TimeoutSec $TimeoutSeconds -ErrorAction Stop
    
    if ($response.Headers["Server"]) {
        Write-LogWarning "⚠️ Server Header sichtbar: $($response.Headers['Server'])"
    } else {
        Write-LogSuccess "✅ Server Header versteckt"
    }
}
catch {
    Write-LogWarning "⚠️ Server Header Test fehlgeschlagen"
}

# Zusammenfassung
Write-Host ""
Write-Host "==============================" -ForegroundColor Cyan
Write-LogInfo "Test-Zusammenfassung"
Write-Host "==============================" -ForegroundColor Cyan

$TotalTests = $TestResults.Count
$PassedTests = $TotalTests - $FailedTests

Write-Host "Gesamt Tests: $TotalTests" -ForegroundColor White
Write-Host "Erfolgreich: $PassedTests" -ForegroundColor Green
Write-Host "Fehlgeschlagen: $FailedTests" -ForegroundColor Red

if ($FailedTests -eq 0) {
    Write-LogSuccess "🎉 Alle API Connectivity Tests erfolgreich!"
    exit 0
} else {
    Write-LogError "❌ $FailedTests von $TotalTests Tests fehlgeschlagen"
    
    # Detaillierte Fehlerinformationen
    Write-Host ""
    Write-LogInfo "Fehlgeschlagene Tests:"
    foreach ($result in $TestResults) {
        if (-not $result.Success) {
            $errorInfo = if ($result.Error) { $result.Error } else { "Status: $($result.StatusCode)" }
            Write-Host "  - $errorInfo" -ForegroundColor Red
        }
    }
    
    exit 1
}