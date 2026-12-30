"""Extract logical partitions from the super image in a Samsung firmware zip.

Usage: python -I extract_super.py <firmware.zip> <output dir>
The firmware file is only read. super.raw is kept so partitions can be re-cut.
"""
import os
import shutil
import struct
import subprocess
import sys
import tarfile
import threading
import zipfile

SPARSE_MAGIC = 0xED26FF3A
CHUNK = 4 << 20


def read_exact(f, n):
    buf = bytearray()
    while len(buf) < n:
        b = f.read(n - len(buf))
        if not b:
            raise EOFError(f"wanted {n} bytes, got {len(buf)}")
        buf += b
    return bytes(buf)


def copy(src, dst, n):
    while n:
        b = src.read(min(n, CHUNK))
        if not b:
            raise EOFError("image ended early")
        dst.write(b)
        n -= len(b)


def write_raw(src, out_path):
    with open(out_path, "wb") as out:
        head = read_exact(src, 28)
        if struct.unpack_from("<I", head)[0] != SPARSE_MAGIC:
            out.write(head)
            while b := src.read(CHUNK):
                out.write(b)
            return
        _, _, _, hdr, chdr, blk, blocks, chunks, _ = struct.unpack("<IHHHHIIII", head)
        read_exact(src, hdr - 28)
        for _ in range(chunks):
            c = read_exact(src, chdr)
            kind, _, count, total = struct.unpack_from("<HHII", c)
            size = count * blk
            if kind == 0xCAC1:
                copy(src, out, size)
            elif kind == 0xCAC2:
                fill = read_exact(src, 4)
                if fill == b"\0\0\0\0":
                    out.seek(size, 1)
                else:
                    pattern = fill * (blk // 4)
                    for _ in range(count):
                        out.write(pattern)
            elif kind == 0xCAC3:
                out.seek(size, 1)
            else:
                read_exact(src, total - chdr)
        out.truncate(blocks * blk)


def lz4_to_raw(src, out_path):
    """Decode an LZ4 stream with 7z (NanaZip) and write the raw image."""
    p = subprocess.Popen([shutil.which("7z"), "x", "-tlz4", "-si", "-so"],
                         stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                         stderr=subprocess.DEVNULL)
    errors = []

    def feed():
        try:
            shutil.copyfileobj(src, p.stdin, CHUNK)
        except Exception as e:
            errors.append(e)
        finally:
            p.stdin.close()

    t = threading.Thread(target=feed, daemon=True)
    t.start()
    write_raw(p.stdout, out_path)
    while p.stdout.read(CHUNK):
        pass
    t.join()
    if p.wait() or errors:
        raise SystemExit(f"LZ4 decode failed: exit {p.returncode} {errors}")


def partitions(raw):
    """Yield (name, extents) from the first liblp metadata slot."""
    raw.seek(4096)
    if struct.unpack("<I", raw.read(4))[0] != 0x616C4467:
        raise SystemExit("no liblp geometry found")
    base = 4096 + 2 * 4096
    raw.seek(base)
    h = raw.read(256)
    magic, _, _, header_size = struct.unpack_from("<IHHI", h)
    if magic != 0x414C5030:
        raise SystemExit("no liblp metadata header found")
    p_off, p_num, p_size = struct.unpack_from("<III", h, 80)
    e_off, e_num, e_size = struct.unpack_from("<III", h, 92)
    tables = base + header_size
    raw.seek(tables + e_off)
    ext = [struct.unpack_from("<QIQI", raw.read(e_size)) for _ in range(e_num)]
    raw.seek(tables + p_off)
    for _ in range(p_num):
        name, _, first, num, _ = struct.unpack_from("<36sIIII", raw.read(p_size))
        yield name.rstrip(b"\0").decode(), ext[first:first + num]


def main(firmware, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    raw_path = os.path.join(out_dir, "super.raw")
    if not os.path.exists(raw_path):
        with zipfile.ZipFile(firmware) as z:
            ap = next(n for n in z.namelist() if os.path.basename(n).startswith("AP_"))
            with z.open(ap) as f, tarfile.open(fileobj=f, mode="r|", bufsize=CHUNK) as tar:
                for m in tar:
                    if m.name == "super.img.lz4":
                        lz4_to_raw(tar.extractfile(m), raw_path + ".part")
                        break
        os.replace(raw_path + ".part", raw_path)
    print(f"super.raw {os.path.getsize(raw_path) / 2**30:.2f} GB", flush=True)
    with open(raw_path, "rb") as raw:
        for name, extents in list(partitions(raw)):
            size = sum(e[0] for e in extents) * 512
            if not size:
                print(f"{name}: empty")
                continue
            path = os.path.join(out_dir, os.path.basename(name) + ".img")
            with open(path, "wb") as out:
                for sectors, kind, start, _ in extents:
                    if kind == 0:
                        raw.seek(start * 512)
                        copy(raw, out, sectors * 512)
                    else:
                        out.write(b"\0" * (sectors * 512))
            with open(path, "rb") as f:
                f.seek(1024)
                sb = f.read(64)
            fs = "erofs" if sb[:4] == b"\xe2\xe1\xf5\xe0" else "ext4" if sb[56:58] == b"\x53\xef" else "f2fs" if sb[:4] == b"\x10\x20\xf5\xf2" else "?"
            print(f"{name}: {size} bytes ({size / 2**30:.2f} GB) {fs}", flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
