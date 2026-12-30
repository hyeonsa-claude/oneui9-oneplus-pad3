# tapt.sh <text>: tap the item with this exact text, then print the screen's texts (runs on the tablet)
dd(){ uiautomator dump /sdcard/u.xml >/dev/null 2>&1; grep -oE "text=\"[^\"]+\"" /sdcard/u.xml | cut -d\" -f2 | tr "\n" "|" | cut -c1-900; echo; }
for t in "$@"; do uiautomator dump /sdcard/u.xml >/dev/null 2>&1; b=$(tr ">" "\n" < /sdcard/u.xml | grep -m1 "text=\"$t\"" | grep -oE "bounds=\"[^\"]+" | grep -oE "[0-9]+" | tr "\n" " "); [ -z "$b" ] && { echo "no item: $t"; continue; }; set -- $b; input tap $((($1+$3)/2)) $((($2+$4)/2)); sleep 3; echo "-- $t"; dd; done; rm -f /sdcard/u.xml
