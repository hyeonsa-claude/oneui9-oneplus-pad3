# Compile Samsung platform policy + OnePlus vendor policy the way init does.
cd /root/port; V=202404
S=s/system/system/etc/selinux; X=s/system_ext/etc/selinux; P=s/product/etc/selinux; W=o/vendor/etc/selinux; D=o/odm/etc/selinux
L="$S/plat_sepolicy.cil $S/mapping/$V.cil"
for f in $S/mapping/$V.compat.cil $X/system_ext_sepolicy.cil $X/mapping/$V.cil $X/mapping/$V.compat.cil $P/product_sepolicy.cil $P/mapping/$V.cil $W/plat_pub_versioned.cil $W/vendor_sepolicy.cil $D/odm_sepolicy.cil; do [ -f "$f" ] && L="$L $f" || echo "absent: $f"; done
mkdir -p out
secilc $L -m -M true -G -N -c 30 -o out/precompiled_sepolicy -f /dev/null >out/secilc.log 2>&1; echo "secilc exit=$?"
ls -l out/precompiled_sepolicy 2>/dev/null; head -40 out/secilc.log | cut -c1-240
