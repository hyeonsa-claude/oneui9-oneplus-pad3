set -u
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq 2>&1 | tail -2
for p in erofs-utils lz4 secilc checkpolicy avbtool android-sdk-libsparse-utils attr zip unzip python3 e2fsprogs; do
  apt-get install -y -qq "$p" >/tmp/apt.log 2>&1 && echo "ok $p" || echo "FAIL $p: $(tail -1 /tmp/apt.log)"
done
mkfs.erofs --version 2>&1 | head -1; command -v secilc avbtool img2simg fsck.erofs dump.erofs
