# mkrel.sh: refresh the two package folders from the built images and write their checksums
B=/d/oneui_port; D=$B/release/OneUI9_OnePlusPad3; T=$B/release/test_adb; W=downloads/rel; mkdir -p $W $D/images $T/images
for X in $D $T; do for p in system system_ext; do ln -f $B/final/$p.img $X/images/$p.img; done; cp dist/install.ps1 dist/install.bat dist/restore_stock.bat dist/supported.txt dist/README.md $X/; cp $B/pad3/img/my_heytap.img $X/images/empty.img; cp $B/pad3/img/vbmeta.img $B/pad3/img/vbmeta_system.img $X/images/; done
ln -f $B/final/product.img $D/images/product.img; ln -f $B/finaladb/product.img $T/images/product.img
for p in system system_ext product empty vbmeta vbmeta_system; do (cd $D && sha256sum images/$p.img) > $W/$p.d & done; (cd $T && sha256sum images/product.img) > $W/product.t & wait
cat $W/{system,system_ext,product,empty,vbmeta,vbmeta_system}.d > $D/SHA256SUMS.txt; cat $W/{system,system_ext,empty,vbmeta,vbmeta_system}.d $W/product.t > $T/SHA256SUMS.txt
for p in system system_ext product; do [ "$(cut -c1-64 $W/$p.d)" = "$(cut -c1-64 $B/final/$p.sha)" ] && echo "ok $p" || echo "BAD $p"; done
[ "$(cut -c1-64 $W/product.t)" = "$(cut -c1-64 $B/finaladb/product.sha)" ] && echo "ok product adb" || echo BAD
