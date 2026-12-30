cd /root/port; mkdir -p /tmp/vs; for i in system system_ext product; do mkdir -p /tmp/vs/$i; mount -o ro,loop f/$i.img /tmp/vs/$i; done
while read -r p d; do d=$(echo $d | tr -d '\r'); [ -e /tmp/vs/system/$( [ "${d#system/}" != "$d" ] && echo system/${d#system/} ) ] && case $d in system/*) echo "STILL $d";; esac; done < $1/rmlist.txt
grep -rIlE 'YOUR_PC_NAME|YOUR_SERIAL' /tmp/vs/product /tmp/vs/system_ext /tmp/vs/system/system/etc 2>/dev/null | head; find /tmp/vs -name 'adb_keys*' -o -name 'pad3dbg*' -o -name '.done' | head; ls /tmp/vs/system_ext/pad3/preload | wc -l; wc -l < /tmp/vs/system_ext/pad3/vpl_apks_count_list.txt; find /tmp/vs/system_ext -empty | head
for i in system system_ext product; do umount /tmp/vs/$i; done
