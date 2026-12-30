cd "$1/bench"; B=/root/port/s/system/system; L=/root/port/out/blib; mkdir -p $L
aarch64-linux-gnu-gcc -O2 -static -pthread -o cpu cpu.c || exit 1
c=$(find /root/port/s/system /root/port/m -path '*bionic/libc.so' 2>/dev/null | head -1); [ -n "$c" ] || c=/root/port/out/libc_zero.so; echo "libc $c"; cp $c $L/libc.so; cp $B/lib64/libEGL.so $B/lib64/libGLESv3.so $L/
aarch64-linux-gnu-gcc -O2 -fPIE -pie -nostdlib -nostartfiles -ffreestanding -fno-stack-protector -mno-outline-atomics -Wl,--dynamic-linker=/system/bin/linker64 -Wl,-z,max-page-size=16384 -Wl,--hash-style=both -Wl,--allow-shlib-undefined -o gpu gpu.c $L/libEGL.so $L/libGLESv3.so $L/libc.so || exit 1
aarch64-linux-gnu-readelf -d gpu | grep NEEDED; ls -l cpu gpu
