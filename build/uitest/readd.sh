# readd.sh <label regex> <package>: take a game off the gaming hub list and add it again. The app itself and its data stay.
. /data/local/tmp/ui.sh; W; L=$1; P=$2; pm path $P | head -1
lib(){ am start -n com.samsung.android.game.gamehome/.app.MainActivity >/dev/null 2>&1; for i in 1 2 3 4 5; do sleep 2; D; grep -q library_title_menu /data/local/tmp/u.t && return; grep -q 'content-desc="내 게임, 더보기' /data/local/tmp/u.t && { T '내 게임, 더보기'; sleep 2; return; }; input keyevent KEYCODE_BACK; done; }
input keyevent KEYCODE_BACK; sleep 1; lib; D
b=$(grep 'game_item_layout' /data/local/tmp/u.t | grep "content-desc=\"$L" | head -1 | sed -E 's/.*bounds="\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\]".*/\1 \2 \3 \4/'); echo "at $b"; set -- $b; [ $# = 4 ] || exit 1
x=$((($1+$3)/2)); y=$((($2+$4)/2)); input swipe $x $y $x $y 900; sleep 1; T '게이밍 허브에서 삭제' || exit 1; sleep 1; echo "== after remove"; S 12