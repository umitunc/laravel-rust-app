<#
.SYNOPSIS
    One-Click Docker Setup for Laravel for Rust (Windows PowerShell)
.EXAMPLE
    .\scripts\setup.ps1
    .\scripts\setup.ps1 -Yes -Profiles @("tools", "tracing")
#>

param(
    [switch]$Yes,
    [string[]]$Profiles = @()
)

$ErrorActionPreference = "Stop"

$RootDir = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $RootDir

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  Laravel for Rust - One-Click Docker Compose Setup" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host ""

# 1. Verify Docker & Docker Compose v2
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Error "Docker is not installed. Install Docker Desktop first."
    exit 1
}

try {
    docker compose version | Out-Null
    docker info | Out-Null
} catch {
    Write-Error "Docker daemon is not running or Docker Compose v2 is unavailable."
    exit 1
}

# 2. Create .env from .env.example
if (-not (Test-Path ".env")) {
    Copy-Item ".env.example" ".env"
    Write-Host "[OK] Created .env from .env.example" -ForegroundColor Green
} else {
    Write-Host "[OK] Found existing .env" -ForegroundColor Green
}

# 3. Generate APP_KEY if empty
$envContent = Get-Content ".env" -Raw
if ($envContent -match "(?m)^APP_KEY=\s*$") {
    $bytes = New-Object byte[] 32
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $newKey = "base64:" + [Convert]::ToBase64String($bytes)
    $envContent = $envContent -replace "(?m)^APP_KEY=.*$", "APP_KEY=$newKey"
    Set-Content ".env" $envContent -NoNewline
    Write-Host "[OK] Generated cryptographically secure APP_KEY" -ForegroundColor Green
} else {
    Write-Host "[OK] APP_KEY already configured" -ForegroundColor Green
}

# 4. Check for Laravel for Rust application in ./app
if (-not (Test-Path ".\app\Cargo.toml")) {
    Write-Host ""
    Write-Host "[INFO] No Laravel for Rust application found in .\app." -ForegroundColor Yellow

    if (Get-Command laravel -ErrorAction SilentlyContinue) {
        $answer = "Y"
        if (-not $Yes) {
            $answer = Read-Host "Scaffold a new Laravel for Rust app in .\app using 'laravel new --rust'? [Y/n]"
        }
        if ([string]::IsNullOrWhiteSpace($answer) -or $answer -match "^[Yy]") {
            laravel new app --rust
            Write-Host "[OK] Scaffolded Laravel for Rust application in .\app" -ForegroundColor Green
        }
    } else {
        Write-Host "[INFO] Tip: Install the Laravel CLI or copy your existing app into .\app:" -ForegroundColor Yellow
        Write-Host "       powershell -ExecutionPolicy Bypass -c `"irm https://laravel.com/install.ps1 | iex`""
        Write-Host "       laravel new app --rust"
        Write-Host ""
        Write-Host "[INFO] Starting database & Valkey services so your environment is ready..."
        docker compose up -d postgres valkey
        Write-Host "[OK] Postgres & Valkey are running. Add your app to .\app and run 'docker compose up -d --build'." -ForegroundColor Green
        exit 0
    }
}

# 5. Start full stack
$profileArgs = @()
foreach ($p in $Profiles) {
    $profileArgs += "--profile"
    $profileArgs += $p
}

Write-Host ""
Write-Host "[INFO] Building and starting Docker Compose stack..." -ForegroundColor Cyan
docker compose @profileArgs up -d --build

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "  Setup Complete!" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "  App URL:      http://localhost:8000"
Write-Host "  Health Check: http://localhost:8000/up"
Write-Host "  View Logs:    docker compose logs -f app queue scheduler"
Write-Host "==========================================================" -ForegroundColor Green
