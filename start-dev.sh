#!/bin/bash

# Cloud EMS 全端開發環境一鍵啟動腳本
# 適用於 Linux/macOS

set -e  # 遇到錯誤立即退出

# 顏色定義
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 專案根目錄
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$PROJECT_ROOT/cloud-ems-backend"
FRONTEND_DIR="$PROJECT_ROOT/cloud-ems-frontend"

# Log 目錄
LOG_DIR="$PROJECT_ROOT/.logs"
mkdir -p "$LOG_DIR"

# PID 檔案
PID_FILE="$PROJECT_ROOT/.dev-pids"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   Cloud EMS 開發環境啟動${NC}"
echo -e "${BLUE}========================================${NC}"

# 清理函數
cleanup() {
    echo -e "\n${YELLOW}正在清理並退出...${NC}"
    if [ -f "$PID_FILE" ]; then
        while IFS= read -r pid; do
            if ps -p "$pid" > /dev/null 2>&1; then
                echo -e "${YELLOW}終止程序 PID: $pid${NC}"
                kill "$pid" 2>/dev/null || true
            fi
        done < "$PID_FILE"
        rm -f "$PID_FILE"
    fi
    exit 0
}

# 註冊清理函數
trap cleanup SIGINT SIGTERM

# 步驟 1: 啟動後端基礎設施
echo -e "\n${GREEN}[1/5] 啟動後端基礎設施 (PostgreSQL + Redis + RabbitMQ)${NC}"

cd "$BACKEND_DIR/compose/local"
echo -e "${BLUE}  → 啟動統一基礎設施服務...${NC}"
docker-compose -f docker-compose.linux.yml up -d > "$LOG_DIR/infrastructure.log" 2>&1
if [ $? -eq 0 ]; then
    echo -e "${GREEN}  ✓ 基礎設施服務啟動成功${NC}"
else
    echo -e "${RED}  ✗ 基礎設施服務啟動失敗，請檢查 $LOG_DIR/infrastructure.log${NC}"
    exit 1
fi

# 步驟 2: 等待資料庫就緒
echo -e "\n${GREEN}[2/5] 等待資料庫服務就緒...${NC}"
echo -e "${BLUE}  → 檢查 PostgreSQL 連線...${NC}"
for i in {1..30}; do
    if docker exec ems-db pg_isready -U emsdbo > /dev/null 2>&1; then
        echo -e "${GREEN}  ✓ PostgreSQL 已就緒${NC}"
        break
    fi
    if [ $i -eq 30 ]; then
        echo -e "${RED}  ✗ PostgreSQL 啟動超時${NC}"
        exit 1
    fi
    sleep 1
done

echo -e "${BLUE}  → 檢查 Redis 連線...${NC}"
for i in {1..30}; do
    if docker exec redis-master redis-cli ping > /dev/null 2>&1; then
        echo -e "${GREEN}  ✓ Redis 已就緒${NC}"
        break
    fi
    if [ $i -eq 30 ]; then
        echo -e "${RED}  ✗ Redis 啟動超時${NC}"
        exit 1
    fi
    sleep 1
done

# 步驟 3: 啟動後端 API 服務
echo -e "\n${GREEN}[3/5] 啟動後端 API 服務 (Spring Boot)${NC}"

cd "$BACKEND_DIR"

# 確保 gradlew 有執行權限
chmod +x ./gradlew

# 檢查 SDKman 是否存在
if [ -f "$HOME/.sdkman/bin/sdkman-init.sh" ]; then
    echo -e "${BLUE}  → 載入 SDKman 環境...${NC}"
    source "$HOME/.sdkman/bin/sdkman-init.sh"
fi

echo -e "${BLUE}  → 啟動 ems-api (port 8080)...${NC}"
echo -e "${YELLOW}  (此過程需要 30-60 秒，請耐心等待)${NC}"

# 在背景啟動 Spring Boot，將輸出導向 log 檔案
nohup ./gradlew :ems-service:ems-api:bootRun -Dspring.profiles.active=dev \
    > "$LOG_DIR/ems-api.log" 2>&1 &

BACKEND_PID=$!
echo "$BACKEND_PID" >> "$PID_FILE"

# 等待 Spring Boot 啟動
echo -e "${BLUE}  → 等待 Spring Boot 啟動...${NC}"
for i in {1..60}; do
    if curl -s http://localhost:8080/actuator/health > /dev/null 2>&1; then
        echo -e "${GREEN}  ✓ ems-api 已成功啟動 (PID: $BACKEND_PID)${NC}"
        break
    fi
    if [ $i -eq 60 ]; then
        echo -e "${RED}  ✗ ems-api 啟動超時或失敗${NC}"
        echo -e "${YELLOW}  請檢查 $LOG_DIR/ems-api.log${NC}"
        cleanup
    fi
    echo -ne "${BLUE}  [$i/60] 啟動中...\r${NC}"
    sleep 2
done

# 步驟 4: 啟動前端開發服務器
echo -e "\n${GREEN}[4/5] 啟動前端開發服務器 (React + Vite)${NC}"

cd "$FRONTEND_DIR"

# 檢查 node_modules 是否存在
if [ ! -d "node_modules" ]; then
    echo -e "${YELLOW}  → 首次執行，安裝前端依賴...${NC}"
    npm install
fi

echo -e "${BLUE}  → 啟動前端開發服務器 (port 3002)...${NC}"

# 在背景啟動前端開發服務器
nohup npm run dev > "$LOG_DIR/frontend.log" 2>&1 &

FRONTEND_PID=$!
echo "$FRONTEND_PID" >> "$PID_FILE"

# 等待前端服務器啟動
echo -e "${BLUE}  → 等待 Vite 開發服務器啟動...${NC}"
for i in {1..30}; do
    if curl -s http://localhost:3002 > /dev/null 2>&1; then
        echo -e "${GREEN}  ✓ 前端開發服務器已啟動 (PID: $FRONTEND_PID)${NC}"
        break
    fi
    if [ $i -eq 30 ]; then
        echo -e "${RED}  ✗ 前端開發服務器啟動超時或失敗${NC}"
        echo -e "${YELLOW}  請檢查 $LOG_DIR/frontend.log${NC}"
        cleanup
    fi
    echo -ne "${BLUE}  [$i/30] 啟動中...\r${NC}"
    sleep 2
done

# 步驟 5: 顯示服務資訊
echo -e "\n${GREEN}[5/5] 全端開發環境啟動完成！${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}✓ 所有服務已成功啟動${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo -e "${YELLOW}服務訪問地址：${NC}"
echo -e "  ${GREEN}前端應用${NC}:     http://localhost:3002"
echo -e "  ${GREEN}後端 API${NC}:     http://localhost:8080"
echo -e "  ${GREEN}Swagger UI${NC}:   http://localhost:8080/swagger-ui/index.html"
echo -e "  ${GREEN}健康檢查${NC}:     http://localhost:8080/actuator/health"
echo ""
echo -e "${YELLOW}基礎設施服務：${NC}"
echo -e "  ${GREEN}PostgreSQL${NC}:   localhost:5432 (用戶: emsdbo)"
echo -e "  ${GREEN}Redis${NC}:        localhost:6379"
echo ""
echo -e "${YELLOW}預設管理員帳號：${NC}"
echo -e "  ${GREEN}帳號${NC}: BWEMS"
echo -e "  ${GREEN}Email${NC}: bwems@billionwatts.com"
echo ""
echo -e "${YELLOW}日誌檔案位置：${NC}"
echo -e "  $LOG_DIR/"
echo ""
echo -e "${YELLOW}按 Ctrl+C 停止所有服務${NC}"
echo -e "${BLUE}========================================${NC}"

# 保持腳本運行，以便 Ctrl+C 可以觸發清理
while true; do
    sleep 1
done
