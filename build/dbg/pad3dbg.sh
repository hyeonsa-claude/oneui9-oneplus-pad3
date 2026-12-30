#!/system/bin/sh
# TEST BUILDS ONLY
G=/config/usb_gadget/pad3dbg
say(){ echo "pad3dbg: $*" > /dev/kmsg; log -t pad3dbg "$*"; }
bind(){
  U=$(ls /sys/class/udc 2>/dev/null | head -n 1); [ -n "$U" ] || return 1
  if [ ! -d $G ]; then
    mkdir $G || return 1
    echo 0x1d6b > $G/idVendor; echo 0x0105 > $G/idProduct; echo 0xEF > $G/bDeviceClass; echo 2 > $G/bDeviceSubClass; echo 1 > $G/bDeviceProtocol
    mkdir -p $G/strings/0x409 $G/configs/c.1/strings/0x409 $G/functions/acm.dbg $G/functions/acm.sh
    echo pad3dbg > $G/strings/0x409/serialnumber
    echo pad3dbg > $G/strings/0x409/manufacturer
    echo pad3dbg > $G/strings/0x409/product
    echo log > $G/configs/c.1/strings/0x409/configuration
    ln -s $G/functions/acm.dbg $G/configs/c.1/f1
    ln -s $G/functions/acm.sh $G/configs/c.1/f2
  fi
  echo "$U" > $G/UDC
}
case "$1" in
log)
  for f in soc-core.c soc-component.c dd.c; do echo "file $f +p" > /proc/dynamic_debug/control 2>/dev/null; done
  n=0; until bind; do n=$((n+1)); [ $n -gt 600 ] && { say "no udc"; exit 1; }; sleep 0.2; done
  T=/dev/ttyGS$(cat $G/functions/acm.dbg/port_num)
  n=0; until [ -c "$T" ] || [ $n -gt 50 ]; do n=$((n+1)); sleep 0.1; done
  stty -F "$T" raw -echo 2>/dev/null
  say "serial log on $T"
  T2=/dev/ttyGS$(cat $G/functions/acm.sh/port_num)
  stty -F "$T2" raw -echo 2>/dev/null
  while :; do sh < "$T2" > "$T2" 2>&1; sleep 1; done &
  while :; do dmesg -w > "$T" 2>/dev/null; sleep 1; done &
  until [ -S /dev/socket/logdr ]; do sleep 0.5; done
  while :; do logcat -b all -v threadtime > "$T" 2>/dev/null; sleep 1; done &
  wait ;;
dog)
  t=0
  while [ $t -lt 7200 ]; do
    sleep 10; t=$((t+10))
    if [ "$(getprop sys.boot_completed)" = 1 ]; then
      say "boot completed after ${t}s, handing usb to adb"; sleep 5
      stop pad3dbg; echo > $G/UDC; setprop sys.usb.config none; sleep 2; setprop sys.usb.config adb
      ( n=0; while [ $n -lt 25 ]; do sleep 1; n=$((n+1)); [ "$(cat /sys/class/udc/*/state)" = configured ] && { say "adb usb configured after ${n}s"; exit; }; done
        say "adb usb failed (config=$(getprop sys.usb.config) state=$(getprop sys.usb.state) ready=$(getprop sys.usb.ffs.ready)), back to serial"
        echo > /config/usb_gadget/g1/UDC; start pad3dbg ) &
      # root command queue for adb: only the shell user can write here
      Q=/data/local/tmp/pad3q; mkdir -p $Q; chown 2000:2000 $Q; chmod 700 $Q
      while :; do for c in $Q/*.cmd; do [ -f "$c" ] || continue; mv "$c" "$c.run"; sh "$c.run" > "$c.tmp" 2>&1; chown 2000:2000 "$c.tmp"; mv "$c.tmp" "${c%.cmd}.out"; rm -f "$c.run"; done; sleep 0.3; done
    fi
    S=$(getprop pad3.stage); A=$(getprop sys.usb.state)
    say "t=$t stage=${S:-init} usb=$A apexd=$(getprop apexd.status) case=$(getprop ro.casefolding.adjusted) ks=$(getprop keystore.module_hash.sent) od=$(getprop odsign.verification.done) vold=$(getprop init.svc.vold) ks2=$(getprop init.svc.keystore2) sf=$(getprop init.svc.surfaceflinger) zy=$(getprop init.svc.zygote)"
    [ -e /dev/pad3hold ] && continue
    L=480
    [ $t -ge $L ] && break
    C=$(getprop sys.system_server.start_count); [ "${C:-0}" -ge 5 ] && { say "system_server started $C times"; S=ssloop; break; }
  done
  R="pad3-${S:-init}-a$(getprop apexd.status | cut -c1-5)-c$(getprop ro.casefolding.adjusted)-k$(getprop keystore.module_hash.sent | cut -c1)-o$(getprop odsign.verification.done)"
  say "hang watchdog: rebooting, reason $R"
  setprop sys.powerctl "reboot,$R"
  sleep 40; echo b > /proc/sysrq-trigger ;;
esac
