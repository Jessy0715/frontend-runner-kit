# Cloud EMS 開發環境停止腳本
# 適用於 Windows (PowerShell)

$ErrorActionPreference = "SilentlyContinue"

# 專案根目錄
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$BackendDir = Join-Path $ProjectRoot "cloud-ems-backend"

Write-Host "========================================" -ForegroundColor Blue
Write-Host "   Cloud EMS 開發環境停止" -ForegroundColor Blue
Write-Host "========================================" -ForegroundColor Blue

# 停止前端服務 (Node.js / Vite)
Write-Host "`n[1/3] 停止前端開發服務器..." -ForegroundColor Yellow
$frontendProcesses = Get-Process -Name "node" | Where-Object {
    $_.Path -like "*cloud-ems-frontend*" -or
    $_.CommandLine -like "*vite*" -or
    $_.CommandLine -like "*npm*run*dev*"
}

if ($frontendProcesses) {
    foreach ($proc in $frontendProcesses) {
        Write-Host "  → 終止前端程序 (PID: $($proc.Id))" -ForegroundColor Blue
        Stop-Process -Id $proc.Id -Force
    }
    Write-Host "  ✓ 前端服務已停止" -ForegroundColor Green
} else {
    Write-Host "  ℹ 未發現運行中的前端服務" -ForegroundColor Yellow
}

# 停止後端服務 (Spring Boot / Gradle)
Write-Host "`n[2/3] 停止後端 API 服務..." -ForegroundColor Yellow
$backendProcesses = Get-Process -Name "java" | Where-Object {
    $_.CommandLine -like "*ems-api*" -or
    $_.CommandLine -like "*bootRun*"
}

if ($backendProcesses) {
    foreach ($proc in $backendProcesses) {
        Write-Host "  → 終止後端程序 (PID: $($proc.Id))" -ForegroundColor Blue
        Stop-Process -Id $proc.Id -Force
    }
    Write-Host "  ✓ 後端服務已停止" -ForegroundColor Green
} else {
    Write-Host "  ℹ 未發現運行中的後端服務" -ForegroundColor Yellow
}

# 停止 Gradle daemon
$gradleProcesses = Get-Process -Name "java" | Where-Object {
    $_.CommandLine -like "*gradle*"
}
if ($gradleProcesses) {
    foreach ($proc in $gradleProcesses) {
        Write-Host "  → 終止 Gradle daemon (PID: $($proc.Id))" -ForegroundColor Blue
        Stop-Process -Id $proc.Id -Force
    }
}

# 停止基礎設施服務 (PostgreSQL + Redis + RabbitMQ)
Write-Host "`n[3/3] 停止基礎設施服務..." -ForegroundColor Yellow
$infraDir = Join-Path $BackendDir "compose\local"
if (Test-Path $infraDir) {
    Set-Location $infraDir
    docker-compose down *> $null
    Write-Host "  ✓ 基礎設施服務已停止" -ForegroundColor Green
}

Write-Host "`n========================================" -ForegroundColor Blue
Write-Host "✓ 所有開發服務已停止" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Blue
