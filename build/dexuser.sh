# dexuser.sh <services.jar on PC>: compile on the running One UI without root, pull and verify (use when the installed build has no root shell)
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; T=/data/local/tmp
$A push "$(cygpath -m "$1")" $T/new_services.jar | tail -1 | cut -c1-90; $A push scripts/dbg/dxu.sh $T/dxu.sh >/dev/null; timeout 80 $A shell sh $T/dxu.sh
for f in odex vdex art; do $A pull $T/oat/services.$f downloads/services.$f | tail -1 | cut -c1-80; done; $A shell rm -rf $T/oat $T/new_services.jar $T/dxu.sh
python -I scripts/oatsha.py "$(cygpath -m "$1")" downloads/services.odex || exit 1
printf '%s  services.jar\n%s  cam.apk\n' $(md5sum < "$1" | cut -c1-32) $(grep cam.apk downloads/oat.md5 | cut -c1-32) > downloads/oat.md5; cat downloads/oat.md5
