# 북마크바 토글

크롬 툴바의 아이콘을 누르면 북마크바가 숨겨지고, 다시 누르면 돌아옵니다.
북마크바 단축키(macOS는 Cmd+Shift+B, 윈도우는 Ctrl+Shift+B)를 직접 누른 것과 똑같이 동작합니다.

macOS와 윈도우에서 쓸 수 있습니다.
macOS 버전은 macOS 27.0.1과 Chrome 157에서 확인했습니다.
윈도우 버전은 Windows 11과 Chrome 159에서 확장과 도우미가 연결되는 것까지 확인했습니다.

## 왜 도우미가 따로 있나

크롬 확장 API에는 북마크바를 보이거나 숨기는 기능이 없습니다.
`chrome.bookmarks` API는 북마크 항목을 만들고 옮기고 지우는 기능만 제공합니다.
그래서 확장은 아이콘 클릭만 받고, 컴퓨터에 설치한 작은 도우미가 단축키를 대신 누릅니다.
확장과 도우미는 크롬 네이티브 메시징으로 연결됩니다.

## 구성

확장은 macOS와 윈도우가 같이 쓰고, 도우미만 운영체제별로 나눴습니다.

| 경로 | 내용 |
| --- | --- |
| `extension/` | 크롬 확장 (Manifest V3) |
| `mac/main.swift` | macOS 도우미 소스 |
| `mac/install.sh` | macOS 도우미 빌드, 설치, 크롬 등록 |
| `mac/uninstall.sh` | macOS 설치 제거 |
| `windows/BookmarkBarToggleHost.cs` | 윈도우 도우미 소스 |
| `windows/install.cmd` | 더블클릭하면 `install.ps1`을 실행 |
| `windows/install.ps1` | 윈도우 도우미 빌드, 설치, 크롬 등록 |
| `windows/uninstall.ps1` | 윈도우 설치 제거 |

확장 ID는 `extension/manifest.json`의 `key`로 정해집니다.
`key`를 바꾸면 `mac/install.sh`와 `windows/install.ps1`에 적힌 확장 ID도 같이 바꿔야 합니다.

## macOS에 설치

Xcode 명령어 도구(swiftc)가 필요합니다.

1. `./mac/install.sh`를 실행합니다.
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

### 권한

도우미가 키 입력을 만들려면 macOS 손쉬운 사용 권한이 필요합니다.
허용 창에 BookmarkBarToggle이 나오면 그 항목을, Google Chrome이 나오면 Chrome을 켭니다.
macOS가 크롬이 실행한 프로그램의 권한을 누구 앞으로 묻는지는 직접 눌러 봐야 확인됩니다.
도우미는 Cmd+Shift+B 한 가지 키 조합만 누릅니다.

## 윈도우에 설치

따로 설치할 도구는 없습니다.
윈도우에 기본으로 들어 있는 .NET Framework 컴파일러로 도우미를 빌드하고, 관리자 권한도 필요 없습니다.

1. 탐색기에서 `windows` 폴더의 `install.cmd`를 더블클릭합니다.
   도우미와 확장 폴더가 `%LOCALAPPDATA%\BookmarkBarToggle`에 복사됩니다.
   '설치를 마쳤습니다'가 보이면 아무 키나 눌러 창을 닫습니다.
2. 크롬에서 `chrome://extensions`를 열고 오른쪽 위 개발자 모드를 켭니다.
3. [압축해제된 확장 프로그램 로드]를 누릅니다.
4. 폴더 선택 창의 주소 표시줄에 `%LOCALAPPDATA%\BookmarkBarToggle\extension`을 붙여 넣고 Enter를 누른 뒤 [폴더 선택]을 누릅니다.
5. 툴바의 퍼즐 아이콘에서 '북마크바 토글'을 고정하고 아이콘을 누릅니다.

설치가 끝나면 이 폴더를 옮기거나 지워도 설치본은 그대로 동작합니다.

도우미는 맨 앞 창이 크롬일 때만 Ctrl+Shift+B를 누릅니다.

## 문제 해결

아이콘에 빨간 `!`가 붙으면 아이콘에 마우스를 올려 원인을 봅니다.

- "도우미가 등록되어 있지 않습니다"
  macOS는 `mac/install.sh`를, 윈도우는 `windows/install.cmd`를 다시 실행합니다.
  윈도우에서 스토어 앱(MSIX) 안의 터미널로 설치하면 그 앱 전용 공간에 등록되어 크롬이 찾지 못합니다.
  탐색기에서 `install.cmd`를 더블클릭해 설치하세요.
- "도우미가 이 확장을 허용하지 않습니다"
  `chrome://extensions`에 보이는 확장 ID가 설치 스크립트에 적힌 확장 ID와 같은지 봅니다.
  같다면 `chrome://policy`에 네이티브 메시징을 막는 정책(`NativeMessagingBlocklist` 등)이 있는지 봅니다.
- "손쉬운 사용 권한이 필요합니다" (macOS)
  목록에서 항목이 켜져 있는데도 계속 나오면 항목을 `-` 버튼으로 지우고 아이콘을 다시 눌러 새로 허용합니다.
  도우미를 다시 빌드했을 때 이렇게 해야 할 수 있습니다.
- "크롬 창이 맨 앞에 있지 않아서 키를 누르지 않았습니다" (윈도우)
  크롬 창을 한 번 클릭한 뒤 아이콘을 다시 누릅니다.

## 제거

macOS

1. `./mac/uninstall.sh`를 실행합니다.
2. `chrome://extensions`에서 '북마크바 토글'을 삭제합니다.
3. 시스템 설정의 손쉬운 사용 목록에서 BookmarkBarToggle 항목을 지웁니다.

윈도우

1. 탐색기에서 `windows` 폴더의 `uninstall.ps1`을 마우스 오른쪽 버튼으로 누르고 [PowerShell에서 실행]을 고릅니다.
   설치 폴더에 복사된 `uninstall.ps1`을 써도 됩니다.
2. `chrome://extensions`에서 '북마크바 토글'을 삭제합니다.

## 라이선스

MIT
