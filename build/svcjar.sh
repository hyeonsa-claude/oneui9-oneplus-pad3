cd /root/port; export CLASSPATH='/root/port/tools/*'; python3 -I $1/patch_services.py $1 2>&1 | cut -c1-200 | tail -14; cp out/services.jar /mnt/d/oneui_port/services_pad3.jar
