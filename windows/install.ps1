# 북마크바 토글 확장의 윈도우 쪽 도우미를 설치한다.
# 도우미를 빌드해 확장 폴더와 함께 고정 위치에 두고, Chrome 네이티브 메시징 호스트로 등록한다.
# 설치가 끝나면 이 폴더를 옮기거나 지워도 설치본은 그대로 동작한다.
# 관리자 권한은 필요 없다.
$ErrorActionPreference = 'Stop'

# extension/manifest.json의 key에서 나온 확장 ID다.
# 확장 폴더를 어디서 로드해도 이 ID는 바뀌지 않는다.
$ExtensionId = 'dlfelmmdfkllajpjmaedinehfbijkoim'
$HostName = 'local.bookmarkbar_toggle'

$RootDir = Split-Path -Parent $PSScriptRoot
$AppDir = Join-Path $env:LOCALAPPDATA 'BookmarkBarToggle'
$HostExe = Join-Path $AppDir 'BookmarkBarToggleHost.exe'
$Manifest = Join-Path $AppDir "$HostName.json"
$RegSubKey = "Software\Google\Chrome\NativeMessagingHosts\$HostName"

# 윈도우에 기본으로 들어 있는 .NET Framework 컴파일러를 쓴다.
$Csc = 'Framework64', 'Framework' |
    ForEach-Object { Join-Path $env:WINDIR "Microsoft.NET\$_\v4.0.30319\csc.exe" } |
    Where-Object { Test-Path $_ } |
    Select-Object -First 1
if (-not $Csc) {
    Write-Host 'csc.exe가 없습니다. .NET Framework 4.x가 필요합니다.'
    exit 1
}

# 빌드에 실패해도 기존 설치본이 남아 있도록 임시 위치에서 먼저 빌드한다.
Write-Host '도우미를 빌드합니다.'
$BuildExe = Join-Path $env:TEMP "BookmarkBarToggleHost-$PID.exe"
& $Csc /nologo /target:exe /optimize+ /codepage:65001 "/out:$BuildExe" (Join-Path $PSScriptRoot 'BookmarkBarToggleHost.cs')
if ($LASTEXITCODE -ne 0) {
    Write-Host '도우미 빌드에 실패했습니다.'
    exit 1
}

New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
Move-Item -Force $BuildExe $HostExe

# 웹 스토어에서 확장을 받은 사람은 windows 폴더만 있어도 도우미를 설치할 수 있다.
$ExtensionSrc = Join-Path $RootDir 'extension'
$ExtensionDir = Join-Path $AppDir 'extension'
if (Test-Path -LiteralPath $ExtensionSrc) {
    if (Test-Path $ExtensionDir) { Remove-Item -Recurse -Force $ExtensionDir }
    Copy-Item -Recurse -LiteralPath $ExtensionSrc $ExtensionDir
}

# Chrome은 BOM이 있는 JSON을 읽지 못할 수 있어서 BOM 없이 쓴다.
$ManifestJson = [ordered]@{
    name            = $HostName
    description     = 'Bookmark bar toggle helper'
    path            = $HostExe
    type            = 'stdio'
    allowed_origins = @("chrome-extension://$ExtensionId/")
} | ConvertTo-Json
[System.IO.File]::WriteAllText($Manifest, $ManifestJson, (New-Object System.Text.UTF8Encoding $false))

New-Item -Path "HKCU:\$RegSubKey" -Force | Out-Null
Set-ItemProperty -Path "HKCU:\$RegSubKey" -Name '(default)' -Value $Manifest

# 스토어 앱(MSIX) 안의 터미널에서 실행하면 파일과 레지스트리가 그 앱 전용 공간에 들어가서 Chrome이 찾지 못한다.
# WMI는 그 앱 바깥에서 동작하므로, Chrome이 실제로 읽는 레지스트리에 등록됐는지 확인할 수 있다.
try {
    $Registered = Invoke-CimMethod -Namespace root\default -ClassName StdRegProv -MethodName GetStringValue -Arguments @{
        hDefKey     = [uint32]2147483649   # HKEY_CURRENT_USER
        sSubKeyName = $RegSubKey
        sValueName  = ''
    }
} catch {
    $Registered = $null
    Write-Host "레지스트리 확인을 건너뜁니다: $($_.Exception.Message)"
}
if ($Registered -and $Registered.sValue -ne $Manifest) {
    Write-Host ''
    Write-Host 'Chrome이 읽는 레지스트리에 등록되지 않았습니다.'
    Write-Host '다른 앱의 터미널에서 실행했다면, 탐색기에서 install.cmd를 더블클릭해 다시 설치하세요.'
    exit 1
}

Write-Host @"

설치를 마쳤습니다. (Installed. Return to Chrome and click the toolbar icon.)

웹 스토어에서 확장을 설치했다면 여기서 끝입니다. 툴바의 아이콘을 누르면 됩니다.
아니라면 아래 순서로 확장을 불러옵니다.
1. 크롬에서 chrome://extensions를 열고 오른쪽 위 개발자 모드를 켭니다.
2. [압축해제된 확장 프로그램 로드]를 누릅니다.
3. 폴더 선택 창의 주소 표시줄에 아래 확장 폴더 경로를 붙여 넣고 Enter를 누른 뒤 [폴더 선택]을 누릅니다.
4. 툴바의 퍼즐 아이콘에서 '북마크바 토글'을 고정하고 아이콘을 누릅니다.

확장 폴더: $ExtensionDir
확장 ID: $ExtensionId
직접 불러온 확장이라면 chrome://extensions에 보이는 ID가 위와 같아야 합니다.
"@
