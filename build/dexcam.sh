# dexcam.sh: precompile downloads/cam.apk on the tablet (no root needed); the camera falls back to slow start if this does not match
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; T=/data/local/tmp
$A push "$(cygpath -m "$PWD/downloads/cam.apk")" $T/new_cam.apk >/dev/null; $A push scripts/dbg/dxc.sh $T/dxc.sh >/dev/null; $A shell sh $T/dxc.sh; for f in odex vdex; do $A pull $T/oatc/SamsungCamera.$f downloads/SamsungCamera.$f >/dev/null; done; $A shell rm -rf $T/oatc $T/new_cam.apk $T/dxc.sh
python -I scripts/oatsha.py downloads/cam.apk downloads/SamsungCamera.odex && sed -i "s/^[0-9a-f]*  cam.apk/$(md5sum < downloads/cam.apk | cut -c1-32)  cam.apk/" downloads/oat.md5
