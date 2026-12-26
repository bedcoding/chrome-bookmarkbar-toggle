@echo off
rem Double-click this file in File Explorer to install (runs install.ps1).
if exist "%~dp0install.ps1" goto install
rem Explorer extracts only this file when it is started from inside a ZIP window.
chcp 65001 >nul
echo ZIP 파일의 압축을 먼저 풀고, 풀린 폴더에서 다시 실행하세요.
echo Extract the ZIP file first, then run this file from the extracted folder.
pause
exit /b 1

:install
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
if errorlevel 1 echo Installation failed.
echo.
pause
