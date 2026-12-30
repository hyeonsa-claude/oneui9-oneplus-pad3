# q.sh [sec] < script : run stdin as root in the booted test image, over adb
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; n=c$RANDOM$RANDOM; Q=/data/local/tmp/pad3q
$A shell "cat > $Q/$n.t && mv $Q/$n.t $Q/$n.cmd"; $A shell "i=0; while [ ! -f $Q/$n.out ] && [ \$i -lt $(( ${1:-20} * 5 )) ]; do sleep 0.2; i=\$((i+1)); done; cat $Q/$n.out; rm -f $Q/$n.out" | tr -d '\r'
