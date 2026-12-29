# 공식 내보내기 틀로 윈도우용 게임을 만든다. GitHub의 빌드 컴퓨터가 .github/workflows/release.yml에서 부른다.
#   release-ci.ps1 -Godot <콘솔 실행기> -Templates <틀 폴더> -Out <결과 폴더> -Name <이름> [-Unlock]
# 결과: <Out>\<Name>.zip, <Out>\notes.md. 압축을 풀어 실제로 켜 보고, 오류가 있으면 멈춘다.
# 용량 때문에 그림이나 소리를 줄이지 않는다. 저장소의 가져오기 설정(그림은 무손실)을 그대로 쓴다.
# 디버그 틀을 쓴다: 게임 코드에 실수가 있어도 꺼지지 않고 기록을 남긴다.
param([Parameter(Mandatory)][string]$Godot,[Parameter(Mandatory)][string]$Templates,[Parameter(Mandatory)][string]$Out,[Parameter(Mandatory)][string]$Name,[switch]$Unlock)
$ErrorActionPreference='Stop'
$root=Split-Path (Split-Path $PSScriptRoot); $game="$root\game"
$folder="$Out\$Name"; $zip="$folder.zip"
if((Test-Path $folder) -or (Test-Path $zip)){ throw "이미 있습니다: $folder" }
$null=New-Item -ItemType Directory -Force $folder
function Invoke-Godot([string]$Exe,[string]$Line,[string]$Title,[int]$Minutes){
  $log="$Out\$Title.log"
  $p=Start-Process $Exe -ArgumentList $Line -PassThru -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError "$log.err"
  $null=$p.Handle
  if(-not $p.WaitForExit($Minutes*60000)){ $p.Kill(); throw "$Title 이(가) $Minutes 분 안에 끝나지 않았습니다." }
  $text=@(Get-Content $log,"$log.err" -Encoding utf8)
  $wrong=@($text | Where-Object { $_ -match 'SCRIPT ERROR|Parse Error|Failed loading resource|Cannot open file|No export template' })
  if($wrong){ $wrong | Select-Object -First 20 | Write-Host; throw "$Title 에서 오류가 나왔습니다." }
  '{0}: 종료 값 {1}, 기록 {2}줄' -f $Title,$p.ExitCode,$text.Count | Write-Host
}
# 틀의 자리: 엔진 옆에 ._sc_ 파일을 두면 사용자 폴더를 건드리지 않고 editor_data를 쓴다
$home2=Split-Path (Resolve-Path $Godot); $null=New-Item -ItemType File -Force "$home2\._sc_"
$place="$home2\editor_data\export_templates\4.8.stable"; $null=New-Item -ItemType Directory -Force $place
Copy-Item "$Templates\*" $place -Force
Invoke-Godot $Godot "--headless --path `"$game`" --import" 'import' 15
Invoke-Godot $Godot "--headless --path `"$game`" --export-debug Windows `"$folder\AKASHA.exe`"" 'export' 15
foreach($need in 'AKASHA.exe','AKASHA.pck'){ if(-not (Test-Path "$folder\$need")){ throw "$need 이(가) 없습니다." } }
Get-ChildItem $folder -Filter '*.console.exe' | Remove-Item
Copy-Item "$root\studio\release\읽어주세요.txt" $folder
if($Unlock){ Copy-Item "$root\studio\release\debug\AKASHA-debug.txt" $folder }
Compress-Archive -Path $folder -DestinationPath $zip
# 받은 사람이 하는 그대로: 풀어서 켠다
$try="$Out\try"; Expand-Archive $zip $try
Invoke-Godot "$try\$Name\AKASHA.exe" '--headless --quit-after 900' 'try' 3
Remove-Item -Recurse -Force $try
$guide=Get-Content "$root\studio\release\읽어주세요.txt" -Encoding utf8 -Raw
$news=[regex]::Match($guide,'(?s)\[이번에 바뀐 것\].*?(?=\r?\n\r?\n\[)').Value
@("**아래 Assets의 ``AKASHA-Launcher.exe``를 받아 실행하면 게임을 받아 줍니다.** 다음 판부터는 이 실행기를 켜기만 하면 됩니다. 실행기 없이 하려면 ``$Name.zip``을 받아 압축을 풀고 AKASHA.exe를 실행하세요.",'',$news) -join "`n" | Out-File "$Out\notes.md" -Encoding utf8
'{0}  {1:N1}MB' -f $zip,((Get-Item $zip).Length/1MB)
'실행기 {0:N1}MB, 게임 묶음 {1:N1}MB' -f ((Get-Item "$folder\AKASHA.exe").Length/1MB),((Get-Item "$folder\AKASHA.pck").Length/1MB)
