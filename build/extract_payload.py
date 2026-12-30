"""Extract partitions from a full Android A/B OTA zip and verify their SHA-256.

Usage: python -I extract_payload.py <ota.zip> <output dir> <partition> [...]
The OTA file is only read.
"""
import bz2
import hashlib
import lzma
import os
import struct
import sys
import zipfile

try:
    from compression import zstd
except ImportError:
    zstd = None

REPLACE, REPLACE_BZ, ZERO, REPLACE_XZ, REPLACE_ZSTD = 0, 1, 6, 8, 14


def varint(b, i):
    r = s = 0
    while True:
        c = b[i]
        i += 1
        r |= (c & 127) << s
        s += 7
        if c < 128:
            return r, i


def fields(b):
    i = 0
    while i < len(b):
        key, i = varint(b, i)
        num, wire = key >> 3, key & 7
        if wire == 0:
            v, i = varint(b, i)
        elif wire == 2:
            n, i = varint(b, i)
            v = b[i:i + n]
            i += n
        elif wire == 1:
            v = b[i:i + 8]
            i += 8
        elif wire == 5:
            v = b[i:i + 4]
            i += 4
        else:
            raise ValueError(f"wire type {wire}")
        yield num, v


def main(ota, out_dir, wanted):
    os.makedirs(out_dir, exist_ok=True)
    failed = []
    with zipfile.ZipFile(ota) as z, z.open("payload.bin") as f:
        magic, _, manifest_len, sig_len = struct.unpack(">4sQQI", f.read(24))
        if magic != b"CrAU":
            raise SystemExit("not an A/B payload")
        manifest = f.read(manifest_len)
        data_start = 24 + manifest_len + sig_len
        top = list(fields(manifest))
        block = next((v for n, v in top if n == 3), 4096)
        for num, value in top:
            if num != 13:
                continue
            part = list(fields(value))
            name = next(v for n, v in part if n == 1).decode()
            if name not in wanted:
                continue
            info = dict(fields(next(v for n, v in part if n == 7)))
            path = os.path.join(out_dir, name + ".img")
            with open(path, "wb") as out:
                out.truncate(info[1])
                for n, raw in part:
                    if n != 8:
                        continue
                    op = list(fields(raw))
                    one = {k: v for k, v in op if k in (1, 2, 3)}
                    kind = one.get(1, 0)
                    extents = [dict(fields(v)) for k, v in op if k == 6]
                    if kind == ZERO:
                        continue
                    f.seek(data_start + one.get(2, 0))
                    data = f.read(one.get(3, 0))
                    if kind == REPLACE_BZ:
                        data = bz2.decompress(data)
                    elif kind == REPLACE_XZ:
                        data = lzma.decompress(data)
                    elif kind == REPLACE_ZSTD and zstd:
                        data = zstd.decompress(data)
                    elif kind != REPLACE:
                        raise SystemExit(f"{name}: unsupported operation {kind}")
                    pos = 0
                    for e in extents:
                        size = e.get(2, 0) * block
                        out.seek(e.get(1, 0) * block)
                        out.write(data[pos:pos + size])
                        pos += size
            digest = hashlib.sha256()
            with open(path, "rb") as check:
                while b := check.read(8 << 20):
                    digest.update(b)
            ok = digest.digest() == info.get(2)
            print(f"{name}: {info[1]} bytes, sha256 {'OK' if ok else 'MISMATCH'}", flush=True)
            if not ok:
                failed.append(name)
    if failed:
        raise SystemExit(f"failed: {failed}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], set(sys.argv[3:]))
