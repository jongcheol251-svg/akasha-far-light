# 한 판 전체를 자동 플레이로 여러 번 돌려 재미 기준(훈련실)과 비교한다.
#   확인:   .\studio\tools\run-check.ps1 [-Runs 40] [-Progress standard|none]
#   다른 모험가: -Hero boden
#   바꿔 보기: .\studio\tools\run-check.ps1 -Tune enemy_hp=1.2,enemy_damage=0.9,boss_hp=1,enemy_count=1.3
# 기준: 승률은 훈련실과 ±7%p, 분당 받은 피해 ±15%, 이긴 판의 전투 시간은 run-spec 8절
param([int]$Runs=40, [string]$Progress='standard', [string[]]$Tune=@(), [string[]]$Levels=@('beginner','novice','normal','expert'), [int]$First=1, [string]$Keep='', [string]$Hero='lisha')
$ErrorActionPreference='Stop'
[Threading.Thread]::CurrentThread.CurrentCulture=[Globalization.CultureInfo]::InvariantCulture
$root=Split-Path (Split-Path $PSScriptRoot); $godot='C:\Users\Laptop\Tools\Godot\Godot_v4.8-stable_win64_console.exe'
$base=[IO.File]::ReadAllText("$root\studio\data\fun-baseline.json")|ConvertFrom-Json
$names=@{beginner='입문';novice='초보';normal='보통';expert='고수'}
$tmp=if($Keep){$Keep}else{Join-Path $env:TEMP ('run-'+[guid]::NewGuid().ToString('N'))}; $null=New-Item -ItemType Directory -Force $tmp
$parts=[Math]::Max(1,[int][Math]::Floor(12/$Levels.Count)); $size=[int][Math]::Ceiling($Runs/$parts); $jobs=@()
foreach($l in $Levels){ foreach($p in 0..($parts-1)){ $f="$tmp\$l$p.jsonl"
  $q=Start-Process $godot -ArgumentList "--headless --path `"$root\game`" --script res://tests/run_sim.gd -- $l $($First+$p*$size) $size `"$f`" progress=$Progress hero=$Hero $($Tune -join ' ')" -PassThru -NoNewWindow -RedirectStandardOutput "$f.out" -RedirectStandardError "$f.err"
  $null=$q.Handle; try{ $q.PriorityClass="Idle" }catch{}; $jobs+=,@($q,$f,$l) } }
$all=@{}
foreach($j in $jobs){ if(-not $j[0].WaitForExit(1800000)){ Stop-Process -Id $j[0].Id -Confirm:$false; "시간 초과: $($j[1])" }
  $err=@([IO.File]::ReadAllLines("$($j[1]).err")|Where-Object{$_ -match 'ERROR'}); if($err.Count){ "오류 $($err.Count)줄 ($($j[2])): $($err[0])" }
  $all[$j[2]]=@($all[$j[2]])+@([IO.File]::ReadAllLines($j[1])|ForEach-Object{$_|ConvertFrom-Json})|Where-Object{$_} }
$notes=@()
foreach($l in $Levels){ $r=@($all[$l]); $n=$r.Count; $bl=$base.levels.$l; if(-not $n){ "$l : 결과 없음"; continue }
  $win=@($r|Where-Object{$_.won}); $rate=$win.Count/$n; $min=($r|Measure-Object time -Sum).Sum/60; $tpm=($r|Measure-Object taken_total -Sum).Sum/$min; $btpm=$bl.taken/$bl.time*60
  $close=if($win.Count){@($win|Where-Object{$_.hp_lowest -lt .3}).Count/$win.Count}else{0}; $wt=if($win.Count){($win|Measure-Object time -Average).Average/60}else{0}
  $reach=(0..3|ForEach-Object{ $k=$_; '{0:P0}' -f (@($r|Where-Object{$_.region -ge $k}).Count/$n) }) -join '/'
  "{0} {1}판: 승률 {2:P0} (기준 {3:P0}), 이긴 판의 전투 {4:N1}분, 분당 받은 피해 {5:N0} (기준 {6:N0}), 아슬아슬한 승리 {7:P0}, 지역 도달 {8}" -f $names[$l],$n,$rate,$bl.win_rate,$wt,$tpm,$btpm,$close,$reach
  $src=@{}; $sum=0.0; foreach($x in $r){ foreach($k in $x.taken.PSObject.Properties){ $src[$k.Name]+=$k.Value; $sum+=$k.Value } }
  '   받은 피해: '+(($src.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 7|ForEach-Object{ '{0} {1:P0}' -f $_.Key,($_.Value/$sum) }) -join ', ')
  $kill=$r|Where-Object{-not $_.won -and -not $_.problem}|Group-Object {"$($_.region+1)지역 $($_.room) $($_.killer)"}|Sort-Object Count -Descending|Select-Object -First 5; if($kill){ '   쓰러진 곳: '+(($kill|ForEach-Object{"$($_.Name) $($_.Count)"}) -join ', ') }
  $tm=0..3|ForEach-Object{ $k=$_; $v=@($r|ForEach-Object{$_.regions}|Where-Object{$_.region -eq $k}); if($v.Count){ '{0:N0}초/피해 {1:N0}' -f ($v|Measure-Object time -Average).Average,($v|Measure-Object taken -Average).Average } }; '   지역별: '+($tm -join ' · ')
  $r|Where-Object{$_.problem}|Group-Object problem|ForEach-Object{ "   문제: $($_.Name) $($_.Count)판 (시드 $(($_.Group.seed|Select-Object -First 5) -join ','))" }
  if([Math]::Abs($rate-$bl.win_rate) -gt .07){ $notes+="{0}: 승률 {1:+0;-0}%p" -f $names[$l],(($rate-$bl.win_rate)*100) }
  if([Math]::Abs($tpm/$btpm-1) -gt .15){ $notes+="{0}: 분당 받은 피해 {1:+0;-0}%" -f $names[$l],(($tpm/$btpm-1)*100) } }
if($notes.Count){ '판정: 기준과 다름'; $notes }else{ '판정: 승률과 압박이 기준과 같음' }