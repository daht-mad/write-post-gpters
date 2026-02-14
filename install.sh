#!/bin/bash
set -e

# write-post-gpters 원클릭 설치 스크립트
# 사용법: curl -fsSL https://raw.githubusercontent.com/daht-mad/write-post-gpters/main/install.sh | bash

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

SKILLS_DIR="$HOME/Documents/DEV/_skills"
CLAUDE_SKILLS_DIR="$HOME/.claude/skills"

echo ""
echo -e "${BLUE}🚀 write-post-gpters 설치를 시작합니다${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ─── 사전 요구사항 체크 ───

echo "📋 사전 요구사항 확인 중..."
echo ""

# Python3
if command -v python3 &>/dev/null; then
    echo -e "  ${GREEN}✅ Python3${NC}"
else
    echo -e "  ${RED}❌ Python3가 필요합니다. 먼저 설치해주세요.${NC}"
    exit 1
fi

# Bun
if command -v bun &>/dev/null; then
    echo -e "  ${GREEN}✅ Bun${NC}"
else
    echo -e "  ${YELLOW}⚠️  Bun이 없습니다. 설치할까요? (bettermode-sdk 실행에 필요)${NC}"
    read -p "  설치하기 (y/n): " install_bun </dev/tty
    if [ "$install_bun" = "y" ]; then
        curl -fsSL https://bun.sh/install | bash
        export BUN_INSTALL="$HOME/.bun"
        export PATH="$BUN_INSTALL/bin:$PATH"
        echo -e "  ${GREEN}✅ Bun 설치 완료${NC}"
    else
        echo -e "  ${RED}❌ Bun 없이는 Bettermode 자동 게시가 불가합니다.${NC}"
        exit 1
    fi
fi

# Git
if command -v git &>/dev/null; then
    echo -e "  ${GREEN}✅ Git${NC}"
else
    echo -e "  ${RED}❌ Git이 필요합니다. 먼저 설치해주세요.${NC}"
    exit 1
fi

echo ""

# ─── 디렉토리 준비 ───

mkdir -p "$SKILLS_DIR"
mkdir -p "$CLAUDE_SKILLS_DIR"

# ─── Step 1: write-post-gpters 설치 ───

echo "📦 Step 1/3: write-post-gpters 스킬 설치"

if [ -d "$SKILLS_DIR/write-post-gpters" ]; then
    echo -e "  ${YELLOW}이미 설치되어 있습니다. 업데이트할까요? (y/n)${NC}"
    read -p "  선택: " update_choice </dev/tty
    if [ "$update_choice" = "y" ]; then
        cd "$SKILLS_DIR/write-post-gpters"
        git pull origin main 2>/dev/null || git pull origin master 2>/dev/null || true
        echo -e "  ${GREEN}✅ 업데이트 완료${NC}"
    else
        echo -e "  ${GREEN}✅ 기존 설치 유지${NC}"
    fi
else
    cd "$SKILLS_DIR"
    git clone https://github.com/daht-mad/write-post-gpters.git
    echo -e "  ${GREEN}✅ 클론 완료${NC}"
fi

# 심볼릭 링크
ln -sf "$SKILLS_DIR/write-post-gpters" "$CLAUDE_SKILLS_DIR/write-post-gpters"
echo -e "  ${GREEN}✅ 심볼릭 링크 생성${NC}"
echo ""

# ─── Step 2: bettermode-sdk 설치 ───

echo "📦 Step 2/3: bettermode-sdk 의존성 설치"

if [ -d "$SKILLS_DIR/bettermode-sdk" ]; then
    echo -e "  ${GREEN}✅ bettermode-sdk 이미 설치됨${NC}"
else
    cd "$SKILLS_DIR"
    git clone https://github.com/daht-mad/bettermode-sdk.git
    ln -sf "$SKILLS_DIR/bettermode-sdk" "$CLAUDE_SKILLS_DIR/bettermode-sdk"
    echo -e "  ${GREEN}✅ bettermode-sdk 설치 완료${NC}"
fi

# 환경변수 체크 (write-post-gpters/.env)
if [ -f "$SKILLS_DIR/write-post-gpters/.env" ]; then
    if grep -q "BETTERMODE_CLIENT_ID=." "$SKILLS_DIR/write-post-gpters/.env" 2>/dev/null; then
        echo -e "  ${GREEN}✅ 환경변수 설정됨${NC}"
    else
        echo -e "  ${YELLOW}⚠️  .env 파일에 값이 비어있습니다${NC}"
        NEED_ENV=true
    fi
else
    NEED_ENV=true
fi

echo ""

# ─── Step 3: 환경변수 설정 ───

echo "🔑 Step 3/3: 환경변수 설정"

if [ "$NEED_ENV" = true ]; then
    echo ""
    echo -e "  ${YELLOW}Bettermode 크레덴셜을 입력해주세요.${NC}"
    echo -e "  ${YELLOW}(팀 관리자에게 문의하세요)${NC}"
    echo ""

    read -p "  BETTERMODE_CLIENT_ID: " bm_client_id </dev/tty
    read -p "  BETTERMODE_CLIENT_SECRET: " bm_client_secret </dev/tty

    cat > "$SKILLS_DIR/write-post-gpters/.env" << ENVEOF
BETTERMODE_CLIENT_ID=$bm_client_id
BETTERMODE_CLIENT_SECRET=$bm_client_secret
ENVEOF

    echo -e "  ${GREEN}✅ 환경변수 저장 완료${NC}"
else
    echo -e "  ${GREEN}✅ 환경변수 이미 설정됨${NC}"
fi

echo ""

# ─── 설치 완료 ───

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo -e "${GREEN}🎉 설치가 완료되었습니다!${NC}"
echo ""
echo "📝 사용 방법:"
echo "   Claude Code에서 /write-post-gpters 입력"
echo ""
echo "📂 설치 위치:"
echo "   스킬: $SKILLS_DIR/write-post-gpters/"
echo "   의존성: $SKILLS_DIR/bettermode-sdk/"
echo "   링크: $CLAUDE_SKILLS_DIR/write-post-gpters/"
echo ""
echo "⚠️  Claude Code를 재시작해야 스킬이 인식됩니다."
echo ""
