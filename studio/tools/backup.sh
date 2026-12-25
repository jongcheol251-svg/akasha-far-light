#!/bin/bash
# GitHub의 비공개 저장소로 백업한다. Git Bash에서: bash studio/tools/backup.sh
# 저장소가 SHA-256 형식이라 이 폴더(SHA-1)에서 바로 올릴 수 없다. 이력 전체를 사본으로 옮겨 그 사본을 올린다.
# 같은 이력은 언제나 같은 사본이 되므로 다음 백업도 이어진다. 커밋 번호는 이쪽과 다르다.
set -eo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
url="${1:-https://jongcheol251-svg@github.com/jongcheol251-svg/akasha-far-light.git}"
# 위키 사본과 다른 사람의 캐릭터가 들어 있다. 누구나 볼 수 있는 저장소면 올리지 않는다
page="${url%.git}"; page="https://${page#*@}"
code="$(curl -s -o /dev/null -m 20 -w '%{http_code}' "$page")"
[ "$code" = 404 ] || { echo "비공개인지 확인할 수 없어 멈춥니다: $page ($code)"; exit 1; }
copy="$(mktemp -d)"
git init -q --bare --object-format=sha256 "$copy"
git -C "$root" fast-export main | git -C "$copy" fast-import --quiet
[ "$(git -C "$root" rev-list --count main)" = "$(git -C "$copy" rev-list --count main)" ] || { echo '이력의 수가 다릅니다.'; exit 1; }
[ "$(git -C "$root" ls-tree -r --format='%(objectmode) %(objectsize) %(path)' main | sha256sum)" = "$(git -C "$copy" ls-tree -r --format='%(objectmode) %(objectsize) %(path)' main | sha256sum)" ] || { echo '파일이 다릅니다.'; exit 1; }
GIT_TERMINAL_PROMPT=0 git -C "$copy" push "$url" main
git -C "$copy" log -1 --format='올림: %s'
rm -rf "$copy"
