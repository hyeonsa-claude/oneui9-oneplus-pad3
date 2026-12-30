cd /root/port; R=$1; python3 -I $R/pb.py $R/rmlist.txt | grep -v 'lost broadcasts \[\]' ; bash $R/build_final.sh $R system > log_s 2>&1 & bash $R/build_final.sh $R system_ext > log_se 2>&1 & wait
for l in log_s log_se; do echo "== $l"; tail -3 $l | cut -c1-150; done; tail -5 f/sx/etc/init/pad3.rc; getfattr -n security.selinux f/sx/etc/init/pad3.rc | sed -n 2p
