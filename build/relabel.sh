# restore SELinux labels that in-place edits dropped, from the original Samsung image; fail if any file stays unlabeled
cd /root/port; X=s/system_ext; mountpoint -q m/system_ext || mount -t erofs -o ro,loop /mnt/d/oneui_port/x710/system_ext.img m/system_ext
lab(){ getfattr -h -n security.selinux --only-values "$1" 2>/dev/null | tr -d '\0'; }
find $X ! -name .done -print0 | while IFS= read -r -d '' f; do [ -n "$(lab "$f")" ] && continue
  o="m/system_ext/${f#$X/}"; l=$(lab "$o"); [ -n "$l" ] || { echo "NO LABEL $f"; continue; }
  setfattr -h -n security.selinux -v "$l" "$f"; chown -h --reference="$o" "$f"; [ -L "$f" ] || chmod --reference="$o" "$f"; echo "relabeled $f $l"; done > out/relabel.txt
cat out/relabel.txt | head -20; ! grep -q 'NO LABEL' out/relabel.txt
