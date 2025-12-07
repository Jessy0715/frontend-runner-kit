#!/bin/bash

# Cloud EMS 開發環境停止腳本
# 適用於 Linux/macOS

# 顏色定義
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 專案根目錄
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$PROJECT_ROOT/cloud-ems-backend"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   Cloud EMS 開發環境停止${NC}"
echo -e "${BLUE}========================================${NC}"

# 停止前端服務 (Node.js / Vite)
echo -e "\n${YELLOW}[1/3] 停止前端開發服務器...${NC}"
FRONTEND_PIDS=$(ps aux | grep "vite.*cloud-ems-frontend" | grep -v grep | awk '{print $2}')
if [ -n "$FRONTEND_PIDS" ]; then
    echo "$FRONTEND_PIDS" | while read -r pid; do
        echo -e "${BLUE}  → 終止前端程序 (PID: $pid)${NC}"
        kill "$pid" 2>/dev/null || true
    done
    echo -e "${GREEN}  ✓ 前端服務已停止${NC}"
else
    echo -e "${YELLOW}  ℹ 未發現運行中的前端服務${NC}"
fi

# 停止後端服務 (Spring Boot / Gradle)
echo -e "\n${YELLOW}[2/3] 停止後端 API 服務...${NC}"
BACKEND_PIDS=$(ps aux | grep "ems-api.*bootRun" | grep -v grep | awk '{print $2}')
if [ -n "$BACKEND_PIDS" ]; then
    echo "$BACKEND_PIDS" | while read -r pid; do
        echo -e "${BLUE}  → 終止後端程序 (PID: $pid)${NC}"
        kill "$pid" 2>/dev/null || true
    done
    # 等待程序完全終止
    sleep 2
    # 強制終止仍在運行的 Java 程序
    JAVA_PIDS=$(ps aux | grep "java.*ems-api" | grep -v grep | awk '{print $2}')
    if [ -n "$JAVA_PIDS" ]; then
        echo "$JAVA_PIDS" | while read -r pid; do
            echo -e "${BLUE}  → 強制終止 Java 程序 (PID: $pid)${NC}"
            kill -9 "$pid" 2>/dev/null || true
        done
    fi
    echo -e "${GREEN}  ✓ 後端服務已停止${NC}"
else
    echo -e "${YELLOW}  ℹ 未發現運行中的後端服務${NC}"
fi

# 停止基礎設施服務 (PostgreSQL + Redis + RabbitMQ)
echo -e "\n${YELLOW}[3/3] 停止基礎設施服務...${NC}"
if [ -d "$BACKEND_DIR/compose/local" ]; then
    cd "$BACKEND_DIR/compose/local"
    docker-compose -f docker-compose.linux.yml down > /dev/null 2>&1
    echo -e "${GREEN}  ✓ 基礎設施服務已停止${NC}"
fi

# 清理 PID 檔案
PID_FILE="$PROJECT_ROOT/.dev-pids"
if [ -f "$PID_FILE" ]; then
    rm -f "$PID_FILE"
fi

echo -e "\n${BLUE}========================================${NC}"
echo -e "${GREEN}✓ 所有開發服務已停止${NC}"
echo -e "${BLUE}========================================${NC}"
