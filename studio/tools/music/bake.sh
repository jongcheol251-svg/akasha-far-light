#!/usr/bin/env bash
# 배경 음악을 다시 만든다. 쓰는 법: bash studio/tools/music/bake.sh <Godot 실행 파일> [곡 이름 …]
# 윈도에 들어 있는 C# 컴파일러로 합성기를 만들고, 곡을 구워 game/assets/music에 넣는다. 더 받을 것은 없다
set -e
godot="$1"; shift
here="$(cd "$(dirname "$0")" && pwd)"; tmp="$(mktemp -d)"
cd "$here"
/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe -nologo -optimize+ -platform:x64 -codepage:65001 -out:"$(cygpath -w "$tmp/music.exe")" Synth.cs Arrange.cs Tunes.cs
mkdir "$tmp/wav"
"$tmp/music.exe" "$(cygpath -w "$tmp/wav")" "$@"
"$godot" --headless --path "$(cygpath -m "$here/../../../game")" --script res://tools/bake_music.gd -- "$(cygpath -m "$tmp/wav")"
