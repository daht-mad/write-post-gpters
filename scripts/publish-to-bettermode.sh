#!/bin/bash
set -e

# publish-to-bettermode.sh
# AI_CASE_STUDY.md를 Bettermode에 자동 게시하는 스크립트

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BETTERMODE_SDK_DIR="$HOME/Documents/DEV/_skills/bettermode-sdk"

# 색상 코드
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo "🚀 Bettermode 자동 게시 시작"
echo ""

# 1. AI_CASE_STUDY.md 파일 확인
if [ ! -f "AI_CASE_STUDY.md" ]; then
    echo -e "${RED}❌ AI_CASE_STUDY.md 파일을 찾을 수 없습니다.${NC}"
    echo "먼저 write-post-gpters로 사례글을 작성해주세요."
    exit 1
fi

echo -e "${GREEN}✅ AI_CASE_STUDY.md 발견${NC}"

# 2. bettermode-sdk 확인
if [ ! -d "$BETTERMODE_SDK_DIR" ]; then
    echo -e "${RED}❌ bettermode-sdk 스킬이 설치되지 않았습니다.${NC}"
    echo "위치: $BETTERMODE_SDK_DIR"
    exit 1
fi

echo -e "${GREEN}✅ bettermode-sdk 확인 완료${NC}"

# 3. 환경변수 로드 (write-post-gpters/.env 우선, bettermode-sdk/.env fallback)
if [ -f "$SKILL_DIR/.env" ]; then
    source "$SKILL_DIR/.env"
elif [ -f "$BETTERMODE_SDK_DIR/.env" ]; then
    source "$BETTERMODE_SDK_DIR/.env"
fi

# 환경변수 확인
if [ -z "$BETTERMODE_CLIENT_ID" ] || [ -z "$BETTERMODE_CLIENT_SECRET" ]; then
    echo -e "${RED}❌ Bettermode 환경변수가 설정되지 않았습니다.${NC}"
    echo "필요한 변수: BETTERMODE_CLIENT_ID, BETTERMODE_CLIENT_SECRET"
    echo "설정 방법: $SKILL_DIR/.env 파일에 추가"
    exit 1
fi

echo -e "${GREEN}✅ 환경변수 확인 완료${NC}"
echo ""

# 4. 게시판 선택
echo "📋 어떤 게시판에 올릴까요?"
echo "1. 사례게시글 (메인 게시판 - 추천)"
echo "2. 작성중 (임시 저장용)"
echo "3. 직접 spaceId 입력"
read -p "선택 (1/2/3): " board_choice

case $board_choice in
    1)
        # TODO: 실제 사례게시글 spaceId로 업데이트 필요
        SPACE_ID="사례게시글_SPACE_ID"
        SPACE_NAME="사례게시글"
        echo -e "${YELLOW}⚠️  사례게시글 spaceId가 아직 설정되지 않았습니다.${NC}"
        echo "일단 '작성중' 게시판을 사용하시거나, 직접 spaceId를 입력해주세요."
        read -p "계속 진행할까요? (y/n): " continue_choice
        if [ "$continue_choice" != "y" ]; then
            exit 0
        fi
        ;;
    2)
        SPACE_ID="DpzZo3dmHTGH"  # 작성중 (config.json 확인됨)
        SPACE_NAME="작성중"
        ;;
    3)
        read -p "spaceId 입력: " SPACE_ID
        SPACE_NAME="직접입력"
        ;;
    *)
        echo -e "${RED}❌ 잘못된 선택입니다.${NC}"
        exit 1
        ;;
esac

echo -e "${GREEN}✅ 게시판: $SPACE_NAME${NC}"
echo ""

# 5. 작성자 확인 (기본: 송다혜)
echo "👤 작성자 확인 중..."
AUTHOR_RESULT=$(cd "$BETTERMODE_SDK_DIR" && \
    BETTERMODE_CLIENT_ID="$BETTERMODE_CLIENT_ID" \
    BETTERMODE_CLIENT_SECRET="$BETTERMODE_CLIENT_SECRET" \
    bun run scripts/lookup-member.ts --name "다혜" 2>&1)

if echo "$AUTHOR_RESULT" | grep -q "bettermodeUserId"; then
    OWNER_ID=$(echo "$AUTHOR_RESULT" | grep "bettermodeUserId" | sed 's/.*: "\(.*\)".*/\1/')
    echo -e "${GREEN}✅ 작성자: 송다혜 ($OWNER_ID)${NC}"
else
    echo -e "${YELLOW}⚠️  작성자를 찾지 못했습니다. 기본 작성자로 진행합니다.${NC}"
    OWNER_ID=""
fi

echo ""

# 6. 제목 추출
TITLE=$(head -1 AI_CASE_STUDY.md | sed 's/^#*\s*//')
echo "📝 제목: $TITLE"
echo ""

# 7. Markdown → HTML 변환
echo "🔄 Markdown → HTML 변환 중..."
TMP_HTML="/tmp/bettermode-post-$(date +%s).html"

python3 "$SKILL_DIR/scripts/markdown-to-html.py" AI_CASE_STUDY.md "$TMP_HTML"

if [ ! -f "$TMP_HTML" ]; then
    echo -e "${RED}❌ HTML 변환 실패${NC}"
    exit 1
fi

echo -e "${GREEN}✅ HTML 변환 완료: $TMP_HTML${NC}"
echo ""

# 8. Bettermode 게시
echo "📤 Bettermode에 게시 중..."
echo ""

POST_TYPE_ID="KLxSodedLeDUiTj"  # 사례게시글

PUBLISH_CMD="cd $BETTERMODE_SDK_DIR && BETTERMODE_CLIENT_ID=\"$BETTERMODE_CLIENT_ID\" BETTERMODE_CLIENT_SECRET=\"$BETTERMODE_CLIENT_SECRET\" bun run scripts/create-post.ts --title \"$TITLE\" --content-file \"$TMP_HTML\" --spaceId \"$SPACE_ID\" --postTypeId \"$POST_TYPE_ID\" --publish true"

if [ -n "$OWNER_ID" ]; then
    PUBLISH_CMD="$PUBLISH_CMD --ownerId \"$OWNER_ID\""
fi

RESULT=$(eval $PUBLISH_CMD 2>&1)

echo "$RESULT"
echo ""

# 9. 결과 확인
if echo "$RESULT" | grep -q "success.*true"; then
    echo -e "${GREEN}✅ Bettermode 게시 완료! 🎉${NC}"
    
    # URL 추출 시도
    if echo "$RESULT" | grep -q "url"; then
        POST_URL=$(echo "$RESULT" | grep -o '"url":"[^"]*"' | sed 's/"url":"\(.*\)"/\1/')
        echo ""
        echo "📝 게시글 URL: $POST_URL"
    fi
else
    echo -e "${RED}❌ 게시 실패${NC}"
    echo "에러 내용:"
    echo "$RESULT"
    exit 1
fi

# 10. 임시 파일 정리
rm -f "$TMP_HTML"
echo ""
echo "✨ 완료!"
