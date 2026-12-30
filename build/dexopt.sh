# compile the patched services.jar and camera for this boot image; results in /data/local/tmp/oat
SP=$(pidof system_server); [ -n "$SP" ] || SP=$(pidof adbd)  # adbd when the framework is stopped
D=/data/local/tmp/oat; rm -rf $D; mkdir -p $D; exec > $D/log 2>&1
. /dev/null; for v in BOOTCLASSPATH DEX2OATBOOTCLASSPATH; do l=$(tr '\0' '\n' < /proc/${SP}/environ | grep "^$v="); [ -n "$l" ] && export "$l"; done;
tr '\0' '\n' < /proc/${SP}/environ | grep -E "ANDROID_(ROOT|DATA|ART_ROOT|I18N_ROOT|TZDATA_ROOT)=" > $D/env; while read l; do export "$l"; done < $D/env
F=/system/framework; J=/system/priv-app/SamsungCamera/SamsungCamera.apk
o(){ n=$1; x=$2; c=$3; shift 3; t=$(date +%s); /apex/com.android.art/bin/dex2oat64 --dex-file=${SRC:-$x} --dex-location=$x --oat-file=$D/$n.odex --output-vdex=$D/$n.vdex --instruction-set=arm64 --instruction-set-variant=generic --class-loader-context="$c" --runtime-arg -Xbootclasspath:$BOOTCLASSPATH --boot-image=/system/framework/boot.art:/system/framework/boot-framework-adservices.art --runtime-arg -Xms64m --runtime-arg -Xmx1024m --android-root=/system --compilation-reason=prebuilt -j6 "$@"; echo "$n rc=$? $(( $(date +%s)-t ))s"; }
[ -f /data/local/tmp/new_services.jar ] && SRC=/data/local/tmp/new_services.jar
o services $F/services.jar "PCL[$F/com.android.location.provider.jar:$F/knoxanalyticssdk.jar:$F/mcfsdk.jar:$F/uibc_java.jar]" --compiler-filter=speed --app-image-file=$D/services.art
SRC=; [ -f /data/local/tmp/new_cam.apk ] && SRC=/data/local/tmp/new_cam.apk; E=/system_ext/framework; o SamsungCamera $J "PCL[]{PCL[$F/semextendedformat.jar]#PCL[$F/secimaging.jar]#PCL[$E/androidx.window.extensions.jar]#PCL[$E/androidx.window.sidecar.jar]#PCL[$F/worker_wrapper_compat.jar]}" --compiler-filter=speed
chmod -R a+rX $D; ls -l $D; echo ALLDONE
