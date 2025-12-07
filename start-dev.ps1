# Cloud EMS 全端開發環境一鍵啟動腳本
# 適用於 Windows (PowerShell)

$ErrorActionPreference = "Stop"

# 專案根目錄
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$BackendDir = Join-Path $ProjectRoot "cloud-ems-backend"
$FrontendDir = Join-Path $ProjectRoot "cloud-ems-frontend"

# Log 目錄
$LogDir = Join-Path $ProjectRoot ".logs"
if (!(Test-Path $LogDir)) {
    New-Item -ItemType Directory -Path $LogDir | Out-Null
}

# 背景程序列表
$Global:BackgroundJobs = @()

Write-Host "========================================" -ForegroundColor Blue
Write-Host "   Cloud EMS 開發環境啟動" -ForegroundColor Blue
Write-Host "========================================" -ForegroundColor Blue

# 清理函數
function Cleanup {
    Write-Host "`n正在清理並退出..." -ForegroundColor Yellow

    # 停止所有背景工作
    foreach ($job in $Global:BackgroundJobs) {
        if ($job -and (Get-Process -Id $job.Id -ErrorAction SilentlyContinue)) {
            Write-Host "終止程序 PID: $($job.Id)" -ForegroundColor Yellow
            Stop-Process -Id $job.Id -Force -ErrorAction SilentlyContinue
        }
    }

    # 停止可能的 npm/gradle 程序
    Get-Process -Name "node" -ErrorAction SilentlyContinue | Where-Object {
        $_.Path -like "*cloud-ems-frontend*"
    } | Stop-Process -Force -ErrorAction SilentlyContinue

    Get-Process -Name "java" -ErrorAction SilentlyContinue | Where-Object {
        $_.CommandLine -like "*ems-api*"
    } | Stop-Process -Force -ErrorAction SilentlyContinue

    exit 0
}

# 註冊 Ctrl+C 處理
Register-EngineEvent -SourceIdentifier PowerShell.Exiting -Action { Cleanup } | Out-Null

try {
    # 步驟 1: 啟動後端基礎設施
    Write-Host "`n[1/5] 啟動後端基礎設施 (PostgreSQL + Redis + RabbitMQ)" -ForegroundColor Green

    Set-Location (Join-Path $BackendDir "compose\local")
    Write-Host "  → 啟動統一基礎設施服務..." -ForegroundColor Blue
    $infraLog = Join-Path $LogDir "infrastructure.log"
    docker-compose up -d *> $infraLog
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  ✓ 基礎設施服務啟動成功" -ForegroundColor Green
    } else {
        Write-Host "  ✗ 基礎設施服務啟動失敗，請檢查 $infraLog" -ForegroundColor Red
        exit 1
    }

    # 步驟 2: 等待資料庫就緒
    Write-Host "`n[2/5] 等待資料庫服務就緒..." -ForegroundColor Green

    Write-Host "  → 檢查 PostgreSQL 連線..." -ForegroundColor Blue
    $retries = 30
    $success = $false
    for ($i = 1; $i -le $retries; $i++) {
        try {
            docker exec ems-db pg_isready -U emsdbo *> $null
            if ($LASTEXITCODE -eq 0) {
                Write-Host "  ✓ PostgreSQL 已就緒" -ForegroundColor Green
                $success = $true
                break
            }
        } catch {}
        Start-Sleep -Seconds 1
    }
    if (!$success) {
        Write-Host "  ✗ PostgreSQL 啟動超時" -ForegroundColor Red
        Cleanup
    }

    Write-Host "  → 檢查 Redis 連線..." -ForegroundColor Blue
    $success = $false
    for ($i = 1; $i -le $retries; $i++) {
        try {
            docker exec redis-master redis-cli ping *> $null
            if ($LASTEXITCODE -eq 0) {
                Write-Host "  ✓ Redis 已就緒" -ForegroundColor Green
                $success = $true
                break
            }
        } catch {}
        Start-Sleep -Seconds 1
    }
    if (!$success) {
        Write-Host "  ✗ Redis 啟動超時" -ForegroundColor Red
        Cleanup
    }

    # 步驟 3: 啟動後端 API 服務
    Write-Host "`n[3/5] 啟動後端 API 服務 (Spring Boot)" -ForegroundColor Green

    Set-Location $BackendDir

    Write-Host "  → 啟動 ems-api (port 8080)..." -ForegroundColor Blue
    Write-Host "  (此過程需要 30-60 秒，請耐心等待)" -ForegroundColor Yellow

    $apiLog = Join-Path $LogDir "ems-api.log"

    # 使用 Start-Process 在背景啟動 Gradle
    $gradleProcess = Start-Process -FilePath ".\gradlew.bat" `
        -ArgumentList ":ems-service:ems-api:bootRun","-Dspring.profiles.active=dev" `
        -NoNewWindow `
        -PassThru `
        -RedirectStandardOutput $apiLog `
        -RedirectStandardError $apiLog

    $Global:BackgroundJobs += $gradleProcess

    Write-Host "  → 等待 Spring Boot 啟動..." -ForegroundColor Blue
    $success = $false
    for ($i = 1; $i -le 60; $i++) {
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:8080/actuator/health" -UseBasicParsing -ErrorAction SilentlyContinue
            if ($response.StatusCode -eq 200) {
                Write-Host "  ✓ ems-api 已成功啟動 (PID: $($gradleProcess.Id))" -ForegroundColor Green
                $success = $true
                break
            }
        } catch {}
        Write-Host "  [$i/60] 啟動中..." -ForegroundColor Blue -NoNewline
        Write-Host "`r" -NoNewline
        Start-Sleep -Seconds 2
    }

    if (!$success) {
        Write-Host "  ✗ ems-api 啟動超時或失敗" -ForegroundColor Red
        Write-Host "  請檢查 $apiLog" -ForegroundColor Yellow
        Cleanup
    }

    # 步驟 4: 啟動前端開發服務器
    Write-Host "`n[4/5] 啟動前端開發服務器 (React + Vite)" -ForegroundColor Green

    Set-Location $FrontendDir

    # 檢查 node_modules 是否存在
    if (!(Test-Path "node_modules")) {
        Write-Host "  → 首次執行，安裝前端依賴..." -ForegroundColor Yellow
        npm install
    }

    Write-Host "  → 啟動前端開發服務器 (port 3002)..." -ForegroundColor Blue

    $frontendLog = Join-Path $LogDir "frontend.log"

    # 使用 Start-Process 在背景啟動 npm
    $npmProcess = Start-Process -FilePath "npm" `
        -ArgumentList "run","dev" `
        -NoNewWindow `
        -PassThru `
        -RedirectStandardOutput $frontendLog `
        -RedirectStandardError $frontendLog

    $Global:BackgroundJobs += $npmProcess

    Write-Host "  → 等待 Vite 開發服務器啟動..." -ForegroundColor Blue
    $success = $false
    for ($i = 1; $i -le 30; $i++) {
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:3002" -UseBasicParsing -ErrorAction SilentlyContinue
            if ($response.StatusCode -eq 200) {
                Write-Host "  ✓ 前端開發服務器已啟動 (PID: $($npmProcess.Id))" -ForegroundColor Green
                $success = $true
                break
            }
        } catch {}
        Write-Host "  [$i/30] 啟動中..." -ForegroundColor Blue -NoNewline
        Write-Host "`r" -NoNewline
        Start-Sleep -Seconds 2
    }

    if (!$success) {
        Write-Host "  ✗ 前端開發服務器啟動超時或失敗" -ForegroundColor Red
        Write-Host "  請檢查 $frontendLog" -ForegroundColor Yellow
        Cleanup
    }

    # 步驟 5: 顯示服務資訊
    Write-Host "`n[5/5] 全端開發環境啟動完成！" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Blue
    Write-Host "✓ 所有服務已成功啟動" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Blue
    Write-Host ""
    Write-Host "服務訪問地址：" -ForegroundColor Yellow
    Write-Host "  前端應用:     http://localhost:3002" -ForegroundColor Green
    Write-Host "  後端 API:     http://localhost:8080" -ForegroundColor Green
    Write-Host "  Swagger UI:   http://localhost:8080/swagger-ui/index.html" -ForegroundColor Green
    Write-Host "  健康檢查:     http://localhost:8080/actuator/health" -ForegroundColor Green
    Write-Host ""
    Write-Host "基礎設施服務：" -ForegroundColor Yellow
    Write-Host "  PostgreSQL:   localhost:5432 (用戶: emsdbo)" -ForegroundColor Green
    Write-Host "  Redis:        localhost:6379" -ForegroundColor Green
    Write-Host ""
    Write-Host "預設管理員帳號：" -ForegroundColor Yellow
    Write-Host "  帳號: BWEMS" -ForegroundColor Green
    Write-Host "  Email: bwems@billionwatts.com" -ForegroundColor Green
    Write-Host ""
    Write-Host "日誌檔案位置：" -ForegroundColor Yellow
    Write-Host "  $LogDir\" -ForegroundColor Green
    Write-Host ""
    Write-Host "按 Ctrl+C 停止所有服務" -ForegroundColor Yellow
    Write-Host "========================================" -ForegroundColor Blue

    # 保持腳本運行
    while ($true) {
        Start-Sleep -Seconds 1

        # 檢查背景程序是否還在運行
        $allRunning = $true
        foreach ($job in $Global:BackgroundJobs) {
            if (!(Get-Process -Id $job.Id -ErrorAction SilentlyContinue)) {
                $allRunning = $false
                break
            }
        }

        if (!$allRunning) {
            Write-Host "`n服務異常終止，開始清理..." -ForegroundColor Red
            Cleanup
        }
    }

} catch {
    Write-Host "`n發生錯誤: $_" -ForegroundColor Red
    Cleanup
}
