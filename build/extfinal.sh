# extfinal.sh <scripts> [dbg|""] : refresh the system_ext tree, then build the permanent-install image from it
cd /root/port; FAST=1 bash $1/build_ext.sh $1 37 > out/ext37.log 2>&1 || { tail -12 out/ext37.log; exit 1; }; tail -1 out/ext37.log
bash $1/build_final.sh $1 system_ext $2 > out/final37.log 2>&1 || { tail -12 out/final37.log; exit 1; }; grep -E 'policy ok|unlabeled|DONE' out/final37.log
