# kr.sh: put the Korean settings and the Samsung app bundle into system_ext/pad3
set -eu; cd /root/port; P=s/system_ext/pad3; rm -rf $P/prism $P/optics $P/preload; cp -a csc/x_prism $P/prism; cp -a csc/x_optics $P/optics
# other countries' stores and apps
for d in $P/prism/preload/*; do [ $(basename $d) = KOO ] || rm -r $d; done; rm -rf $P/prism/app/MyGalaxy $P/prism/priv-app/suframa-notification
rm -f $P/prism/etc/init/init.rc
# this list would delete the Korean voice again; the firmware offers no other one
K=$P/prism/etc/carriers/single/KOO/enforcedeletepackage.txt; L=$(getfattr -n security.selinux --only-values $K | tr -d '\0'); sed -i '/SamsungTTSVoice_ko_KR/d; 1s/.*/64/' $K; setfattr -n security.selinux -v "$L" $K; ! grep -q ko_KR $K
cp -a s/system/system/preload $P/preload
for f in /mnt/d/oneui_port/csc/apps/*.apk; do n=$(basename $f .apk); mkdir -p $P/preload/$n; cp $f $P/preload/$n/$n.apk; chmod 644 $P/preload/$n/$n.apk; done
find $P/preload -type d -exec chmod 755 {} +; chown -R 0:0 $P/preload; (cd $P/preload; ls -d */*.apk | sed 's#^#/system/preload/#' | sort) > $P/vpl_apks_count_list.txt; chmod 644 $P/vpl_apks_count_list.txt
find $P/preload -print0 | xargs -0 setfattr -h -n security.selinux -v u:object_r:system_file:s0; setfattr -n security.selinux -v u:object_r:system_file:s0 $P/vpl_apks_count_list.txt
cat $P/vpl_apks_count_list.txt; du -sm $P/*/ | sort -n | tail -4; for i in prism prism/etc/carriers prism/HWRDB/data optics optics/configs optics/configs/carriers/single/KOO preload; do echo "$i $(getfattr -h -n security.selinux --only-values $P/$i | tr -d '\0')"; done
