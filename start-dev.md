# Cloud EMS 開發環境啟動腳本說明

此文件詳細說明了 `start-dev.sh` 腳本的內容，並從 **Why（為什麼需要）**、**What（內容是什麼）**、**How（如何實現）** 三個方面進行介紹。

---

## 1. 腳本概述

### Why
- 提供一鍵啟動 Cloud EMS 開發環境的能力，減少手動啟動多個服務的繁瑣操作。
- 確保後端、前端及基礎設施服務（如資料庫、緩存等）能正確啟動並協同工作。

### What
- 啟動以下服務：
  1. 後端基礎設施（PostgreSQL、Redis、RabbitMQ）。
  2. 後端 API 服務（Spring Boot）。
  3. 前端開發服務器（React + Vite）。
- 提供服務的訪問地址及相關日誌位置。
- 支援清理功能，確保退出時能正確停止所有服務。

### How
- 使用 Bash 腳本執行多個步驟，包含 Docker Compose、Spring Boot 和 Vite 的啟動邏輯。
- 使用 `trap` 註冊清理函數，確保腳本中斷時能正確釋放資源。

---

## 2. 腳本主要邏輯

### 步驟 1: 啟動後端基礎設施

#### Why
- 後端基礎設施（如 PostgreSQL、Redis、RabbitMQ）是應用程序運行的必要依賴。

#### What
- 使用 Docker Compose 啟動基礎設施服務。
- 檢查啟動是否成功，並將日誌輸出到 `.logs/infrastructure.log`。

#### How
- 切換到 `cloud-ems-backend/compose/local` 目錄。
- 執行 `docker-compose -f docker-compose.linux.yml up -d`。
- 使用 `$?` 判斷命令是否成功執行。

---

### 步驟 2: 等待資料庫服務就緒

#### Why
- 確保資料庫（PostgreSQL 和 Redis）在後端服務啟動前已準備就緒。

#### What
- 使用循環檢查 PostgreSQL 和 Redis 的連線狀態。
- 如果超時，輸出錯誤並退出腳本。

#### How
- 使用 `docker exec` 檢查 PostgreSQL 和 Redis 的健康狀態：
  - PostgreSQL: `pg_isready -U emsdbo`
  - Redis: `redis-cli ping`
- 使用 `sleep` 延遲檢查，最多重試 30 次。

---

### 步驟 3: 啟動後端 API 服務

#### Why
- 後端 API 是應用程序的核心邏輯層，負責處理業務邏輯和數據交互。

#### What
- 使用 Spring Boot 啟動後端 API 服務。
- 檢查服務是否成功啟動，並將日誌輸出到 `.logs/ems-api.log`。

#### How
- 切換到 `cloud-ems-backend` 目錄。
- 確保 `gradlew` 有執行權限，並執行以下命令：
  ```bash
  ./gradlew :ems-service:ems-api:bootRun -Dspring.profiles.active=dev
  ```
- 使用 `curl` 檢查 `http://localhost:8080/actuator/health` 的健康狀態。

---

### 步驟 4: 啟動前端開發服務器

#### Why
- 前端開發服務器提供用戶界面，並與後端 API 交互。

#### What
- 使用 Vite 啟動 React 前端開發服務器。
- 檢查服務是否成功啟動，並將日誌輸出到 `.logs/frontend.log`。

#### How
- 切換到 `cloud-ems-frontend` 目錄。
- 如果 `node_modules` 不存在，執行 `npm install` 安裝依賴。
- 執行以下命令啟動開發服務器：
  ```bash
  npm run dev
  ```
- 使用 `curl` 檢查 `http://localhost:3002` 的健康狀態。

---

### 步驟 5: 顯示服務資訊

#### Why
- 向用戶提供所有服務的訪問地址和相關資訊，方便開發和測試。

#### What
- 顯示以下內容：
  - 前端應用、後端 API、Swagger UI 的訪問地址。
  - 基礎設施服務（PostgreSQL、Redis）的連線信息。
  - 預設管理員帳號。
  - 日誌檔案位置。

#### How
- 使用 `echo` 輸出格式化的服務資訊。

---

### 清理邏輯

#### Why
- 確保腳本退出時能正確停止所有啟動的服務，避免資源佔用。

#### What
- 停止所有啟動的進程，並刪除 PID 文件。

#### How
- 使用 `trap` 註冊 `cleanup` 函數，監聽 `SIGINT` 和 `SIGTERM` 信號。
- 從 `.dev-pids` 文件中讀取進程 ID，並執行 `kill` 停止進程。

---

以上是 `start-dev.sh` 腳本的詳細說明，涵蓋了每個步驟的目的、內容和實現方式。