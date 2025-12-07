#!/bin/bash

# Cloud EMS 開發環境檢查腳本
# 適用於 Linux/macOS

# 顏色定義
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 版本需求
REQUIRED_NODE_VERSION="22.21.0"
REQUIRED_JAVA_VERSION="25"
MIN_DOCKER_VERSION="20.10.0"

# 檢查結果
CHECKS_PASSED=0
CHECKS_FAILED=0

# 函數：檢查包管理器
detect_package_manager() {
    if command -v apt-get &> /dev/null; then
        echo "apt-get"
    elif command -v yum &> /dev/null; then
        echo "yum"
    elif command -v brew &> /dev/null; then
        echo "brew"
    elif command -v pacman &> /dev/null; then
        echo "pacman"
    else
        echo "none"
    fi
}

# 函數：檢查並安裝 SDKMAN
install_sdkman() {
    if command -v sdk &> /dev/null; then
        return 0
    fi

    echo -e "\n${YELLOW}正在檢查 SDKMAN...${NC}"
    read -p "是否要安裝 SDKMAN? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}正在安裝 SDKMAN...${NC}"
        curl -s "https://get.sdkman.io" | bash
        source "$HOME/.sdkman/bin/sdkman-init.sh"
        if command -v sdk &> /dev/null; then
            echo -e "${GREEN}✓ SDKMAN 安裝完成${NC}"
            return 0
        else
            echo -e "${RED}✗ SDKMAN 安裝失敗${NC}"
            return 1
        fi
    fi
    return 1
}

# 函數：檢查並安裝 nvm
install_nvm() {
    if command -v nvm &> /dev/null; then
        return 0
    fi

    echo -e "\n${YELLOW}正在檢查 nvm...${NC}"
    read -p "是否要安裝 nvm? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}正在安裝 nvm...${NC}"
        curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
        export NVM_DIR="$HOME/.nvm"
        [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
        [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
        if command -v nvm &> /dev/null; then
            echo -e "${GREEN}✓ nvm 安裝完成${NC}"
            return 0
        else
            echo -e "${RED}✗ nvm 安裝失敗${NC}"
            return 1
        fi
    fi
    return 1
}

# 函數：自動安裝工具
auto_install_tool() {
    local tool_name=$1
    local install_command=$2

    echo -e "${YELLOW}正在安裝 $tool_name...${NC}"
    if eval "$install_command"; then
        echo -e "${GREEN}✓ $tool_name 安裝完成${NC}"
        return 0
    else
        echo -e "${RED}✗ $tool_name 安裝失敗${NC}"
        return 1
    fi
}

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   Cloud EMS 開發環境檢查${NC}"
echo -e "${BLUE}========================================${NC}"

# 函數：比較版本號
version_ge() {
    [ "$(printf '%s\n' "$1" "$2" | sort -V | head -n1)" = "$2" ]
}

# 檢查 Docker
echo -e "\n${YELLOW}[1/5] 檢查 Docker...${NC}"
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version | grep -oP '\d+\.\d+\.\d+' | head -1)
    if version_ge "$DOCKER_VERSION" "$MIN_DOCKER_VERSION"; then
        echo -e "${GREEN}  ✓ Docker 已安裝 (版本: $DOCKER_VERSION)${NC}"
        ((CHECKS_PASSED++))
    else
        echo -e "${RED}  ✗ Docker 版本過舊 (當前: $DOCKER_VERSION, 需要: >= $MIN_DOCKER_VERSION)${NC}"
        echo -e "${YELLOW}    建議更新到最新版本${NC}"

        read -p "是否要自動安裝最新版本的 Docker? (y/n): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            PKG_MANAGER=$(detect_package_manager)
            case $PKG_MANAGER in
                apt-get)
                    auto_install_tool "Docker" "sudo apt-get update && sudo apt-get install -y docker.io"
                    ;;
                yum)
                    auto_install_tool "Docker" "sudo yum install -y docker"
                    ;;
                brew)
                    auto_install_tool "Docker" "brew install docker"
                    ;;
                *)
                    echo -e "${RED}無法自動安裝，請手動安裝 Docker${NC}"
                    echo -e "${YELLOW}    安裝指引: https://docs.docker.com/engine/install/${NC}"
                    ((CHECKS_FAILED++))
                    continue
                    ;;
            esac
            ((CHECKS_PASSED++))
        else
            ((CHECKS_FAILED++))
        fi
    fi
else
    echo -e "${RED}  ✗ Docker 未安裝${NC}"
    echo -e "${YELLOW}    建議使用包管理器安裝${NC}"

    read -p "是否要自動安裝 Docker? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        PKG_MANAGER=$(detect_package_manager)
        case $PKG_MANAGER in
            apt-get)
                auto_install_tool "Docker" "sudo apt-get update && sudo apt-get install -y docker.io"
                ;;
            yum)
                auto_install_tool "Docker" "sudo yum install -y docker"
                ;;
            brew)
                auto_install_tool "Docker" "brew install docker"
                ;;
            *)
                echo -e "${RED}無法自動安裝，請手動安裝 Docker${NC}"
                echo -e "${YELLOW}    安裝指引: https://docs.docker.com/engine/install/${NC}"
                ((CHECKS_FAILED++))
                continue
                ;;
        esac
        ((CHECKS_PASSED++))
    else
        ((CHECKS_FAILED++))
    fi
fi

# 檢查 Docker Compose
echo -e "\n${YELLOW}[2/5] 檢查 Docker Compose...${NC}"
if command -v docker-compose &> /dev/null || docker compose version &> /dev/null; then
    if command -v docker-compose &> /dev/null; then
        COMPOSE_VERSION=$(docker-compose --version | grep -oP '\d+\.\d+\.\d+' | head -1)
    else
        COMPOSE_VERSION=$(docker compose version --short)
    fi
    echo -e "${GREEN}  ✓ Docker Compose 已安裝 (版本: $COMPOSE_VERSION)${NC}"
    ((CHECKS_PASSED++))
else
    echo -e "${RED}  ✗ Docker Compose 未安裝${NC}"
    echo -e "${YELLOW}    Docker 通常包含 Compose，或需要手動安裝${NC}"

    read -p "Docker Compose 可能需要手動安裝，是否查看安裝指引? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo -e "\n安裝選項:${NC}"
        echo -e "${CYAN}  1. 重新安裝/更新 Docker${NC}"
        echo -e "${CYAN}  2. 手動安裝 Docker Compose: https://docs.docker.com/compose/install/${NC}"
    fi
    ((CHECKS_FAILED++))
fi

# 檢查 Java
echo -e "\n${YELLOW}[3/5] 檢查 Java...${NC}"
if command -v java &> /dev/null; then
    JAVA_VERSION=$(java -version 2>&1 | head -1 | grep -oP '\d+' | head -1)
    if [ "$JAVA_VERSION" -ge "$REQUIRED_JAVA_VERSION" ]; then
        JAVA_FULL_VERSION=$(java -version 2>&1 | head -1 | cut -d'"' -f2)
        echo -e "${GREEN}  ✓ Java 已安裝 (版本: $JAVA_FULL_VERSION)${NC}"
        ((CHECKS_PASSED++))
    else
        echo -e "${RED}  ✗ Java 版本過舊 (當前: $JAVA_VERSION, 需要: >= $REQUIRED_JAVA_VERSION)${NC}"

        read -p "是否要自動安裝 Java 25? (y/n): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            if install_sdkman; then
                source "$HOME/.sdkman/bin/sdkman-init.sh"
                auto_install_tool "Java 25" "sdk install java 25.0.1-tem"
                ((CHECKS_PASSED++))
            else
                ((CHECKS_FAILED++))
            fi
        else
            ((CHECKS_FAILED++))
        fi
    fi
else
    echo -e "${RED}  ✗ Java 未安裝${NC}"
    echo -e "${YELLOW}    建議使用 SDKMAN 安裝${NC}"

    read -p "是否要自動安裝 Java 25? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if install_sdkman; then
            source "$HOME/.sdkman/bin/sdkman-init.sh"
            auto_install_tool "Java 25" "sdk install java 25.0.1-tem"
            ((CHECKS_PASSED++))
        else
            ((CHECKS_FAILED++))
        fi
    else
        ((CHECKS_FAILED++))
    fi
fi

# 檢查 Node.js
echo -e "\n${YELLOW}[4/5] 檢查 Node.js...${NC}"
if command -v node &> /dev/null; then
    NODE_VERSION=$(node --version | grep -oP '\d+\.\d+\.\d+')
    if version_ge "$NODE_VERSION" "$REQUIRED_NODE_VERSION"; then
        echo -e "${GREEN}  ✓ Node.js 已安裝 (版本: $NODE_VERSION)${NC}"
        ((CHECKS_PASSED++))
    else
        echo -e "${RED}  ✗ Node.js 版本不符 (當前: $NODE_VERSION, 需要: >= $REQUIRED_NODE_VERSION)${NC}"

        read -p "是否要自動安裝 Node.js $REQUIRED_NODE_VERSION? (y/n): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            if install_nvm; then
                export NVM_DIR="$HOME/.nvm"
                [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
                auto_install_tool "Node.js $REQUIRED_NODE_VERSION" "nvm install $REQUIRED_NODE_VERSION && nvm use $REQUIRED_NODE_VERSION"
                ((CHECKS_PASSED++))
            else
                ((CHECKS_FAILED++))
            fi
        else
            ((CHECKS_FAILED++))
        fi
    fi
else
    echo -e "${RED}  ✗ Node.js 未安裝${NC}"
    echo -e "${YELLOW}    建議使用 nvm 安裝${NC}"

    read -p "是否要自動安裝 Node.js $REQUIRED_NODE_VERSION? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if install_nvm; then
            export NVM_DIR="$HOME/.nvm"
            [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
            auto_install_tool "Node.js $REQUIRED_NODE_VERSION" "nvm install $REQUIRED_NODE_VERSION && nvm use $REQUIRED_NODE_VERSION"
            ((CHECKS_PASSED++))
        else
            ((CHECKS_FAILED++))
        fi
    else
        ((CHECKS_FAILED++))
    fi
fi

# 檢查 npm
echo -e "\n${YELLOW}[5/5] 檢查 npm...${NC}"
if command -v npm &> /dev/null; then
    NPM_VERSION=$(npm --version)
    echo -e "${GREEN}  ✓ npm 已安裝 (版本: $NPM_VERSION)${NC}"
    ((CHECKS_PASSED++))
else
    echo -e "${RED}  ✗ npm 未安裝${NC}"
    echo -e "${YELLOW}    npm 通常隨 Node.js 一起安裝${NC}"

    read -p "npm 未檢測到，是否要重新安裝 Node.js? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if install_nvm; then
            export NVM_DIR="$HOME/.nvm"
            [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
            auto_install_tool "Node.js $REQUIRED_NODE_VERSION" "nvm install $REQUIRED_NODE_VERSION && nvm use $REQUIRED_NODE_VERSION"
            ((CHECKS_PASSED++))
        else
            ((CHECKS_FAILED++))
        fi
    else
        ((CHECKS_FAILED++))
    fi
fi

# 額外檢查：資料目錄
echo -e "\n${YELLOW}[額外] 檢查資料目錄...${NC}"
DATA_DIR="/home/ems"
if [ -d "$DATA_DIR" ]; then
    if [ -w "$DATA_DIR" ]; then
        echo -e "${GREEN}  ✓ 資料目錄存在且可寫入 ($DATA_DIR)${NC}"
    else
        echo -e "${YELLOW}  ⚠ 資料目錄存在但無寫入權限 ($DATA_DIR)${NC}"
        echo -e "${YELLOW}    執行: sudo chown -R \$USER:\$USER $DATA_DIR${NC}"
    fi
else
    echo -e "${YELLOW}  ⚠ 資料目錄不存在 ($DATA_DIR)${NC}"
    echo -e "${YELLOW}    Docker 會在首次啟動時自動建立${NC}"

    read -p "是否要建立資料目錄? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if sudo mkdir -p "$DATA_DIR/postgresql/data" "$DATA_DIR/redis/data" "$DATA_DIR/rabbitmq/data" 2>/dev/null; then
            if sudo chown -R "$USER:$USER" "$DATA_DIR" 2>/dev/null; then
                echo -e "${GREEN}  ✓ 資料目錄已建立 ($DATA_DIR)${NC}"
            else
                echo -e "${YELLOW}  ⚠ 資料目錄已建立，但無法設定權限${NC}"
            fi
        else
            echo -e "${RED}  ✗ 建立資料目錄失敗${NC}"
            echo -e "${YELLOW}    請使用 sudo 或以 root 權限執行${NC}"
        fi
    fi
fi

# 總結
echo -e "\n${BLUE}========================================${NC}"
echo -e "${BLUE}   檢查結果總結${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}  通過: $CHECKS_PASSED${NC}"
echo -e "${RED}  失敗: $CHECKS_FAILED${NC}"

if [ $CHECKS_FAILED -eq 0 ]; then
    echo -e "\n${GREEN}✓ 所有檢查通過！您可以開始使用開發環境。${NC}"
    echo -e "${BLUE}執行 ./start-dev.sh 啟動開發環境${NC}"
    exit 0
else
    echo -e "\n${YELLOW}⚠ 有 $CHECKS_FAILED 項檢查未通過${NC}"

    # 檢查是否有自動安裝嘗試
    if [ $CHECKS_PASSED -gt 0 ]; then
        echo -e "\n${CYAN}部分工具已嘗試自動安裝。${NC}"
        echo -e "${CYAN}如果剛才進行了安裝，請重新執行此腳本以驗證。${NC}"
        echo -e "\n${BLUE}重新執行腳本: ./check-env.sh${NC}"
    else
        echo -e "${YELLOW}您可以：${NC}"
        echo -e "${WHITE}  1. 重新執行此腳本並選擇自動安裝${NC}"
        echo -e "${WHITE}  2. 手動安裝缺少的工具${NC}"
    fi
    exit 1
fi
