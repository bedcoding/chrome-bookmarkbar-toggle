# 북마크바 토글

크롬 툴바의 아이콘을 누르면 북마크바가 숨겨지고, 다시 누르면 돌아옵니다.
Cmd+Shift+B를 직접 누른 것과 똑같이 동작합니다.

지금은 macOS에서만 동작합니다.
macOS 27.0.1과 Chrome 157에서 확인했습니다.

## 왜 맥 쪽 도우미가 따로 있나

크롬 확장 API에는 북마크바를 보이거나 숨기는 기능이 없습니다.
`chrome.bookmarks` API는 북마크 항목을 만들고 옮기고 지우는 기능만 제공합니다.
그래서 확장은 아이콘 클릭만 받고, 맥에 설치한 작은 도우미(BookmarkBarToggle)가 Cmd+Shift+B를 대신 누릅니다.
확장과 도우미는 크롬 네이티브 메시징으로 연결됩니다.

## 구성

| 경로 | 내용 |
| --- | --- |
| `extension/` | 크롬 확장 (Manifest V3) |
| `host/main.swift` | 맥 쪽 도우미 소스 |
| `install.sh` | 도우미 빌드, 설치, 크롬 등록 |
| `uninstall.sh` | 설치 제거 |

## 설치

Xcode 명령어 도구(swiftc)가 필요합니다.

1. `./install.sh`를 실행합니다.
   도우미와 확장 폴더가 `~/Library/Application Support/BookmarkBarToggle/`에 복사되고, 확장 폴더 경로가 클립보드에 들어갑니다.
2. 크롬에서 `chrome://extensions`를 열고 오른쪽 위 개발자 모드를 켭니다.
3. [압축해제된 확장 프로그램 로드]를 누릅니다.
4. 폴더 선택 창에서 Cmd+Shift+G, Cmd+V, Enter를 차례로 누릅니다.
   `manifest.json`이 보이는 `extension` 폴더를 선택해야 합니다.
   한 단계 위 `BookmarkBarToggle` 폴더를 고르면 "매니페스트 파일이 없거나 읽을 수 없습니다" 오류가 납니다.
5. 툴바의 퍼즐 아이콘에서 '북마크바 토글'을 고정합니다.
6. 아이콘을 처음 누르면 손쉬운 사용 허용 창이 뜹니다.
   시스템 설정에서 항목을 켠 뒤 아이콘을 다시 누르면 그때부터 동작합니다.

설치가 끝나면 이 폴더를 옮기거나 지워도 설치본은 그대로 동작합니다.

## 권한

도우미가 키 입력을 만들려면 macOS 손쉬운 사용 권한이 필요합니다.
허용 창에 BookmarkBarToggle이 나오면 그 항목을, Google Chrome이 나오면 Chrome을 켭니다.
macOS가 크롬이 실행한 프로그램의 권한을 누구 앞으로 묻는지는 직접 눌러 봐야 확인됩니다.
도우미는 Cmd+Shift+B 한 가지 키 조합만 누릅니다.

## 문제 해결

아이콘에 빨간 `!`가 붙으면 아이콘에 마우스를 올려 원인을 봅니다.

- "도우미가 등록되어 있지 않습니다"
  `install.sh`를 다시 실행합니다.
- "도우미가 이 확장을 허용하지 않습니다"
  `chrome://extensions`에 보이는 확장 ID가 `install.sh`의 `EXTENSION_ID`와 같은지 봅니다.
  같다면 `chrome://policy`에 네이티브 메시징을 막는 정책(`NativeMessagingBlocklist` 등)이 있는지 봅니다.
- "손쉬운 사용 권한이 필요합니다"
  목록에서 항목이 켜져 있는데도 계속 나오면 항목을 `-` 버튼으로 지우고 아이콘을 다시 눌러 새로 허용합니다.
  도우미를 다시 빌드했을 때 이렇게 해야 할 수 있습니다.

## 제거

1. `./uninstall.sh`를 실행합니다.
2. `chrome://extensions`에서 '북마크바 토글'을 삭제합니다.
3. 시스템 설정의 손쉬운 사용 목록에서 BookmarkBarToggle 항목을 지웁니다.

## 라이선스

MIT
