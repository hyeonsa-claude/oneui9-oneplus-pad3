# build_final.sh <scripts> <part>: images for the permanent install. Test hooks (root serial shell) removed, hidden duplicate files dropped.
set -eu
R=$1; cd /root/port; DBG=${3:-}; f=f$DBG; OUT=/mnt/d/oneui_port/final$DBG; mkdir -p $OUT $f
foot(){ n=$(stat -c %s $f/$1.img); size=$(( (n + n/80 + 4194304) / 4096 * 4096 )); [ -z "${2:-}" ] || size=$2
  python3 $R/avbtool.py add_hashtree_footer --image $f/$1.img --partition_name $1 --partition_size $size --hash_algorithm sha256 --algorithm SHA256_RSA4096 --key out/test.pem --do_not_generate_fec
  cp $f/$1.img $OUT/; (cd $f && sha256sum $1.img) | tee $OUT/$1.sha; stat -c '%s %n' $f/$1.img; }
case $2 in
system)
  # hard-link copy (fast, labels shared); every edited file is replaced, never written through, so the source tree stays as it was
  X=$f/sy; rm -rf $X; cp -al s/system $X; rm -rf $X/system/preload/ClipStudio $X/system/preload/GoodNotes $X/system/preload/LumaFusion
  sed 's/\r$//' $R/rmlist.txt | grep ' system/' > $f/rm.txt; K=$X/system/etc/apks_count_list.txt; cp -a $K $f/apks.txt
  while read -r pkg dir; do [ -d $X/system/${dir#system/} ] || { echo "missing $dir"; exit 1; }; rm -rf $X/system/${dir#system/}
    find $X/system/etc/permissions $X/system/etc/default-permissions $X/system/etc/sysconfig -name "*-$pkg.xml" -print -delete | sed 's#.*/##'; grep -v "/${dir#system/}/" $f/apks.txt > $f/apks2.txt; cat $f/apks2.txt > $f/apks.txt; done < $f/rm.txt
  rm $K; cp -a $f/apks.txt $K; [ "$(getfattr -n security.selinux --only-values $K)" = "$(getfattr -n security.selinux --only-values s/system/system/etc/apks_count_list.txt)" ]; diff s/system/system/etc/apks_count_list.txt $K | grep -c '^<' || true
  mkfs.erofs -zlz4hc -T1230768000 --mount-point=/ --exclude-path=.done $f/system.img $X > $f/system.log 2>&1
  fsck.erofs $f/system.img >/dev/null; foot system;;
product)
  # Samsung points the reset-protection storage at a partition this tablet does not have; without this line the vendor's own (real frp partition) applies
  X=$f/pr; rm -rf $X; cp -a s/product $X; B=$X/etc/build.prop; L=u:object_r:system_file:s0; sed -i '/^ro\.frp\.pst=\/dev\/block\/persistent$/d' $B; setfattr -n security.selinux -v "$L" $B; chown --reference=s/product/etc/build.prop $B; chmod --reference=s/product/etc/build.prop $B
  # the published image has no key of any PC and USB debugging off, like a normal tablet
  if [ -z "$DBG" ]; then rm -f $X/etc/security/adb_keys; sed -E 's/^persist\.sys\.usb\.config=.*/persist.sys.usb.config=mtp/' $B > $f/bp; cat $f/bp > $B; ! grep -nE 'adb|debuggable' $B; ! grep -rIlE 'YOUR_PC_NAME|YOUR_SERIAL' $X; fi
  diff s/product/etc/build.prop $B || true; [ "$(getfattr -n security.selinux --only-values $B)" = "$L" ]; ls -l $B
  mkfs.erofs -zlz4hc -T1230768000 --mount-point=/product --exclude-path=.done $f/product.img $X > $f/product.log 2>&1
  fsck.erofs $f/product.img >/dev/null; foot product 1556697088;;
system_ext)
  rm -rf $f/sx; cp -a s/system_ext $f/sx; X=$f/sx
  [ -n "$DBG" ] || rm -f $X/etc/init/pad3dbg.rc $X/bin/pad3dbg.sh
  # vold asks keystore2 for a Samsung-only value when it creates /data; keystore2 aborts and the boot waits for ever. Same answer (empty), without asking.
  python3 -I $R/voldpatch.py s/system/system/bin/vold $X/bin/vold_pad3; chown 0:2000 $X/bin/vold_pad3; chmod 755 $X/bin/vold_pad3; setfattr -n security.selinux -v u:object_r:vold_exec:s0 $X/bin/vold_pad3
  python3 -I $R/ntfs3gpatch.py o/system_ext/bin/ntfs-3g out/ntfs-3g; for t in ntfs-3g:sec_fuseblkd_untrusted_exec ntfsfix:fsck_exec mkntfs:system_file; do n=${t%%:*}; cp o/system_ext/bin/$n $X/$n; [ $n != ntfs-3g ] || cp out/ntfs-3g $X/$n; setfattr -b -x system.posix_acl_access $X/$n 2>/dev/null || true; chown 0:2000 $X/$n; chmod 755 $X/$n; setfattr -n security.selinux -v u:object_r:${t#*:}:s0 $X/$n; done
  { echo '# pad3: vold without the question to the missing Samsung security part'; sed 's#^service vold /system/bin/vold#service vold /system_ext/bin/vold_pad3#; s#^    class core$#    override\n    class core#' s/system/system/etc/init/vold.rc; } > $X/etc/init/pad3vold.rc
  printf '%s\n' '' '# this Samsung system has no update_verifier: tell the boot loader that the slot works, or it gives up after a few starts' 'on property:sys.boot_completed=1' '    exec_background u:r:shell:s0 shell shell -- /system/bin/service call android.hardware.boot.IBootControl/default 8' >> $X/etc/init/pad3vold.rc
  chown 0:0 $X/etc/init/pad3vold.rc; chmod 644 $X/etc/init/pad3vold.rc; setfattr -n security.selinux -v u:object_r:system_file:s0 $X/etc/init/pad3vold.rc; cat $X/etc/init/pad3vold.rc
  # parts that cannot work here: Tips needs a Samsung certificate, the three big trial apps were never included, the updater is gone
  rm -rf $X/pad3/preload/Tips $X/pad3/preload/ClipStudio $X/pad3/preload/GoodNotes $X/pad3/preload/LumaFusion; for a in Tips ClipStudio GoodNotes LumaFusion; do sed -i "\#/system/preload/$a/#d" $X/pad3/vpl_apks_count_list.txt; done; setfattr -n security.selinux -v "$(getfattr -n security.selinux --only-values s/system_ext/pad3/vpl_apks_count_list.txt)" $X/pad3/vpl_apks_count_list.txt
  python3 -I - $X/etc/init/pad3.rc <<'PY'
import sys,re
p=sys.argv[1]; s=open(p).read(); n=re.sub(r"# Samsung firmware updates are for another chipset[^\n]*\non property:sys\.boot_completed=1\n(?:    exec_background [^\n]*(?:wssyncmldm|soagent)\n)+","",s); assert n!=s and 'wssync' not in n
open(p,'r+').write(n); open(p,'r+').truncate(len(n.encode()))
PY
  # soagent must stay (it defines the shared cover permission) but must not look for updates; right after a wipe one early try does not stick
  printf '%s\n' '' '# the Samsung update agent stays off: its firmware is for another chipset' 'on property:sys.boot_completed=1' '    exec_background u:r:shell:s0 shell shell -- /system/bin/sh -c "for i in 1 2 3 4 5 6; do pm disable-user --user 0 com.sec.android.soagent; sleep 15; done"' >> $X/etc/init/pad3.rc
  C=$X/etc/selinux/system_ext_sepolicy.cil; L=$(getfattr -n security.selinux --only-values $C); grep -vE "$([ -n "$DBG" ] && echo NOTHING_TO_REMOVE || echo 'pad3dbg|pad3 debug domain|let the root helper')" $C > $f/c.cil; cat $f/c.cil > $C
  printf '%s\n' '(allow shell hal_bootctl_service (service_manager (find)))' '(allow shell hal_bootctl_default (binder (call)))' >> $C
  sed -n '1,$p' $X/etc/init/pad3test.rc | sed 's/^# TEST BUILDS ONLY.*/# this Samsung checker does not know the Pad 3 kernel/; s/^# no power-on sound.*/# no power-on sound/' > $f/t.rc; cat $f/t.rc > $X/etc/init/pad3test.rc
  [ "$(getfattr -n security.selinux --only-values $C)" = "$L" ]; [ -n "$DBG" ] || ! grep -rIl pad3dbg $X/etc $X/bin $X/pad3
  S=s/system/system/etc/selinux; P=s/product/etc/selinux; V=202404; M=$X/etc/selinux/mapping
  secilc -m -M true -G -N -c 30 -o $f/policy -f /dev/null $S/plat_sepolicy.cil $S/mapping/$V.cil $S/mapping/$V.compat.cil $C $M/$V.cil $M/$V.compat.cil $P/product_sepolicy.cil $P/mapping/$V.cil o/vendor/etc/selinux/plat_pub_versioned.cil o/vendor/etc/selinux/vendor_sepolicy.cil
  echo "policy ok"
  mkfs.erofs -zlz4hc -T1230768000 --mount-point=/system_ext --exclude-path=.done $f/system_ext.img $X > $f/ext.log 2>&1
  fsck.erofs $f/system_ext.img >/dev/null; foot system_ext 1991708672
  echo "unlabeled $(find $X ! -name .done -print0 | xargs -0 getfattr -h -n security.selinux 2>&1 >/dev/null | grep -c 'No such attribute')"; diff -rq --no-dereference s/system_ext $f/sx || true;;
esac
echo "DONE $2"
