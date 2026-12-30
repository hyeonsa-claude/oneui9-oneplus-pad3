# zipcheck.py <zip> <words.txt: private words, one per line>: every image inside the finished zip must match its SHA256SUMS, and nothing private may be in the small files
import zipfile, hashlib, sys
from concurrent.futures import ThreadPoolExecutor
words = [w.strip().lower().encode() for w in open(sys.argv[2], encoding='utf8') if w.strip()]
z = zipfile.ZipFile(sys.argv[1]); names = z.namelist()
root = names[0].split('/')[0]
sums = [l.split() for l in z.read(root + '/SHA256SUMS.txt').decode().splitlines() if l.strip()]
def one(s):
    h = hashlib.sha256()
    with zipfile.ZipFile(sys.argv[1]).open(root + '/' + s[1].lstrip('*')) as f:
        while True:
            b = f.read(1 << 22)
            if not b: break
            h.update(b)
    return s[1], h.hexdigest() == s[0]
with ThreadPoolExecutor(4) as e: res = list(e.map(one, sums))
for n, ok in res: print('ok ' if ok else 'BAD', n)
bad = [n for n in names if not n.endswith('.img') and any(w in z.read(n).lower() for w in words)]
print('files', len(names), 'private text in', bad)
sys.exit(bool(bad) or not all(ok for _, ok in res))
