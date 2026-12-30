# snapshot only the shared audio queues of audioserver, 11 times, 1 s apart; stops audio if an amplifier turns on
D=/data/local/tmp/fmq; rm -rf $D; mkdir -p $D; H=$(pidof audioserver); st(){ dmesg | grep -c 'aw882xx_start_pa: start success'; }
grep -E ' rw-s .*(MessageQueue|dmabuf)' /proc/$H/maps | while read r x; do a=${r%-*}; b=${r#*-}; a=$((0x${a%???})); b=$((0x${b%???})); [ $((b-a)) -ge 2 ] && echo "$a $((b-a))"; done > $D/list
b=$(st); k=0; while [ $k -lt 7 ]; do
 [ "$(tinymix -D 0 2>/dev/null | grep -E 'aw_dev_[0-9]_switch' | grep -vc Disable) $(st)" = "0 $b" ] || { setprop ctl.stop audioserver; echo ABORT; exit 1; }
 while read a c; do dd if=/proc/$H/mem of=$D/$k.$a bs=4096 skip=$a count=$c 2>/dev/null; done < $D/list; k=$((k+1)); sleep 0.8; done
echo "queues: $(cat $D/list | tr '\n' ';') amps started now: $(($(st)-b))"; chmod -R 777 $D
