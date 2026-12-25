# 시안을 PNG로 다시 뽑는다: bash shoot.sh [A B C D]
E="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"; H=$(cd "$(dirname "$0")" && pwd -W); T=$(mktemp -d)
for s in ${@:-A B C D}; do (for n in talk choice fight relic title; do
"$E" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$(cygpath -w $T/$s)" --window-size=1280,720 --virtual-time-budget=4000 --screenshot="$H/../shots/${s}_$n.png" "file:///${H// /%20}/mock.html?s=$s&n=$n" >/dev/null 2>&1; done) & done; wait
