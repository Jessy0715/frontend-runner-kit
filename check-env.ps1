# Cloud EMS 開發環境檢查腳本
# 適用於 Windows (PowerShell)

$ErrorActionPreference = "Continue"

# 檢查是否以管理員權限運行
$IsAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")

if (-not $IsAdmin) {
    Write-Host "⚠ 建議以管理員權限執行此腳本以自動安裝工具" -ForegroundColor Yellow
    Write-Host ""
}

# 函數：檢查並安裝 Scoop
function Install-Scoop {
    Write-Host "`n正在檢查 Scoop..." -ForegroundColor Yellow
    try {
        $scoopVersion = scoop --version 2>$null
        if ($scoopVersion) {
            Write-Host "  ✓ Scoop 已安裝" -ForegroundColor Green
            return $true
        }
    } catch {}

    Write-Host "Scoop 未安裝" -ForegroundColor Yellow
    Write-Host "  Scoop 是 Windows 下的輕量級包管理器，主要用於管理 Java 版本" -ForegroundColor Cyan
    $response = Read-Host "`n是否要安裝 Scoop? (y/n)"
    if ($response -eq 'y' -or $response -eq 'Y') {
        Write-Host "正在安裝 Scoop..." -ForegroundColor Yellow
        try {
            Set-ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
            Invoke-RestMethod get.scoop.sh | Invoke-Expression
            Write-Host "✓ Scoop 安裝完成" -ForegroundColor Green
            Write-Host "  請重新執行腳本以繼續安裝" -ForegroundColor Cyan
            return $true
        } catch {
            Write-Host "❌ Scoop 安裝失敗: $_" -ForegroundColor Red
            Write-Host "  請檢查網路連線或以管理員權限重試" -ForegroundColor Yellow
            return $false
        }
    }
    return $false
}

# 函數：檢查並安裝 nvm-windows
function Install-NVMWindows {
    Write-Host "`n正在檢查 nvm-windows..." -ForegroundColor Yellow
    try {
        $nvmVersion = nvm version 2>$null
        if ($nvmVersion) {
            Write-Host "  ✓ nvm-windows 已安裝 (版本: $nvmVersion)" -ForegroundColor Green
            return $true
        }
    } catch {}

    Write-Host "nvm-windows 未安裝" -ForegroundColor Yellow
    Write-Host "  nvm-windows 是 Windows 版的 Node.js 版本管理器" -ForegroundColor Cyan
    Write-Host "  官方網站: https://github.com/coreybutler/nvm-windows" -ForegroundColor Yellow
    $response = Read-Host "`n是否要在瀏覽器中開啟下載頁面? (y/n)"
    if ($response -eq 'y' -or $response -eq 'Y') {
        Start-Process "https://github.com/coreybutler/nvm-windows/releases"
        Write-Host "`n安裝完成後請重新執行腳本" -ForegroundColor Cyan
        return $false
    }
    return $false
}

# 函數：顯示 Node.js 卸載指引
function Show-NodeUninstallGuide {
    Write-Host "`n📋 Node.js 卸載指引：" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "步驟 1：卸載 Node.js" -ForegroundColor Cyan
    Write-Host "  • 開啟「設定」→「應用程式」" -ForegroundColor White
    Write-Host "  • 搜尋「Node.js」或「Node.js.js」" -ForegroundColor White
    Write-Host "  • 點擊「解除安裝」" -ForegroundColor White
    Write-Host ""
    Write-Host "步驟 2：清理環境變數" -ForegroundColor Cyan
    Write-Host "  • 按 Win+R，輸入 sysdm.cpl，按 Enter" -ForegroundColor White
    Write-Host "  • 點擊「環境變數」" -ForegroundColor White
    Write-Host "  • 在「系統變數」中找到 PATH" -ForegroundColor White
    Write-Host "  • 刪除包含 nodejs、node 的路徑" -ForegroundColor White
    Write-Host "  • 刪除 NODE_PATH、JAVA_HOME (如果存在)" -ForegroundColor White
    Write-Host ""
    Write-Host "步驟 3：重新啟動終端機" -ForegroundColor Cyan
    Write-Host "  • 關閉所有 PowerShell/CMD 視窗" -ForegroundColor White
    Write-Host "  • 重新開啟 PowerShell" -ForegroundColor White
    Write-Host ""
    Write-Host "步驟 4：驗證卸載" -ForegroundColor Cyan
    Write-Host "  • 執行: node --version" -ForegroundColor White
    Write-Host "  • 應該顯示：找不到命令" -ForegroundColor White
    Write-Host ""
    Write-Host "步驟 5：重新執行腳本" -ForegroundColor Cyan
    Write-Host "  .\check-env.ps1" -ForegroundColor Green
    Write-Host ""
}

# 函數：自動安裝工具
function Auto-InstallTool {
    param(
        [string]$ToolName,
        [string]$InstallCommand,
        [string]$PackageName
    )

    Write-Host "正在安裝 $ToolName..." -ForegroundColor Yellow
    try {
        Invoke-Expression $InstallCommand
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✓ $ToolName 安裝完成" -ForegroundColor Green
            return $true
        } else {
            Write-Host "❌ $ToolName 安裝失敗" -ForegroundColor Red
            return $false
        }
    } catch {
        Write-Host "❌ 安裝 $ToolName 時發生錯誤: $_" -ForegroundColor Red
        return $false
    }
}

# 版本需求
$RequiredNodeVersion = [version]"22.21.0"
$RequiredJavaVersion = 25
$MinDockerVersion = [version]"20.10.0"

# 檢查結果
$ChecksPassed = 0
$ChecksFailed = 0

# 函數：檢測系統中所有已安裝的 Java 版本
function Get-JavaVersions {
    $javaVersions = @()
    try {
        $javaPath = (Get-Command java -ErrorAction SilentlyContinue).Source
        if ($javaPath) {
            $javaDir = Split-Path -Parent (Split-Path -Parent $javaPath)
            $versionDir = Split-Path -Parent $javaDir
            $version = Split-Path -Leaf $versionDir
            if ($version -match 'jdk|jre') {
                $javaVersions += $version
            }
        }
    } catch {}

    # 檢查 Program Files
    $programFilesPaths = @(
        "${env:ProgramFiles}\Java",
        "${env:ProgramFiles(x86)}\Java"
    )
    foreach ($path in $programFilesPaths) {
        if (Test-Path $path) {
            Get-ChildItem -Path $path -Directory | ForEach-Object {
                $dirName = $_.Name
                if ($dirName -match 'jdk|jre') {
                    $javaVersions += $dirName
                }
            }
        }
    }

    # 去重並排序
    return $javaVersions | Sort-Object | Get-Unique
}

# 函數：安裝多個 Java 版本
function Install-MultipleJavaVersions {
    param(
        [string[]]$Versions
    )

    foreach ($version in $Versions) {
        if ($version -match '17') {
            Write-Host "正在安裝 Java 17..." -ForegroundColor Yellow
            Auto-InstallTool "Java 17" "scoop install openjdk17" "openjdk17"
        }
        elseif ($version -match '25') {
            Write-Host "正在安裝 Java 25..." -ForegroundColor Yellow
            Auto-InstallTool "Java 25" "scoop install openjdk25" "openjdk25"
        }
        else {
            # 對於其他版本，嘗試匹配
            if ($version -match '(\d+)') {
                $majorVersion = [int]$matches[1]
                if ($majorVersion -ge 17) {
                    Write-Host "正在安裝 $version..." -ForegroundColor Yellow
                    Auto-InstallTool $version "scoop install openjdk$majorVersion" "openjdk$majorVersion"
                }
            }
        }
    }
}

# 函數：調整系統 PATH
function Update-JavaPath {
    param(
        [string]$JavaVersion
    )

    Write-Host "`n是否要將系統 PATH 調整為使用 $JavaVersion? (y/n)" -ForegroundColor Cyan
    Write-Host "  這將設定 JAVA_HOME 和更新 PATH 環境變數" -ForegroundColor Yellow
    $response = Read-Host "或按 Enter 跳過"

    if ($response -eq 'y' -or $response -eq 'Y') {
        try {
            $scoopJavaPath = "$env:USERPROFILE\scoop\apps\$JavaVersion\current"
            if (-not (Test-Path $scoopJavaPath)) {
                Write-Host "❌ 路徑不存在: $scoopJavaPath" -ForegroundColor Red
                return $false
            }

            # 設定 JAVA_HOME
            [Environment]::SetEnvironmentVariable("JAVA_HOME", $scoopJavaPath, "Machine")
            $currentPath = [Environment]::GetEnvironmentVariable("PATH", "Machine")
            $newPath = "$currentPath;$scoopJavaPath\bin"

            # 移除舊的 Java 路徑
            $cleanPath = ($currentPath -split ';' | Where-Object { $_ -notmatch 'java|openjdk' }) -join ';'
            $finalPath = "$cleanPath;$scoopJavaPath\bin"
            [Environment]::SetEnvironmentVariable("PATH", $finalPath, "Machine")

            Write-Host "✓ 環境變數設定完成" -ForegroundColor Green
            Write-Host "  JAVA_HOME: $scoopJavaPath" -ForegroundColor Cyan
            Write-Host "  需要重新啟動終端機才能生效" -ForegroundColor Yellow
            return $true
        } catch {
            Write-Host "❌ 設定失敗: $_" -ForegroundColor Red
            Write-Host "  請嘗試以管理員權限執行 PowerShell" -ForegroundColor Yellow
            return $false
        }
    }
    return $false
}

Write-Host "========================================" -ForegroundColor Blue
Write-Host "   Cloud EMS 開發環境檢查" -ForegroundColor Blue
Write-Host "========================================" -ForegroundColor Blue

# 檢查 Docker
Write-Host "`n[1/5] 檢查 Docker..." -ForegroundColor Yellow
try {
    $dockerVersion = (docker --version) -replace '.*version (\d+\.\d+\.\d+).*', '$1'
    $dockerVer = [version]$dockerVersion
    if ($dockerVer -ge $MinDockerVersion) {
        Write-Host "  ✓ Docker 已安裝 (版本: $dockerVersion)" -ForegroundColor Green
        $ChecksPassed++
    } else {
        Write-Host "  ✗ Docker 版本過舊 (當前: $dockerVersion, 需要: >= $MinDockerVersion)" -ForegroundColor Red
        Write-Host "    建議更新到最新版本" -ForegroundColor Yellow
        $ChecksFailed++
    }
} catch {
    Write-Host "  ✗ Docker 未安裝" -ForegroundColor Red
    Write-Host "    請下載並安裝 Docker Desktop: https://docs.docker.com/desktop/install/windows-install/" -ForegroundColor Yellow
    $ChecksFailed++
}

# 檢查 Docker Compose
Write-Host "`n[2/5] 檢查 Docker Compose..." -ForegroundColor Yellow
try {
    $composeVersion = $null
    try {
        $composeVersion = (docker-compose --version) -replace '.*version (\d+\.\d+\.\d+).*', '$1'
    } catch {
        $composeVersion = (docker compose version --short)
    }
    Write-Host "  ✓ Docker Compose 已安裝 (版本: $composeVersion)" -ForegroundColor Green
    $ChecksPassed++
} catch {
    Write-Host "  ✗ Docker Compose 未安裝" -ForegroundColor Red
    Write-Host "    Docker Desktop 通常已包含 Docker Compose" -ForegroundColor Yellow
    $ChecksFailed++
}

# 檢查 Java
Write-Host "`n[3/5] 檢查 Java..." -ForegroundColor Yellow
$needsJavaInstall = $false
$existingJavaVersions = @()
$currentJavaVersion = $null

try {
    $javaVersionOutput = java -version 2>&1 | Select-String -Pattern 'version'
    $javaVersionString = $javaVersionOutput -replace '.*version "(\d+).*', '$1'
    $currentJavaVersion = [int]$javaVersionString

    if ($currentJavaVersion -ge $RequiredJavaVersion) {
        $javaFullVersion = $javaVersionOutput -replace '.*version "([^"]+)".*', '$1'
        Write-Host "  ✓ Java 已安裝 (版本: $javaFullVersion)" -ForegroundColor Green
        $ChecksPassed++
    } else {
        Write-Host "  ✗ Java 版本過舊 (當前: $javaVersionString, 需要: >= $RequiredJavaVersion)" -ForegroundColor Red
        $needsJavaInstall = $true
        $existingJavaVersions = Get-JavaVersions
        if ($existingJavaVersions.Count -gt 0) {
            Write-Host "`n檢測到系統中的 Java 版本:" -ForegroundColor Cyan
            $existingJavaVersions | ForEach-Object { Write-Host "  - $_" -ForegroundColor White }
        }
    }
} catch {
    Write-Host "  ✗ Java 未安裝" -ForegroundColor Red
    Write-Host "    建議使用 Scoop 安裝" -ForegroundColor Yellow
    $needsJavaInstall = $true
    $existingJavaVersions = Get-JavaVersions
    if ($existingJavaVersions.Count -gt 0) {
        Write-Host "`n檢測到系統中的 Java 版本:" -ForegroundColor Cyan
        $existingJavaVersions | ForEach-Object { Write-Host "  - $_" -ForegroundColor White }
    }
}

if ($needsJavaInstall) {
    Write-Host "`n是否要使用 Scoop 安裝多個 Java 版本? (y/n)" -ForegroundColor Cyan
    Write-Host "  將安裝: Java 25 + 您現有的版本" -ForegroundColor Yellow
    $response = Read-Host "或按 Enter 跳過"
    if ($response -eq 'y' -or $response -eq 'Y') {
        $scoopInstalled = Install-Scoop
        if ($scoopInstalled) {
            $versionsToInstall = $existingJavaVersions + @("Java 25")
            $versionsToInstall = $versionsToInstall | Sort-Object | Get-Unique

            Install-MultipleJavaVersions $versionsToInstall

            Write-Host "`n✓ Java 版本安裝完成" -ForegroundColor Green
            $ChecksPassed++

            # 詢問是否調整 PATH
            Update-JavaPath "openjdk25"
        } else {
            $ChecksFailed++
        }
    } else {
        $ChecksFailed++
    }
}

# 檢查 Node.js
Write-Host "`n[4/5] 檢查 Node.js..." -ForegroundColor Yellow
$nodeInstalled = $false
$currentNodeVersion = $null
$isNvmManaged = $false

try {
    $nodeVersionOutput = node --version
    $nodeInstalled = $true
    $nodeVersionString = $nodeVersionOutput -replace 'v', ''
    $currentNodeVersion = [version]$nodeVersionString

    if ($currentNodeVersion -ge $RequiredNodeVersion) {
        Write-Host "  ✓ Node.js 已安裝 (版本: $nodeVersionString)" -ForegroundColor Green
        $ChecksPassed++
    } else {
        Write-Host "  ✗ Node.js 版本不符 (當前: $nodeVersionString, 需要: >= $RequiredNodeVersion)" -ForegroundColor Red

        # 檢測 Node.js 安裝位置
        $nodePath = (Get-Command node -ErrorAction SilentlyContinue).Source
        $isNvmManaged = $nodePath -match 'nvm'

        if (-not $isNvmManaged) {
            Write-Host "`n⚠ 檢測到使用非 nvm-windows 安裝的 Node.js" -ForegroundColor Yellow
            Write-Host "  建議先卸載現有 Node.js，再使用 nvm-windows 管理" -ForegroundColor Yellow
            Write-Host "  現有路徑: $nodePath" -ForegroundColor Cyan
        }

        Write-Host "`n是否要使用 nvm-windows 安裝 Node.js $RequiredNodeVersion? (y/n)" -ForegroundColor Cyan
        Write-Host "  nvm-windows 是 Windows 版的 Node.js 版本管理器" -ForegroundColor Yellow
        $response = Read-Host "或按 Enter 跳過"
        if ($response -eq 'y' -or $response -eq 'Y') {
            if (-not $isNvmManaged) {
                Show-NodeUninstallGuide
                $ChecksFailed++
            } else {
                $nvmInstalled = Install-NVMWindows
                if ($nvmInstalled) {
                    Write-Host "正在安裝 Node.js $RequiredNodeVersion..." -ForegroundColor Yellow
                    try {
                        nvm install $RequiredNodeVersion
                        nvm use $RequiredNodeVersion
                        Write-Host "✓ Node.js $RequiredNodeVersion 安裝完成" -ForegroundColor Green
                        $ChecksPassed++
                    } catch {
                        Write-Host "❌ Node.js 安裝失敗" -ForegroundColor Red
                        $ChecksFailed++
                    }
                } else {
                    $ChecksFailed++
                }
            }
        } else {
            $ChecksFailed++
        }
    }
} catch {
    Write-Host "  ✗ Node.js 未安裝" -ForegroundColor Red
    Write-Host "    建議使用 nvm-windows 安裝" -ForegroundColor Yellow

    Write-Host "`n是否要使用 nvm-windows 安裝 Node.js $RequiredNodeVersion? (y/n)" -ForegroundColor Cyan
    Write-Host "  nvm-windows 是 Windows 版的 Node.js 版本管理器" -ForegroundColor Yellow
    $response = Read-Host "或按 Enter 跳過"
    if ($response -eq 'y' -or $response -eq 'Y') {
        $nvmInstalled = Install-NVMWindows
        if ($nvmInstalled) {
            Write-Host "正在安裝 Node.js $RequiredNodeVersion..." -ForegroundColor Yellow
            try {
                nvm install $RequiredNodeVersion
                nvm use $RequiredNodeVersion
                Write-Host "✓ Node.js $RequiredNodeVersion 安裝完成" -ForegroundColor Green
                $ChecksPassed++
            } catch {
                Write-Host "❌ Node.js 安裝失敗" -ForegroundColor Red
                $ChecksFailed++
            }
        } else {
            $ChecksFailed++
        }
    } else {
        $ChecksFailed++
    }
}

# 檢查 npm
Write-Host "`n[5/5] 檢查 npm..." -ForegroundColor Yellow
try {
    $npmVersion = npm --version
    Write-Host "  ✓ npm 已安裝 (版本: $npmVersion)" -ForegroundColor Green
    $ChecksPassed++
} catch {
    Write-Host "  ✗ npm 未安裝" -ForegroundColor Red
    Write-Host "    npm 通常隨 Node.js 一起安裝" -ForegroundColor Yellow
    Write-Host "`n建議：使用 nvm-windows 安裝 Node.js" -ForegroundColor Cyan
    Write-Host "  nvm install 22.21.0 && nvm use 22.21.0" -ForegroundColor White
    $ChecksFailed++
}

# 額外檢查：資料目錄
Write-Host "`n[額外] 檢查資料目錄..." -ForegroundColor Yellow
$DataDir = "D:\ems"
if (Test-Path $DataDir) {
    try {
        $testFile = Join-Path $DataDir "test-write.tmp"
        New-Item -Path $testFile -ItemType File -Force | Out-Null
        Remove-Item $testFile -Force
        Write-Host "  ✓ 資料目錄存在且可寫入 ($DataDir)" -ForegroundColor Green
    } catch {
        Write-Host "  ⚠ 資料目錄存在但無寫入權限 ($DataDir)" -ForegroundColor Yellow
        Write-Host "    請檢查目錄權限設定" -ForegroundColor Yellow
    }
} else {
    Write-Host "  ⚠ 資料目錄不存在 ($DataDir)" -ForegroundColor Yellow
    Write-Host "    Docker 會在首次啟動時自動建立" -ForegroundColor Yellow

    $response = Read-Host "`n是否要建立資料目錄? (y/n)"
    if ($response -eq 'y' -or $response -eq 'Y') {
        if ($IsAdmin) {
            try {
                New-Item -Path $DataDir -ItemType Directory -Force | Out-Null
                Write-Host "  ✓ 資料目錄已建立 ($DataDir)" -ForegroundColor Green
            } catch {
                Write-Host "  ✗ 建立資料目錄失敗: $_" -ForegroundColor Red
            }
        } else {
            Write-Host "  ⚠ 需要管理員權限才能建立目錄" -ForegroundColor Yellow
            Write-Host "    或等待 Docker 首次啟動時自動建立" -ForegroundColor Yellow
        }
    }
}

# 總結
Write-Host "`n========================================" -ForegroundColor Blue
Write-Host "   檢查結果總結" -ForegroundColor Blue
Write-Host "========================================" -ForegroundColor Blue
Write-Host "  通過: $ChecksPassed" -ForegroundColor Green
Write-Host "  失敗: $ChecksFailed" -ForegroundColor Red

if ($ChecksFailed -eq 0) {
    Write-Host "`n✓ 所有檢查通過！您可以開始使用開發環境。" -ForegroundColor Green
    Write-Host "執行 .\start-dev.ps1 啟動開發環境" -ForegroundColor Blue
    exit 0
} else {
    Write-Host "`n⚠ 有 $ChecksFailed 項檢查未通過" -ForegroundColor Yellow

    # 檢查是否有自動安裝嘗試
    if ($ChecksPassed -gt 0) {
        Write-Host "`n部分工具已嘗試自動安裝。" -ForegroundColor Cyan
        Write-Host "如果剛才進行了安裝，請重新執行此腳本以驗證。" -ForegroundColor Cyan
        Write-Host "`n重新執行腳本: .\check-env.ps1" -ForegroundColor Blue
    } else {
        Write-Host "您可以：" -ForegroundColor Yellow
        Write-Host "  1. 重新執行此腳本並選擇自動安裝" -ForegroundColor White
        Write-Host "  2. 手動安裝缺少的工具" -ForegroundColor White
        Write-Host "`n快速安裝：" -ForegroundColor Cyan
        Write-Host "  Java:  scoop install openjdk25" -ForegroundColor White
        Write-Host "  Node.js: nvm install 22.21.0 && nvm use 22.21.0" -ForegroundColor White
    }
    exit 1
}
