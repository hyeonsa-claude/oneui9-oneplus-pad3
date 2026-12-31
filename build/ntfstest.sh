# ntfstest.sh: diagnostic build only. Virtual USB disk with NTFS: connect, write, read, unplug, check.
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
$A shell 'logcat -c; sm set-virtual-disk true; sleep 3; sm partition $(sm list-disks | head -1) public; sleep 4'
V=$($A shell sm list-volumes public | tr -d '\r' | awk '/^public:/{print $1}'); echo "volume $V"; [ -n "$V" ] || exit 1
$A shell "sm unmount $V; sleep 1"; bash scripts/q.sh 15 <<E
dd if=/data/local/tmp/nt/n.img of=/dev/block/vold/$V bs=1048576 2>&1 | tail -1; sync
E
$A shell "sm mount $V; sleep 3; sm list-volumes public; mount | grep -iE 'fuseblk' | cut -c1-200; U=\$(sm list-volumes public | cut -d' ' -f3); echo hello > /storage/\$U/한글test.txt; ls -la /storage/\$U; cat /storage/\$U/한글test.txt; dd if=/dev/zero of=/storage/\$U/big bs=1048576 count=30 2>&1 | tail -1; sm unmount $V; sleep 1; sm mount $V; sleep 3; ls -l /storage/\$U; pidof ntfs-3g; logcat -d | grep -iE 'ntfs|avc.*(fuse|vold)' | grep -v adbd | cut -c1-230 | tail -14; sm unmount $V; sm set-virtual-disk false"
