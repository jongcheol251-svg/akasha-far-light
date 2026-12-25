# 비교표를 다시 뽑는다
E="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"; H=$(cd "$(dirname "$0")" && pwd -W); T=$(mktemp -d)
for m in ${@:-A B C D talk choice fight relic title}; do h=1390; [ $m = choice ] && h=940
"$E" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$(cygpath -w $T/$m)" --window-size=1400,$h --virtual-time-budget=4000 --screenshot="$H/../compare_$m.png" "file:///${H// /%20}/sheet.html?m=$m" >/dev/null 2>&1 & done; wait
