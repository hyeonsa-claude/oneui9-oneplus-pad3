# restore_stock.sh: put the OnePlus system back from D:\oneui_port\pad3\img. ERASES the tablet. Start with the tablet in fastbootd.
# Only touches what install_final.sh changed: vbmeta, system, system_ext, product, my_product, my_stock, user data.
set -eu; F=./tools/platform-tools-dl/platform-tools/fastboot.exe; I=D:/oneui_port/pad3/img
[ "$1" = YES-ERASE ] || exit 1
[ "$($F getvar is-userspace 2>&1 | head -1 | tr -d '\r')" = "is-userspace: yes" ] || { echo "not in fastbootd"; exit 1; }
for p in system system_ext product my_product my_stock; do $F resize-logical-partition ${p}_a 4096; done
for p in system system_ext product my_product my_stock; do $F flash ${p}_a $I/$p.img; done
$F flash vbmeta_a $I/vbmeta.img; $F flash vbmeta_system_a $I/vbmeta_system.img
$F format:f2fs metadata; $F erase userdata; $F reboot
