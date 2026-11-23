#!/bin/bash
# install.sh가 설치한 도우미와 Chrome 등록 정보를 지운다.
# Chrome에 로드한 확장과 손쉬운 사용 목록의 항목은 직접 지워야 한다.
set -euo pipefail

HOST_NAME="local.bookmarkbar_toggle"
APP_DIR="$HOME/Library/Application Support/BookmarkBarToggle"
MANIFEST="$HOME/Library/Application Support/Google/Chrome/NativeMessagingHosts/$HOST_NAME.json"

rm -f "$MANIFEST"
rm -rf "$APP_DIR"

cat <<'EOF'
도우미와 Chrome 등록 정보를 지웠습니다.

남은 정리
1. chrome://extensions에서 '북마크바 토글'을 삭제합니다.
2. 시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용에서 BookmarkBarToggle 항목을 지웁니다.
EOF
