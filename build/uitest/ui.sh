# ui.sh: small helpers to read and tap the screen by text
W(){ input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard; }
D(){ uiautomator dump /sdcard/u.xml >/dev/null 2>&1; tr '>' '\n' < /sdcard/u.xml > /data/local/tmp/u.t; rm -f /sdcard/u.xml; }
# T <regex>: tap the centre of the first node whose text, description or id matches
T(){ D; b=$(grep -E "(text|content-desc|resource-id)=\"[^\"]*($1)" /data/local/tmp/u.t | head -1 | sed -E 's/.*bounds="\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\]".*/\1 \2 \3 \4/'); set -- $b; [ $# = 4 ] || { echo "no match"; return 1; }; input tap $((($1+$3)/2)) $((($2+$4)/2)); echo "tap $b"; }
S(){ D; sed -nE 's/.* text="([^"]*)" resource-id="([^"]*)".*content-desc="([^"]*)".*checked="([a-z]*)".*bounds="([^"]*)".*/\1|\2|\3|\4|\5/p' /data/local/tmp/u.t | grep -vE '^\|[^|]*\|\|' | head -${1:-40}; }