# 다른 사람에게 나눠 줄 윈도우용 게임을 만든다: build\AKASHA-<날짜>.zip
#   .\studio\tools\make-release.ps1 [-Out 폴더] [-Name AKASHA-이름] [-Unlock]
# -Unlock: 모든 모험가가 합류한 디버그판. 같은 게임에 AKASHA-debug.txt만 더한다
# 공식 내보내기 틀 없이, 설치된 Godot 실행기(서명을 지키려고 내용은 바꾸지 않는다)와 게임 묶음(pck)을 나란히 둔다.
param([string]$Out='', [string]$Name=('AKASHA-'+(Get-Date -Format 'yyyyMMdd')), [switch]$Unlock)
$ErrorActionPreference='Stop'
$root=Split-Path (Split-Path $PSScriptRoot); $engine='C:\Users\Laptop\Tools\Godot\Godot_v4.8-stable_win64'
if(-not $Out){ $Out="$root\build" }
$folder="$Out\$Name"; $zip="$folder.zip"
if((Test-Path $folder) -or (Test-Path $zip)){ throw "이미 있습니다: $folder. -Name으로 다른 이름을 주세요." }
$null=New-Item -ItemType Directory -Force $folder
$log="$Out\$Name.log"
$p=Start-Process "${engine}_console.exe" -ArgumentList "--headless --path `"$root\game`" --export-pack Windows `"$folder\AKASHA.pck`"" -PassThru -Wait -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError "$log.err"
if(-not (Test-Path "$folder\AKASHA.pck")){ Get-Content "$log.err" -Encoding utf8 | Select-Object -Last 20; throw '게임 묶음을 만들지 못했습니다.' }
Copy-Item "$engine.exe" "$folder\AKASHA.exe"
Copy-Item "$root\studio\release\읽어주세요.txt" $folder
if($Unlock){ Copy-Item "$root\studio\release\debug\AKASHA-debug.txt" $folder }
Compress-Archive -Path $folder -DestinationPath $zip
'{0}  {1:N0}MB' -f $zip,((Get-Item $zip).Length/1MB)
