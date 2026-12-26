# install.ps1이 설치한 도우미와 Chrome 등록 정보를 지운다.
# Chrome에 로드한 확장은 직접 지워야 한다.
$ErrorActionPreference = 'Stop'

$HostName = 'local.bookmarkbar_toggle'
$AppDir = Join-Path $env:LOCALAPPDATA 'BookmarkBarToggle'
$RegKey = "HKCU:\Software\Google\Chrome\NativeMessagingHosts\$HostName"

if (Test-Path $RegKey) { Remove-Item -Recurse -Force $RegKey }

# 설치 폴더 안에서 실행해도 지울 수 있게 현재 위치를 옮긴다.
Set-Location $env:TEMP
if (Test-Path $AppDir) { Remove-Item -Recurse -Force $AppDir }

Write-Host @'
도우미와 Chrome 등록 정보를 지웠습니다.

남은 정리
1. chrome://extensions에서 '북마크바 토글'을 삭제합니다.
'@
