# campatch.sh <scripts> : Samsung Camera reads stream sizes from standard camera tags
set -e; cd /root/port; D=out/apps/cam_classes2.dex; f=$D/com/samsung/android/camera/core2/local/vendorkey/SemCameraCharacteristics.smali
[ -f out/semchar.orig ] || cp $f out/semchar.orig; cp out/semchar.orig $f
for k in Preview Picture; do sed -i "s/\"samsung.android.scaler.available${k}StreamConfigurations\"/\"android.scaler.availableStreamConfigurations\"/" $f; done
q=$D/com/samsung/android/camera/core2/maker/ProcessingPhotoMakerBase.smali; [ -f out/procmaker.orig ] || cp $q out/procmaker.orig; cp out/procmaker.orig $q; python3 -I $1/camproc.py $q
m=$D/com/samsung/android/camera/core2/maker/MakerBase.smali; [ -f out/makerbase.orig ] || cp $m out/makerbase.orig; cp out/makerbase.orig $m; python3 -I $1/campartial.py $m
v=$D/com/samsung/android/camera/core2/CamCapability.smali; [ -f out/camcap.orig ] || cp $v out/camcap.orig; cp out/camcap.orig $v; python3 -I $1/camvideo.py $v
k=$D/com/samsung/android/camera/core2/local/vendorkey; [ -f out/semreq.orig ] || cp $k/SemCaptureRequest.smali out/semreq.orig; [ -f out/semres.orig ] || cp $k/SemCaptureResult.smali out/semres.orig; cp out/semreq.orig $k/SemCaptureRequest.smali; cp out/semres.orig $k/SemCaptureResult.smali; python3 -I $1/camquiet.py $k
y=$D/y7/m.smali; [ -f out/cammute.orig ] || cp $y out/cammute.orig; cp out/cammute.orig $y; python3 -I $1/cammute.py $y
for t in jd/d b9/u y8/i n8/h; do o=out/$(basename $(dirname $t))_$(basename $t).orig; [ -f $o ] || cp $D/$t.smali $o; cp $o $D/$t.smali; done
z=$D/j9/e2.smali; [ -f out/camsize.orig ] || cp $z out/camsize.orig; cp out/camsize.orig $z; z2=$D/eg/a.smali; [ -f out/camapp.orig ] || cp $z2 out/camapp.orig; cp out/camapp.orig $z2; python3 -I $1/camsize.py $z $z2
rm -rf out/pcam; mkdir -p out/pcam; javac --release 17 -d out/pcam $1/javacam/com/samsung/android/camera/core2/Pad3Cam.java $(find $1/stubcam -name '*.java')
java -cp d8/r8.jar com.android.tools.r8.D8 --min-api 34 --release --output out/pcam out/pcam/com/samsung/android/camera/core2/Pad3Cam.class
java -cp "$(ls $PWD/tools/*.jar | tr '\n' ':')" com.android.tools.smali.baksmali.Main d -a 34 -o $D out/pcam/classes.dex
python3 -I $1/campro.py $D
grep -c '"android.scaler.availableStreamConfigurations"' $f
v=$(head -c 7 out/apps/cam.d/classes2.dex | tail -c 3); echo "dex $v"; api=34; [ $v = 035 ] && api=23; [ $v = 038 ] && api=27; [ $v = 039 ] && api=29
java -Xmx4g -cp "$(ls /root/port/tools/*.jar | tr '\n' ':')" com.android.tools.smali.smali.Main a -a $api -o out/cam2.dex $D
ls -l out/cam2.dex; head -c 8 out/cam2.dex | xxd
python3 -I $1/replace_entry.py s/system/system/priv-app/SamsungCamera/SamsungCamera.apk out/cam.apk classes2.dex out/cam2.dex; unzip -tq out/cam.apk; cp out/cam.apk $1/../downloads/cam.apk
