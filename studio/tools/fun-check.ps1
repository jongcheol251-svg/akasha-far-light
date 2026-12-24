# 재미 데이터 도구. 자동 플레이를 여러 판 돌려 기준과 비교하고, 기준과 같아지는 조정값을 찾는다.
#   기준 만들기: .\studio\tools\fun-check.ps1 -Mode baseline
#   변경 확인:   .\studio\tools\fun-check.ps1
#   조정값 찾기: .\studio\tools\fun-check.ps1 -Mode tune
# 기준은 사용자가 재미있다고 확인한 버전에서만 만든다.
param([ValidateSet('check','baseline','tune')][string]$Mode='check', [int]$Runs=300, [double]$EnemyHp=1, [double]$EnemyDamage=1)
$ErrorActionPreference='Stop'
[Threading.Thread]::CurrentThread.CurrentCulture=[Globalization.CultureInfo]::InvariantCulture
$root=Split-Path (Split-Path $PSScriptRoot); $godot='C:\Users\Laptop\Tools\Godot\Godot_v4.8-stable_win64_console.exe'
$baseFile="$root\studio\data\fun-baseline.json"; $levels='beginner','novice','normal','expert'
$names=@{beginner='입문';novice='초보';normal='보통';expert='고수'}

function Invoke-Sim([int]$count,[double]$hp,[double]$damage){
  $tmp=Join-Path $env:TEMP ("fun-"+[guid]::NewGuid().ToString('N')); $null=New-Item -ItemType Directory $tmp
  $half=[Math]::Ceiling($count/2); $jobs=@()
  foreach($l in $levels){ foreach($part in 0,1){
    $file="$tmp\$l$part.jsonl"
    $q=Start-Process $godot -ArgumentList "--headless --path `"$root\game`" --script res://tests/sim.gd -- $l $(1+$part*$half) $half `"$file`" enemy_hp=$hp enemy_damage=$damage" -PassThru -NoNewWindow -RedirectStandardOutput "$file.out" -RedirectStandardError "$file.err"
    $null=$q.Handle; $jobs+=,@($q,$file,$l) } }
  $result=@{}
  foreach($j in $jobs){
    if(-not $j[0].WaitForExit(600000)){ Stop-Process -Id $j[0].Id -Confirm:$false; throw "시간 초과: $($j[1])" }
    $err=[IO.File]::ReadAllText("$($j[1]).err"); if($j[0].ExitCode -ne 0 -or $err -match 'ERROR'){ throw "자동 플레이 오류: $err" }
    $result[$j[2]]=@($result[$j[2]])+@([IO.File]::ReadAllLines($j[1])|ForEach-Object{$_|ConvertFrom-Json}) }
  $out=[ordered]@{}; foreach($l in $levels){ $out[$l]=Get-Summary @($result[$l]|Where-Object{$_}) }
  return $out
}
function Get-Mean($v){ if(@($v).Count -eq 0){return 0}; [Math]::Round((@($v)|Measure-Object -Average).Average,3) }
function Get-At($v,$p){ $s=@($v|Sort-Object); $s[[int][Math]::Floor(($s.Count-1)*$p)] }
function Get-Share($runs,$field,$keys){ $sum=[ordered]@{}; $all=0.0; foreach($k in $keys){ $x=0.0; foreach($r in $runs){ if($null -ne $r.$field.$k){ $x+=$r.$field.$k } }; $sum[$k]=$x; $all+=$x }; foreach($k in $keys){ $sum[$k]=if($all){[Math]::Round($sum[$k]/$all,3)}else{0} }; $sum }
function Get-Summary($r){
  $n=@($r).Count; $win=@($r|Where-Object{$_.won}); $lose=@($r|Where-Object{-not $_.won}); $minutes=($r|Measure-Object time -Sum).Sum/60
  $o=[ordered]@{ runs=$n; win_rate=[Math]::Round($win.Count/$n,3); timeouts=@($r|Where-Object{$_.timeout}).Count
    time=Get-Mean $r.time; time_p10=Get-At $r.time .1; time_p90=Get-At $r.time .9; win_time=Get-Mean $win.time
    taken=Get-Mean $r.taken_total; blocked=Get-Mean $r.blocked; win_hp_left=Get-Mean $win.hp_left
    danger_rate=[Math]::Round(@($r|Where-Object{$_.hp_lowest -lt 30}).Count/$n,3)
    close_win_rate=[Math]::Round(@($win|Where-Object{$_.hp_lowest -lt 30}).Count/$n,3) }
  $o.lose_wave=[ordered]@{}; foreach($w in 1..3){ $o.lose_wave["$w"]=[Math]::Round(@($lose|Where-Object{$_.wave -eq $w}).Count/$n,3) }
  $o.taken_share=Get-Share $r 'taken' @('melee','shot','fall','ring'); $o.dealt_share=Get-Share $r 'dealt' @('attack','shield','leap','e')
  $o.per_minute=[ordered]@{}; foreach($a in 'guard','dash','skill_q','skill_e'){ $x=0.0; foreach($i in $r){ if($null -ne $i.actions.$a){$x+=$i.actions.$a} }; $o.per_minute[$a]=[Math]::Round($x/$minutes,2) }
  $o
}
function Show-Table($now,$base){
  foreach($l in $levels){ $a=$now[$l]; "{0}: 승률 {1:P1}, 평균 {2:N1}초({3:N0}~{4:N0}), 받은 피해 {5:N0}, 위기 {6:P0}, 아슬아슬한 승리 {7:P0}" -f $names[$l],$a.win_rate,$a.time,$a.time_p10,$a.time_p90,$a.taken,$a.danger_rate,$a.close_win_rate
    if($base){ $b=$base.levels.$l; "   기준: 승률 {0:P1}, 평균 {1:N1}초, 받은 피해 {2:N0}, 위기 {3:P0}, 아슬아슬한 승리 {4:P0}" -f $b.win_rate,$b.time,$b.taken,$b.danger_rate,$b.close_win_rate } } }
# 허용 범위: 승률과 비율은 7%p, 시간은 8%, 받은 피해는 12%(최소 5)
function Get-Differences($now,$base){
  foreach($l in $levels){ $a=$now[$l]; $b=$base.levels.$l; $n=$names[$l]
    if($a.timeouts){ "$n : 끝나지 않은 판 $($a.timeouts)" }
    foreach($p in @(@('win_rate','승률'),@('danger_rate','위기 비율'),@('close_win_rate','아슬아슬한 승리'))){ $d=$a[$p[0]]-$b.($p[0]); if([Math]::Abs($d) -gt .07){ "{0}: {1} {2:+0.0;-0.0}%p" -f $n,$p[1],($d*100) } }
    $d=$a.time/$b.time-1; if([Math]::Abs($d) -gt .08){ "{0}: 시간 {1:+0.0;-0.0}%" -f $n,($d*100) }
    $d=$a.taken-$b.taken; if([Math]::Abs($d) -gt [Math]::Max(5,$b.taken*.12)){ "{0}: 받은 피해 {1:+0.0;-0.0}" -f $n,$d }
    foreach($g in 'taken_share','dealt_share'){ foreach($k in @($a[$g].Keys)){ $d=$a[$g][$k]-$b.$g.$k; if([Math]::Abs($d) -gt .07){ "{0}: {1} 비중({2}) {3:+0.0;-0.0}%p" -f $n,$k,$(if($g -eq 'dealt_share'){'준 피해'}else{'받은 피해'}),($d*100) } } }
    foreach($k in @($a.per_minute.Keys)){ $x=$b.per_minute.$k; $d=$a.per_minute[$k]-$x; if([Math]::Abs($d) -gt [Math]::Max(.6,$x*.15)){ "{0}: {1} 분당 횟수 {2:+0.0;-0.0}" -f $n,$k,$d } } } }

if($Mode -eq 'baseline'){
  if(Test-Path $baseFile){ throw '기준이 이미 있습니다. 바꾸려면 옛 파일의 이름을 먼저 바꾸세요.' }
  $now=Invoke-Sim $Runs 1 1; $doc=[ordered]@{ version='fun-v1'; date=(Get-Date -Format 'yyyy-MM-dd'); scene='리샤 전투 시험, 방 1개, 물결 3번'; levels=$now }
  [IO.File]::WriteAllText($baseFile,($doc|ConvertTo-Json -Depth 8),(New-Object Text.UTF8Encoding($false))); Show-Table $now $null; return }
$base=[IO.File]::ReadAllText($baseFile)|ConvertFrom-Json
if($Mode -eq 'check'){ $now=Invoke-Sim $Runs $EnemyHp $EnemyDamage; Show-Table $now $base; $d=@(Get-Differences $now $base); if($d.Count){ '판정: 기준과 다름'; $d }else{ '판정: 기준과 같음' }; return }
# tune: 시간은 적 체력으로, 받은 피해는 적 공격력으로 맞춘다
$hp=$EnemyHp; $damage=$EnemyDamage
foreach($step in 1..7){
$now=Invoke-Sim 100 $hp $damage; $rt=@(); $rd=@()
  foreach($l in $levels){ $b=$base.levels.$l; $a=$now[$l]
    # 일찍 쓰러지면 시간이 짧아지므로 이긴 판이 충분한 수준의 승리 시간만 본다
    if($b.win_rate -gt .3 -and $a.win_rate -gt .1){ $rt+=[Math]::Log($b.win_time/$a.win_time) }
    $rd+=[Math]::Log([Math]::Max($b.taken,1)/$b.time)-[Math]::Log([Math]::Max($a.taken,1)/$a.time) }
  $mt=if($rt.Count){($rt|Measure-Object -Average).Average}else{-.2}; $md=($rd|Measure-Object -Average).Average
  "{0}회: 적 체력 x{1:N3}, 적 피해 x{2:N3} → 이긴 판의 시간 {3:+0.0;-0.0}%, 분당 받은 피해 {4:+0.0;-0.0}%" -f $step,$hp,$damage,(([Math]::Exp(-$mt)-1)*100),(([Math]::Exp(-$md)-1)*100)
  if([Math]::Abs($mt) -lt .015 -and [Math]::Abs($md) -lt .03){ break }
  $hp*=[Math]::Exp([Math]::Max(-.25,[Math]::Min(.25,$mt*1.6))); $damage*=[Math]::Exp($md) }
$now=Invoke-Sim $Runs $hp $damage; Show-Table $now $base; $d=@(Get-Differences $now $base)
"의견: 적 체력 x{0:N2}, 적 피해 x{1:N2}" -f $hp,$damage; if($d.Count){ '이 두 값으로도 남는 차이(기술이나 적 행동을 따로 조정해야 함):'; $d }else{ '이 값이면 기준과 같습니다.' }