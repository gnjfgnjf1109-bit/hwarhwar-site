#!/usr/bin/env bash
# hwarhwar-site → GitHub Pages 배포 스크립트
# 사용: bash repos/hwarhwar-site/deploy.sh
# 전제: 연결된 GitHub 계정(@gnjfgnjf1109-bit)에 저장소 생성(Administration) 권한이 있어야 합니다.
set -euo pipefail

OWNER="gnjfgnjf1109-bit"
REPO="hwarhwar-site"
SLUG="${OWNER}/${REPO}"
SRC="/workspace/downloads/hwarhwar_landing_v2.html"
WORK="/workspace/repos/${REPO}"

say() { printf '\n=== %s\n' "$*"; }

say "0) 원본 확인"
test -f "$SRC" || { echo "원본 없음: $SRC"; exit 1; }
mkdir -p "$WORK"
cp "$SRC" "$WORK/index.html"

say "1) 저장소 확인/생성"
if gh api "repos/${SLUG}" >/dev/null 2>&1; then
  echo "이미 존재: ${SLUG}"
else
  echo "생성 시도..."
  gh repo create "$REPO" --public --description "훨훨 · 박성혜 | 입지가 자산의 격을 바꿉니다" || {
    echo "!! 저장소 생성 실패 — GitHub App 권한(Administration: Read and write) 확인 필요"
    exit 2
  }
fi

say "2) 커밋 & 푸시 (main)"
cd "$WORK"
if [ ! -d .git ]; then
  git init -q -b main
  git remote add origin "https://github.com/${SLUG}.git" 2>/dev/null || true
fi
git add -A
git -c user.name="박성혜" -c user.email="gnjfgnjf1109-bit@users.noreply.github.com" \
    commit -m "훨훨 · 박성혜 브랜드 사이트 배포" 2>/dev/null || echo "변경 없음(이미 커밋됨)"
git push -u origin main || { echo "!! 푸시 실패 — Contents: Read and write 권한 확인 필요"; exit 3; }

say "3) GitHub Pages 활성화 (main / 루트)"
gh api -X POST "repos/${SLUG}/pages" -f "source[branch]=main" -f "source[path]=/" 2>&1 | head -20 || \
  gh api -X POST "repos/${SLUG}/pages" -f "build_type=legacy" 2>&1 | head -20 || true

say "4) 빌드 대기 후 접속 확인"
URL="https://${OWNER}.github.io/${REPO}/"
for i in $(seq 1 20); do
  code=$(curl -s -o /dev/null -w '%{http_code}' "$URL" || true)
  echo "  [$i] ${URL} → HTTP ${code}"
  [ "$code" = "200" ] && break
  sleep 15
done
gh api "repos/${SLUG}/pages" --jq '{status,build_type,html_url}' 2>&1 || true
