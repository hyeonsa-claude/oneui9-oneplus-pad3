# Rebuild only system_ext and emit the changed tail of the DSU zip. Usage: build_ext.sh <scripts> <n>
set -eu
R=$1; N=$2; cd /root/port; W=img; X=s/system_ext; OUT=/mnt/d/oneui_port/build$N; mkdir -p $OUT
put(){ mkdir -p $(dirname $X/$2); cp $1 $X/$2; case $2 in *.so|*.jar|*.apk|*.odex|*.vdex|*.art|*/cameraserver|*/audioserver) ;; *) sed -i 's/\r$//' $X/$2;; esac; chown $3 $X/$2; chmod $4 $X/$2; setfattr -n security.selinux -v "u:object_r:$5:s0" $X/$2; }
for f in pad3.rc pad3usb.rc pad3test.rc pad3dbg.rc; do put $R/dbg/$f etc/init/$f 0:0 644 system_file; done
put $R/dbg/pad3dbg.sh bin/pad3dbg.sh 0:2000 755 system_file; sh -n $X/bin/pad3dbg.sh
put out/libc_zero.so lib64/pad3/libc.so 0:0 644 system_lib_file
setfattr -n security.selinux -v u:object_r:system_lib_file:s0 $X/lib64/pad3; chmod 755 $X/lib64/pad3
put out/services.jar pad3/services.jar 0:0 644 system_file
setfattr -n security.selinux -v u:object_r:system_file:s0 $X/pad3; chmod 755 $X/pad3
mkdir -p $X/pad3/syslib; ln -sfn /system_dlkm/lib/modules $X/pad3/syslib/modules
for f in $X/pad3/syslib $X/pad3/syslib/modules; do setfattr -h -n security.selinux -v u:object_r:system_lib_file:s0 $f; done
python3 -I $R/amc.py o/odm/etc/audio/audio_module_config_primary.xml out/amc.xml; ! grep -qE 'spatializer|INT_24_BIT' out/amc.xml
sed -E '/aw_dev_[0-9]_switch/s/value="Enable"/value="Disable"/' o/odm/etc/mixer_paths.xml > out/mixer_paths.xml; ! grep -qE 'aw_dev_[0-9]_switch" value="Enable"' out/mixer_paths.xml
# speakers are unlocked only after spkall.sh passed and wrote this file
[ ! -f $R/dbg/speakers_ok ] || cp o/odm/etc/mixer_paths.xml out/mixer_paths.xml
put out/mixer_paths.xml pad3/mixer_paths.xml 0:0 644 vendor_configs_file
# Samsung's photo, gallery and motion photo apps ask for Samsung's AAC codec by name: another name for the standard one
put $1/dbg/swcodecs.xml pad3/swcodecs.xml 0:0 644 system_file
put $R/../downloads/camera-feature.xml pad3/camera-feature.xml 0:0 644 system_file
cp out/cam.apk $X/pad3/cam.apk; chown 0:0 $X/pad3/cam.apk; chmod 644 $X/pad3/cam.apk; setfattr -n security.selinux -v u:object_r:system_file:s0 $X/pad3/cam.apk
FC=$X/etc/selinux/system_ext_file_contexts; grep -q themecenter $FC || printf '\n/data/overlays(/.*)? u:object_r:themecenter_data_file:s0\n/data/overlays/jsonfiles(/.*)? u:object_r:themecenter_sensitive_data_file:s0\n/data/overlays/preferences(/.*)? u:object_r:themecenter_sensitive_data_file:s0\n' >> $FC
grep -q aasa $FC || printf '/data/system/\\.aasa/databases(/.*)? u:object_r:sec_pass_data_file:s0\n' >> $FC
grep -q app_fonts $FC || printf '/data/app_fonts(/.*)? u:object_r:app_fonts_data_file:s0\n' >> $FC
mkdir -p out/pw $X/pad3/sku_sun; python3 -I $1/pwmerge.py . out/pw
for f in passwd group; do put out/pw/$f pad3/$f 0:0 644 vendor_configs_file; done
setfattr -h -n security.selinux -v u:object_r:vendor_configs_file:s0 $X/pad3/sku_sun
for f in o/vendor/etc/audio/sku_sun/*; do put $f pad3/sku_sun/$(basename $f) 0:0 644 vendor_configs_file; done
put s/system/system/etc/audio_effects.xml pad3/sku_sun/audio_effects_sec.xml 0:0 644 vendor_configs_file
python3 -I $1/patch_apk.py s/system/system/priv-app/SamsungDeviceHealthManagerService/SamsungDeviceHealthManagerService.apk out/sdhms.apk 'Lj5/d4;->X([I)V' 'Lj5/d4;->Y([I)V' 'Lj5/d4;->h0([I)V' 'Lj5/d4;->s0()V' 'Lj5/d4;->t0()V' 'Lj5/d4;->n(Z)V' 'Lj5/d4;->I(I)V' 'Lj5/d4;->j0(III)V' 'Lj5/x3;->b(Le2/f;)V'
put out/sdhms.apk pad3/sdhms.apk 0:0 644 system_file
python3 -I $1/vechip.py s/system/system/app/VideoEditorLite_Dream_N/VideoEditorLite_Dream_N.apk out/vedit.apk; put out/vedit.apk pad3/vedit.apk 0:0 644 system_file
put out/amc.xml pad3/audio_module_config_primary.xml 0:0 644 vendor_configs_file
rm -f $X/pad3/no_feature.xml
# Dolby: Samsung's processor is in the system image but its tuning file is only in Samsung's vendor image; same length path into this partition
put s/vendor/etc/dolby/dax-default.xml etc/dolby/default.xml 0:0 644 vendor_configs_file; chmod 755 $X/etc/dolby; setfattr -n security.selinux -v u:object_r:vendor_configs_file:s0 $X/etc/dolby
python3 -I - s/system/system/lib64/libprofileparamstorage.so out/libprofileparamstorage.so <<'P'
import sys
b=open(sys.argv[1],'rb').read(); o,n=b'/vendor/etc/dolby/dax-default.xml',b'/system_ext/etc/dolby/default.xml'
assert len(o)==len(n) and b.count(o)==1; open(sys.argv[2],'wb').write(b.replace(o,n))
P
put out/libprofileparamstorage.so lib64/pad3/libprofileparamstorage.so 0:0 644 system_lib_file
# compiled files must belong to exactly the jar/apk in this build
(cd out && md5sum -c $R/../downloads/oat.md5) || { echo "STALE COMPILED FILES: run dexopt.sh again"; exit 1; }
python3 -I $R/oatsha.py out/services.jar $R/../downloads/services.odex || { echo "STALE COMPILED FILES"; exit 1; }
for f in services SamsungCamera; do for e in odex vdex; do put $R/../downloads/$f.$e pad3/$f.$e 0:0 644 system_file; done; done
put $R/../downloads/services.art pad3/services.art 0:0 644 system_file
for m in -1 0 2048 4096 6144 8192; do e=$m; [ $m = -1 ] && e=4096; echo "/dev/block/zram0 none swap defaults zramsize=$(((8192+e)*1048576))" > out/fstab.zram; put out/fstab.zram pad3/fstab.zram.$m 0:0 644 system_file; done; rm -f $X/pad3/fstab.zram
put $R/dbg/touchpanel.kl usr/keylayout/touchpanel.kl 0:0 644 system_file
# the pen also registers a full HID keyboard, which hides the on-screen keyboard; its layout has no letter keys
put $R/dbg/keylayout/Vendor_22d9_Product_386a.kl usr/keylayout/Vendor_22d9_Product_386a.kl 0:0 644 system_file
for d in usr usr/keylayout; do chmod 755 $X/$d; setfattr -n security.selinux -v u:object_r:system_file:s0 $X/$d; done
# parts of a Samsung tablet that are not here: Bluetooth S Pen (Air actions), wake-word chip firmware
sed -E -e '/BIOAUTH_CONFIG_FINGERPRINT_FEATURES|COMMON_CONFIG_BLE_SPEN_SPEC|COMMON_SUPPORT_BLE_SPEN|BIXBY_CONFIG_CUSTOM_FIRMWARE|BIXBY_SUPPORT_BIXBYKWD|BIXBY_SUPPORT_CUSTOM_WAKEUP/d' -e 's/, unbundled_spec=remote//' -e 's#^</SecFloatingFeatureSet>#    <SEC_FLOATING_FEATURE_SYSTEM_SUPPORT_ENHANCED_PROCESSING>TRUE</SEC_FLOATING_FEATURE_SYSTEM_SUPPORT_ENHANCED_PROCESSING>\n&#' s/system/system/etc/floating_feature.xml > out/floating_feature.xml; put out/floating_feature.xml pad3/floating_feature.xml 0:0 644 system_file
! grep -qE 'BLE_SPEN|BIXBYKWD|unbundled_spec' out/floating_feature.xml
echo '<permissions/>' > out/empty.xml; put out/empty.xml pad3/empty.xml 0:0 644 system_file
# this chip calls itself SM8750P; Samsung's Smart View and video libraries only know SM8750 (no HEVC, low bitrate): they read a name of our own instead, same length
python3 -I - s/system/system/lib64 out/nl <<'P'
import sys,os
S,O=sys.argv[1:]; os.makedirs(O,exist_ok=True)
for n in ('libremotedisplay_wfd.so','libveframework.videoeditor.samsung.so'):
    b=open(S+'/'+n,'rb').read(); o=b'\0ro.soc.model\0'; assert b.count(o)==1,n; open(O+'/'+n,'wb').write(b.replace(o,b'\0ro.pad3.chip\0'))
P
# flashlight: 5 steps in One UI, 4 in this flash
python3 -I $R/torchpatch.py s/system/system/bin/cameraserver out/cameraserver; put out/cameraserver pad3/cameraserver 0:2000 755 cameraserver_exec
python3 -I $R/asrvpatch.py s/system/system/bin/audioserver out/audioserver.1; python3 -I $R/standbypatch.py out/audioserver.1 out/audioserver; put out/audioserver pad3/audioserver 0:2000 755 audioserver_exec
# buffer sizes as the OnePlus audio HAL reports them
python3 -I $R/halpatch.py s/system/system/lib64/libaudiohal@aidl.so out/libaudiohal@aidl.so; put out/libaudiohal@aidl.so lib64/pad3/libaudiohal@aidl.so 0:0 644 system_lib_file
# call sounds stay on a connected LE Audio headset when the app has not picked a device
python3 -I $R/enginepatch.py s/system/system/lib64/libaudiopolicyenginedefault.so out/libaudiopolicyenginedefault.so; put out/libaudiopolicyenginedefault.so lib64/pad3/libaudiopolicyenginedefault.so 0:0 644 system_lib_file
# edge panel: offer full screen, split screen and pop-up without Good Lock. launcher.odex/.vdex: dbg/dxl.sh run on the tablet with this apk
python3 -I $R/edgepatch.py s/system/system/priv-app/TouchWizHome_2017/TouchWizHome_2017.apk out/home1.apk; python3 -I $R/edgelabel.py out/home1.apk out/launcher.apk
put out/launcher.apk pad3/launcher.apk 0:0 644 system_file; for e in odex vdex; do put $R/../downloads/launcher.$e pad3/launcher.$e 0:0 644 system_file; done; python3 -I $R/oatsha.py out/launcher.apk $X/pad3/launcher.odex
mkdir -p out/nl; python3 -I $R/nolookup.py s/system/system/lib64 out/nl; for f in out/nl/*.so; do put $f lib64/pad3/$(basename $f) 0:0 644 system_lib_file; done
python3 -I $R/pwrapk.py s/product/overlay/framework-res__gts9wifixx__auto_generated_rro_product.apk out/fwrro.apk; put out/fwrro.apk pad3/fwrro.apk 0:0 644 system_file
# settings names only OnePlus libraries read; unregistered names made every program log a denied access
PC=$X/etc/selinux/system_ext_property_contexts; sed -i '/^# pad3 names/,/^# pad3 names end/d' $PC; [ -z "$(tail -c1 $PC)" ] || echo >> $PC
{ echo '# pad3 names'; for n in persist.sys.oplus.swordfish_zlib ro.oplus.vpp.wechatsr.enable ro.oplus.image.my_engineering.type ro.oplus.audio.aidl_volume ro.sys.engineering.pre ro.build.release_type persist.sys.assert.panic persist.camera.assert.panic vendor.dolby.dap.param.tee vendor.dolby.mi.metadata.log ro.pad3.chip; do ! grep -qE "^$n[[:space:]]" s/system/system/etc/selinux/plat_property_contexts o/vendor/etc/selinux/vendor_property_contexts || exit 1; echo "$n u:object_r:build_prop:s0 exact string"; done; echo '# pad3 names end'; } >> $PC
C=$X/etc/selinux/system_ext_sepolicy.cil
python3 -I - $C $R/dbg/pad3.cil <<'P'
import sys,re
c,n=sys.argv[1:]; s=open(c,encoding='utf8').read(); s=re.sub(r';; pad3 fixes begin.*?;; pad3 fixes end\n','',s,flags=re.S)
open(c,'w',encoding='utf8',newline='\n').write(s.rstrip()+'\n;; pad3 fixes begin\n'+open(n,encoding='utf8').read().replace('\r','')+';; pad3 fixes end\n')
P
# default sounds: Samsung names them in its vendor image; without them the alarm tone was empty (shown as silent, but another tone rang)
# pad3 identity: the system is Galaxy Tab S9 (SM-X710) firmware, but brand/manufacturer/device fell back to OnePlus vendor values
sed -i '/^# pad3 identity/,/^# pad3 identity end/d' $X/etc/build.prop
printf '%s\n' '# pad3 identity' ro.product.brand=samsung ro.product.manufacturer=samsung ro.product.model=SM-X710 ro.product.name=gts9wifixx ro.product.device=gts9wifi ro.build.product=gts9wifi ro.pad3.chip=SM8750 wlan.wfd.hdcp=disable ro.config.ringtone=Galaxy_Bells.ogg ro.config.notification_sound=Spaceline.ogg ro.config.alarm_alert=Homecoming.ogg ro.config.media_sound=Media_preview_Over_the_horizon.ogg ro.config.ringtone_2=Atomic_Bell.ogg ro.config.notification_sound_2=Signal.ogg '# pad3 identity end' >> $X/etc/build.prop
S=s/system/system/etc/selinux; P=s/product/etc/selinux; V=202404; M=$X/etc/selinux/mapping
secilc -m -M true -G -N -c 30 -o out/policy$N -f /dev/null $S/plat_sepolicy.cil $S/mapping/$V.cil $S/mapping/$V.compat.cil $C $M/$V.cil $M/$V.compat.cil $P/product_sepolicy.cil $P/mapping/$V.cil o/vendor/etc/selinux/plat_pub_versioned.cil o/vendor/etc/selinux/vendor_sepolicy.cil
echo "policy ok"
bash $R/relabel.sh || { echo "UNLABELED FILES"; exit 1; }
[ -z "${FAST:-}" ] || { echo "TREE READY"; exit 0; }  # build_final.sh makes the images
mkfs.erofs -zlz4hc -T1230768000 --mount-point=/system_ext --exclude-path=.done $W/system_ext.img $X > out/mk$N.log 2>&1
fsck.erofs $W/system_ext.img > /dev/null
n=$(stat -c %s $W/system_ext.img); size=$(( (n + n/80 + 4194304) / 4096 * 4096 ))
# same size as the partition already on the tablet, so it can be replaced in place without losing user data (swap.sh)
keep=1991708672; if [ $size -le $((keep + 4194304)) ] && [ $n -le $((keep - n/100)) ]; then size=$keep; else echo "LARGER THAN INSTALLED PARTITION: full install needed"; fi
python3 $R/avbtool.py add_hashtree_footer --image $W/system_ext.img --partition_name system_ext --partition_size $size --hash_algorithm sha256 --algorithm SHA256_RSA4096 --key out/test.pem --do_not_generate_fec
# zip records access times; keep the ones of the copy already on the tablet or the prefix no longer matches
touch -a -d @1798501601 $W/system.img; touch -a -d @1798501616 $W/product.img
rm -f $W/*.zip; (cd $W && zip -0 -q t.zip system.img product.img system_ext.img)
off=$(python3 -I -c "import zipfile;print(zipfile.ZipFile('$W/t.zip').getinfo('system_ext.img').header_offset)")
tail -c +$((off+1)) $W/t.zip > $OUT/tail.bin; echo $off > $OUT/offset.txt
head -c $off $W/t.zip | sha256sum | cut -d' ' -f1 > out/prefix_new & sha256sum $W/t.zip | cut -d' ' -f1 > $OUT/full.sha & wait
grep -q ^7d441e81 out/prefix_new || { echo "PREFIX CHANGED"; exit 1; }
echo "offset $off prefix $(cat out/prefix_new)"; ls -l $OUT; cat $OUT/full.sha
