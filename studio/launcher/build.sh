#!/usr/bin/env bash
# 실행기를 만든다: bash studio/launcher/build.sh <결과 파일>. 윈도에 들어 있는 컴파일러만 쓴다
set -e
here="$(cd "$(dirname "$0")" && pwd)"; out="$(cygpath -w "$(cd "$(dirname "$1")" && pwd)/$(basename "$1")")"
cd "$here"
/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe -nologo -optimize+ -platform:anycpu -target:winexe -codepage:65001 -utf8output -out:"$out" \
  -win32icon:icon.ico -resource:back.jpg,back.jpg -r:System.Web.Extensions.dll -r:System.IO.Compression.dll -r:System.IO.Compression.FileSystem.dll Core.cs Window.cs Folder.cs
