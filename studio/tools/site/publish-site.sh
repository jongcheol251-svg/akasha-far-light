#!/bin/bash
# 소개 페이지(studio/site)를 GitHub 페이지로 올린다. Git Bash에서: bash studio/tools/site/publish-site.sh
# 소스 저장소와 따로 둔 저장소(jongcheol251-svg.github.io)에 올려, 소스 저장소가 닫혀도 페이지는 남는다.
# 올린 것은 누구나 본다. **부를 때마다 사용자의 승인을 먼저 받는다.**
set -eo pipefail
root="$(cd "$(dirname "$0")/../../.." && pwd)"; site="$root/studio/site"
url="${1:-https://jongcheol251-svg@github.com/jongcheol251-svg/jongcheol251-svg.github.io.git}"
copy="$(mktemp -d)"; export GIT_TERMINAL_PROMPT=0
if [ -n "$(git ls-remote "$url")" ]; then git clone -q --depth 1 "$url" "$copy"; find "$copy" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
else git init -q -b main "$copy"; fi
cp -r "$site/." "$copy/"; rm -f "$copy/.gitignore"
# 실행기는 언제나 저장소에 있는 것과 같은 파일이다
cp "$root/studio/launcher/AKASHA-Launcher.exe" "$copy/"
touch "$copy/.nojekyll"
printf '* -text\n' > "$copy/.gitattributes"
printf '# AKASHA : 먼 빛의 항로\n\n게임 소개와 실행기 내려받기: https://jongcheol251-svg.github.io/\n' > "$copy/README.md"
cd "$copy"; git add -A
git diff --cached --quiet && { echo '바뀐 것이 없습니다.'; exit 0; }
git -c user.name=jongcheol251-svg -c user.email=jongcheol251-svg@users.noreply.github.com commit -qm "소개 페이지 $(date +%F)"
git push -q "$url" HEAD:main
echo "올림: $(git ls-files | wc -l)개 파일, $(du -sh --exclude=.git . | cut -f1)"; cd /; rm -rf "$copy"
