# readd2.sh <label regex> <package>: second half of readd.sh: add the game again and look at the main screen
. /data/local/tmp/ui.sh; W; L=$1; P=$2; logcat -c
T 'library_title_menu'; sleep 1; T '게임 추가'; sleep 3; T "선택되지 않음, $L" || exit 1; sleep 1; echo "== selected"; S 40 | grep -E "$L|추가|완료|선택됨"
T '게이밍 허브에 추가' ; sleep 3; echo "== library"; S 20 | grep -E 'game_item_layout'
pm path $P | head -1; input keyevent KEYCODE_BACK; sleep 3; echo "== main"; S 10; screencap -p /sdcard/m.png
logcat -d | grep GameLauncher | grep -E "added as|result list|Gos|orderId" | tail -6 | cut -c1-220