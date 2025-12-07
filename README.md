# Cloud EMS

> Cloud-based Energy Management System - 雲端能源管理系統

## 📋 專案簡介

Cloud EMS 是一個現代化的能源管理系統，提供即時監控、數據分析和設備管理功能。系統採用前後端分離架構，支援跨平台開發環境。

### 主要功能

- 🔌 **設備監控**：即時監控能源設備狀態
- 📊 **數據分析**：歷史數據查詢與視覺化分析
- 🗺️ **地圖視圖**：地理位置展示與互動式地圖
- 👥 **用戶管理**：完整的權限控制與用戶管理
- 🎨 **主題切換**：支援亮色/暗色模式

## 🏗️ 技術架構

### 前端

- **框架**：React 19 + TypeScript
- **構建工具**：Vite
- **UI 框架**：Ant Design 5
- **狀態管理**：Redux Toolkit
- **地圖**：Leaflet
- **開發伺服器**：Port 3002

### 後端

- **框架**：Spring Boot (Java)
- **資料庫**：PostgreSQL + TimescaleDB
- **快取**：Redis
- **訊息佇列**：RabbitMQ
- **API 文檔**：Swagger UI
- **開發伺服器**：Port 8080

## 🚀 快速開始

### 系統需求

#### 共同需求

- Docker & Docker Compose
- Git

#### Linux/WSL 環境

- Bash
- Node.js >= 22.21.0
- Java 25 (建議使用 SDKman 管理)

#### Windows 環境

- PowerShell
- Node.js >= 22.21.0
- Java 25

### 環境檢查與自動安裝（強烈建議）

在首次啟動前，**必須**執行環境檢查腳本。腳本會自動檢查並提供互動式安裝功能：

#### Linux/WSL/macOS

```bash
./check-env.sh
```

#### Windows (PowerShell)

```powershell
.\check-env.ps1
```

#### 🔍 檢查項目

環境檢查腳本會驗證：

- ✅ Docker & Docker Compose 版本
- ✅ Java 版本 (需要 25)
- ✅ Node.js 版本 (需要 >= 22.21.0)
- ✅ npm 是否可用
- ✅ 資料目錄權限

#### 🚀 自動安裝功能

**全新功能**：腳本提供智能化的自動安裝引導！

- **Linux/WSL/macOS**：
  - 使用 **nvm** 管理 Node.js 版本
  - 使用 **SDKMAN** 管理 Java 版本

- **Windows**：
  - 使用 **nvm-windows** 管理 Node.js 版本
  - 使用 **Scoop** 管理 Java 版本

當檢測到工具缺失或版本不符時，腳本會：

1. 🔍 **智能檢測**：自動掃描系統中已安裝的版本
2. 📋 **顯示選項**：提供多版本共存安裝建議
3. 💻 **一鍵安裝**：自動下載並安裝所需工具
4. ⚙️ **自動配置**：可選擇自動配置環境變數

#### 示例輸出

```
[3/5] 檢查 Java...
✗ Java 版本過舊 (當前: 17, 需要: >= 25)

檢測到系統中的 Java 版本:
  - jdk-17.0.12

是否要使用 Scoop 安裝多個 Java 版本? (y/n)
  將安裝: Java 25 + 您現有的版本
```

#### 💡 推薦工具管理方式

**Linux/macOS**：
```bash
# Node.js
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
nvm install 22.21.0 && nvm use 22.21.0

# Java
curl -s "https://get.sdkman.io" | bash
sdk install java 25.0.1-tem
```

**Windows**：
```powershell
# 下載並安裝 nvm-windows
# 從 https://github.com/coreybutler/nvm-windows/releases

# 安裝 Node.js
nvm install 22.21.0 && nvm use 22.21.0

# 安裝 Scoop（如果尚未安裝）
Invoke-RestMethod get.scoop.sh | Invoke-Expression

# 安裝 Java
scoop install openjdk25
```

#### ⚠️ 重要提醒

**Windows 用戶注意**：如果已安裝 Node.js，建議先卸載後再使用 nvm-windows 管理，以避免 PATH 衝突。腳本會提供詳細的卸載指引。

### 一鍵啟動開發環境

本專案提供一鍵啟動腳本，會自動啟動所有必要的服務：

#### Linux/WSL/macOS

```bash
./start-dev.sh
```

#### Windows (PowerShell)

```powershell
.\start-dev.ps1
```

### 啟動流程

腳本會依序執行以下步驟：

1. **啟動基礎設施** (PostgreSQL + Redis + RabbitMQ)
2. **等待資料庫就緒**
3. **啟動後端 API 服務** (Spring Boot)
4. **啟動前端開發服務器** (React + Vite)

### 服務訪問地址

啟動成功後，可以訪問以下服務：

| 服務              | 地址                                        | 說明             |
| ----------------- | ------------------------------------------- | ---------------- |
| 前端應用          | http://localhost:3002                       | React 開發服務器 |
| 後端 API          | http://localhost:8080                       | Spring Boot API  |
| Swagger UI        | http://localhost:8080/swagger-ui/index.html | API 文檔         |
| 健康檢查          | http://localhost:8080/actuator/health       | 服務狀態         |
| PostgreSQL        | localhost:5432                              | 資料庫           |
| Redis             | localhost:6379                              | 快取服務         |
| RabbitMQ          | localhost:5672                              | AMQP 協議        |
| RabbitMQ 管理介面 | http://localhost:15672                      | 訊息佇列管理     |

### 預設帳號

**管理員帳號**：

- 帳號：`BWEMS`
- Email：`bwems@xxxx.com`

**RabbitMQ 管理介面**：

- 用戶：`ems`
- 密碼：`xxxx`

## 🛑 停止開發環境

#### Linux/WSL/macOS

```bash
./stop-dev.sh
```

#### Windows (PowerShell)

```powershell
.\stop-dev.ps1
```

## 📁 專案結構

```
cloud-ems/
├── cloud-ems-frontend/          # 前端專案
│   ├── src/                     # 原始碼
│   ├── public/                  # 靜態資源
│   └── package.json             # 前端依賴
│
├── cloud-ems-backend/           # 後端專案
│   ├── ems-service/             # 服務層
│   ├── ems-infra/               # 基礎設施
│   └── compose/                 # Docker Compose 配置
│       ├── local/               # 本地開發環境
│       │   ├── docker-compose.yml        # Windows 配置
│       │   ├── docker-compose.linux.yml  # Linux/WSL 配置
│       │   └── README.md        # 配置說明
│       └── prod/                # 生產環境配置
│
├── check-env.sh                 # Linux/WSL 環境檢查腳本
├── check-env.ps1                # Windows 環境檢查腳本
├── start-dev.sh                 # Linux/WSL 啟動腳本
├── start-dev.ps1                # Windows 啟動腳本
├── stop-dev.sh                  # Linux/WSL 停止腳本
├── stop-dev.ps1                 # Windows 停止腳本
└── README.md                    # 本文檔
```

## 🔧 開發環境配置

### Docker Compose 配置

本專案針對不同平台提供了兩個 Docker Compose 配置：

- **docker-compose.yml**：Windows 環境（資料存放於 `D:/ems/`）
- **docker-compose.linux.yml**：Linux/WSL 環境（資料存放於 `/home/ems/`）

詳細說明請參考：[compose/local/README.md](cloud-ems-backend/compose/local/README.md)

### 首次啟動準備

#### Linux/WSL 環境

需要建立資料目錄：

```bash
sudo mkdir -p /home/ems/postgresql/data /home/ems/redis/data /home/ems/rabbitmq/data
sudo chown -R $USER:$USER /home/ems
```

#### Windows 環境

確保 `D:/ems/` 目錄存在，Docker 會自動建立子目錄。

## 📝 日誌檔案

開發環境運行時的日誌存放於 `.logs/` 目錄：

- `infrastructure.log` - 基礎設施啟動日誌
- `ems-api.log` - 後端 API 日誌
- `frontend.log` - 前端開發服務器日誌

## 🐛 常見問題

### 1. 容器名稱衝突

**錯誤**：`The container name "/ems-db" is already in use`

**解決方法**：

```bash
docker stop ems-db redis-master rabbitmq
docker rm ems-db redis-master rabbitmq
```

### 2. 端口被佔用

**錯誤**：`port is already allocated`

**解決方法**：檢查並停止佔用端口的程序，或修改 Docker Compose 配置中的端口映射。

### 3. PostgreSQL 啟動超時

**解決方法**：

1. 檢查資料目錄權限
2. 查看 `.logs/infrastructure.log` 日誌
3. 確保有足夠的磁碟空間

### 4. 前端依賴安裝失敗

**解決方法**：

```bash
cd cloud-ems-frontend
rm -rf node_modules package-lock.json
npm install
```

## 🤝 開發規範

### Git 分支策略

- `master` - 主分支，穩定版本
- `feature/*` - 功能開發分支
- `bugfix/*` - 錯誤修復分支

### Commit 訊息規範

使用 Conventional Commits 格式：

```
<type>: <subject>

<body>
```

類型（type）：

- `feat`: 新功能
- `fix`: 錯誤修復
- `docs`: 文檔更新
- `style`: 程式碼格式調整
- `refactor`: 重構
- `test`: 測試相關
- `chore`: 建置/工具相關

## 📄 授權

本專案為內部專案，版權所有。

## 👥 團隊

xxxx 開發團隊

---
