# Cloud EMS 開發環境停止腳本說明

此文件詳細說明了 `stop-dev.sh` 腳本的內容，並從 **Why（為什麼需要）**、**What（內容是什麼）**、**How（如何實現）** 三個方面進行介紹。

---

## 1. 腳本概述

### Why
- 提供一鍵停止 Cloud EMS 開發環境的能力，確保所有相關服務能正確關閉，釋放系統資源。
- 避免服務未正確停止導致的資源佔用或衝突問題。

### What
- 停止以下服務：
  1. 前端開發服務器（React + Vite）。
  2. 後端 API 服務（Spring Boot）。
  3. 後端基礎設施（PostgreSQL、Redis、RabbitMQ）。
- 清理相關的 PID 文件。

### How
- 使用 Bash 腳本執行多個步驟，包含進程檢測、信號發送和 Docker Compose 的停止邏輯。

---

## 2. 腳本主要邏輯

### 步驟 1: 停止前端開發服務器

#### Why
- 前端開發服務器（Vite）可能佔用系統端口或資源，需正確停止以釋放資源。

#### What
- 檢測並停止所有與 Vite 相關的進程。
- 如果未發現運行中的服務，輸出提示信息。

#### How
- 使用 `ps aux | grep` 檢測包含 `vite.*cloud-ems-frontend` 的進程。
- 使用 `kill` 發送信號終止進程。
- 使用 `awk` 提取進程 ID，並逐一處理。

---

### 步驟 2: 停止後端 API 服務

#### Why
- 後端 API 服務（Spring Boot）可能佔用系統端口或資源，需正確停止以釋放資源。

#### What
- 檢測並停止所有與 `ems-api` 相關的進程。
- 如果未發現運行中的服務，輸出提示信息。
- 強制終止未完全停止的 Java 進程。

#### How
- 使用 `ps aux | grep` 檢測包含 `ems-api.*bootRun` 的進程。
- 使用 `kill` 發送信號終止進程。
- 使用 `kill -9` 強制終止未完全停止的 Java 進程。

---

### 步驟 3: 停止基礎設施服務

#### Why
- 基礎設施服務（如 PostgreSQL、Redis、RabbitMQ）可能佔用系統資源，需正確停止以釋放資源。

#### What
- 使用 Docker Compose 停止所有基礎設施服務。
- 如果未發現相關服務，輸出提示信息。

#### How
- 切換到 `cloud-ems-backend/compose/local` 目錄。
- 執行以下命令停止服務：
  ```bash
  docker-compose -f docker-compose.linux.yml down
  ```

---

### 清理邏輯

#### Why
- 確保停止腳本執行後，相關的 PID 文件被正確清理，避免影響後續操作。

#### What
- 刪除 `.dev-pids` 文件。

#### How
- 使用 `[ -f ]` 檢查 PID 文件是否存在。
- 使用 `rm -f` 刪除文件。

---

## 3. 腳本結尾

### Why
- 向用戶確認所有服務已成功停止，並提供清晰的結束信息。

### What
- 輸出格式化的結束信息，確認所有服務已停止。

### How
- 使用 `echo` 輸出結束信息，包含顏色化提示。

---

以上是 `stop-dev.sh` 腳本的詳細說明，涵蓋了每個步驟的目的、內容和實現方式。