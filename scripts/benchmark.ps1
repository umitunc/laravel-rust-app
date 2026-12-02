param(
    [int]$Concurrency = 50,
    [int]$Duration = 5
)

$ErrorActionPreference = "Stop"

Write-Host "Starting Laravel for Rust + PHP/Laravel benchmark stack (laravel-rust-docker)..." -ForegroundColor Cyan
docker compose --profile benchmark up -d | Out-Null

Write-Host "Waiting for Laravel for Rust (http://localhost:8000/up)..." -ForegroundColor Gray
for ($i = 0; $i -lt 30; $i++) {
    try {
        $resp = Invoke-RestMethod -Uri "http://127.0.0.1:8000/up" -TimeoutSec 2
        if ($resp.status -eq "ok") { break }
    } catch {}
    Start-Sleep -Seconds 1
}

Write-Host "Waiting for PHP/Laravel baseline (http://localhost:8085/up)..." -ForegroundColor Gray
for ($i = 0; $i -lt 20; $i++) {
    try {
        $resp = Invoke-RestMethod -Uri "http://127.0.0.1:8085/up" -TimeoutSec 2
        if ($resp.status -eq "ok") { break }
    } catch {}
    Start-Sleep -Seconds 1
}

node benchmark/stress.mjs --concurrency $Concurrency --duration $Duration

