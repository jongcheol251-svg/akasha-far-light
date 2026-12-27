#!/bin/bash
# 소스 백업과 꼬리표를 함께 올려, GitHub가 게임을 만들어 Releases에 올리게 한다. Git Bash에서: bash studio/tools/publish.sh playtest-12
# 저장된 것(커밋)만 올라간다. 아직 저장하지 않은 새 파일은 올라가지 않는다.
# 저장소가 공개라 올린 것은 누구나 본다. **부를 때마다 사용자의 승인을 먼저 받는다.** 만드는 일은 .github/workflows/release.yml
set -eo pipefail
tag="$1"; [[ "$tag" =~ ^playtest-[0-9]+$ ]] || { echo '쓰는 법: publish.sh playtest-<번호> [다시]'; exit 1; }
root="$(cd "$(dirname "$0")/../.." && pwd)"
url="https://jongcheol251-svg@github.com/jongcheol251-svg/akasha-far-light.git"
[ -z "$(git -C "$root" status --porcelain --untracked-files=no)" ] || { echo "저장하지 않은 변경이 있습니다."; exit 1; }
grep -q "${tag#playtest-}번째 파일" "$root/studio/release/읽어주세요.txt" || { echo '읽어주세요.txt의 번호가 다릅니다.'; exit 1; }
force=()
if [ -n "$(git ls-remote "$url" "refs/tags/$tag")" ]; then
  # 이미 나간 배포판은 바꾸지 않는다. 배포판이 아직 만들어지지 않은 꼬리표만 '다시'로 옮길 수 있다
  code="$(curl -s -m 20 -o /dev/null -w '%{http_code}' "https://api.github.com/repos/jongcheol251-svg/akasha-far-light/releases/tags/$tag")"
  [ "$2" = 다시 ] && [ "$code" = 404 ] || { echo "이미 있는 꼬리표입니다: $tag (배포판 확인 $code)"; exit 1; }
  force=(--force)
fi
copy="$(mktemp -d)"
git init -q --bare --object-format=sha256 "$copy"
git -C "$root" fast-export main | git -C "$copy" fast-import --quiet
[ "$(git -C "$root" rev-list --count main)" = "$(git -C "$copy" rev-list --count main)" ] || { echo '이력의 수가 다릅니다.'; exit 1; }
all() { git -C "$1" -c core.autocrlf=false archive --format=tar --mtime='2000-01-01T00:00:00Z' 'main^{tree}' | sha256sum; }
[ "$(all "$root")" = "$(all "$copy")" ] || { echo '파일의 내용이 다릅니다.'; exit 1; }
git -C "$copy" tag "$tag" main
GIT_TERMINAL_PROMPT=0 git -C "$copy" push --atomic "$url" main
GIT_TERMINAL_PROMPT=0 git -C "$copy" push "${force[@]}" "$url" "refs/tags/$tag"
git -C "$copy" log -1 --format="올림: $tag  %s" main
rm -rf "$copy"
