# pack12.sh <version>: package folders, zip, split and checksums
set -e; V=$1; R=/d/oneui_port/release; N=OneUI9_OnePlusPad3_OPD2415_17.0.0.103_v$V.zip; S=$R/split${V//./}
bash scripts/mkrel.sh; ! [ -e "$R/$N" ]; mkdir -p $S; python -I scripts/mkzip.py D:/oneui_port/release/OneUI9_OnePlusPad3 "D:/oneui_port/release/$N"
split -b 2000000000 -d -a 3 --numeric-suffixes=1 "$R/$N" "$S/$N."; cp dist/join.bat $S/
(sha256sum "$R/$N" | cut -c1-64 > downloads/zip.sha) & (cd $S; for f in *.zip.0*; do sha256sum $f > /tmp/h.${f##*.} & done; wait); wait
(echo "$(cat downloads/zip.sha) *$N"; cat /tmp/h.0*) > $S/SHA256SUMS.txt; rm -f /tmp/h.0*; cat $S/SHA256SUMS.txt; echo PACKED
