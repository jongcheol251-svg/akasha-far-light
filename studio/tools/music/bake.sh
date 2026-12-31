#!/usr/bin/env bash
# 배경 음악을 다시 만든다. 쓰는 법: bash studio/tools/music/bake.sh <Godot 실행 파일> [곡 이름 …]
# 윈도에 들어 있는 C# 컴파일러로 합성기를 만들고, 곡을 구워 game/assets/music에 넣는다. 더 받을 것은 없다
# 옛 곡은 Tunes.cs, 보스 전용 곡(boss_v_…)은 BossTunes.cs, 챌린지 보스의 곡(boss_c_…)은 ChallengeTunes.cs가 악보다. 단계가 여럿인 곡은 번호를 뺀 이름(boss_v_final)으로 부르면 모든 단계를 굽는다
# 보스 전용 곡은 구우면서 크기, 띠, 구간, 화음을 재어 보여 준다(Meter.cs). 글자가 깨지면 iconv -f cp949 -t utf-8로 거른다
set -e
godot="$1"; shift
here="$(cd "$(dirname "$0")" && pwd)"; tmp="$(mktemp -d)"
cd "$here"
/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe -nologo -optimize+ -platform:x64 -codepage:65001 -out:"$(cygpath -w "$tmp/music.exe")" Synth.cs Orchestra.cs Score.cs Arrange.cs Tunes.cs BossTunes.cs ChallengeTunes.cs Meter.cs
mkdir "$tmp/wav"
"$tmp/music.exe" "$(cygpath -w "$tmp/wav")" "$@"
"$godot" --headless --path "$(cygpath -m "$here/../../../game")" --script res://tools/bake_music.gd -- "$(cygpath -m "$tmp/wav")"
