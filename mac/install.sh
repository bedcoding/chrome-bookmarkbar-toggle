#!/bin/bash
# 북마크바 토글 확장의 맥 쪽 도우미를 설치한다.
# 도우미를 빌드해 확장 폴더와 함께 고정 위치에 두고, Chrome 네이티브 메시징 호스트로 등록한다.
# 설치가 끝나면 이 폴더를 옮기거나 지워도 설치본은 그대로 동작한다.
set -euo pipefail

# extension/manifest.json의 key에서 나온 확장 ID다.
# 확장 폴더를 어디서 로드해도 이 ID는 바뀌지 않는다.
EXTENSION_ID="dlfelmmdfkllajpjmaedinehfbijkoim"
HOST_NAME="local.bookmarkbar_toggle"

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(dirname "$SRC_DIR")"
APP_DIR="$HOME/Library/Application Support/BookmarkBarToggle"
HOST_BIN="$APP_DIR/BookmarkBarToggle"
MANIFEST_DIR="$HOME/Library/Application Support/Google/Chrome/NativeMessagingHosts"
MANIFEST="$MANIFEST_DIR/$HOST_NAME.json"

if [ "$(uname)" != "Darwin" ]; then
  echo "macOS에서만 동작합니다." >&2
  exit 1
fi
# 명령어 도구가 없어도 /usr/bin/swiftc 자체는 있어서, swiftc가 있는지로는 알 수 없다.
if ! xcode-select -p >/dev/null 2>&1; then
  echo "Xcode 명령어 도구가 없습니다. xcode-select --install을 입력해 설치하세요. 이미 입력했다면 설치가 끝난 뒤 다시 실행하세요." >&2
  echo "Xcode Command Line Tools are missing. Run xcode-select --install, wait until it finishes, then run this again." >&2
  exit 1
fi

BUILD_DIR="$(mktemp -d)"
trap 'rm -rf "$BUILD_DIR"' EXIT

echo "도우미를 빌드합니다."
swiftc -O -o "$BUILD_DIR/BookmarkBarToggle" "$SRC_DIR/main.swift"
if ! codesign --force --sign - --identifier "$HOST_NAME" "$BUILD_DIR/BookmarkBarToggle" >/dev/null 2>&1; then
  echo "도우미 서명에 실패했습니다." >&2
  exit 1
fi

mkdir -p "$APP_DIR" "$MANIFEST_DIR"

# 손쉬운 사용 권한은 실행 파일 내용에 묶인다.
# 새로 빌드한 파일이 기존 파일과 같으면 그대로 둬서 이미 허용한 권한을 유지한다.
if [ -f "$HOST_BIN" ] && cmp -s "$BUILD_DIR/BookmarkBarToggle" "$HOST_BIN"; then
  echo "도우미가 이미 최신입니다."
else
  if [ -f "$HOST_BIN" ]; then
    echo "도우미가 바뀌었습니다. 손쉬운 사용 권한을 다시 허용해야 할 수 있습니다."
  fi
  mv -f "$BUILD_DIR/BookmarkBarToggle" "$HOST_BIN"
fi

# 웹 스토어에서 확장을 받은 사람은 mac 폴더만 있어도 도우미를 설치할 수 있다.
if [ -d "$ROOT_DIR/extension" ]; then
  rm -rf "$APP_DIR/extension"
  cp -R "$ROOT_DIR/extension" "$APP_DIR/extension"
fi

cat > "$MANIFEST" <<EOF
{
  "name": "$HOST_NAME",
  "description": "Bookmark bar toggle helper",
  "path": "$HOST_BIN",
  "type": "stdio",
  "allowed_origins": ["chrome-extension://$EXTENSION_ID/"]
}
EOF

# 확장을 로드할 때 폴더 선택 창에 붙여 넣을 수 있게 경로를 클립보드에 넣는다.
printf '%s' "$APP_DIR/extension" | pbcopy

cat <<EOF

설치를 마쳤습니다. (Installed. Return to Chrome and click the toolbar icon.)

아이콘을 처음 누르면 손쉬운 사용 허용 창이 뜹니다.
시스템 설정에서 BookmarkBarToggle을 켠 뒤 아이콘을 다시 누르면 그때부터 동작합니다.

웹 스토어에서 확장을 설치했다면 여기서 끝입니다.
아니라면 아래 순서로 확장을 불러옵니다. 확장 폴더 경로는 클립보드에 복사해 두었습니다.
1. 크롬에서 chrome://extensions를 열고 오른쪽 위 개발자 모드를 켭니다.
2. [압축해제된 확장 프로그램 로드]를 누릅니다.
3. 폴더 선택 창에서 Cmd+Shift+G, Cmd+V, Enter를 차례로 누릅니다.
   창에 manifest.json이 보이는 extension 폴더를 선택해야 합니다.
4. 툴바의 퍼즐 아이콘에서 '북마크바 토글'을 고정합니다.

확장 폴더: $APP_DIR/extension
확장 ID: $EXTENSION_ID
직접 불러온 확장이라면 chrome://extensions에 보이는 ID가 위와 같아야 합니다.
EOF
