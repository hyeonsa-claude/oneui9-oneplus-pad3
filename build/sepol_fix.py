"""Build a small compatibility CIL and compile the combined policy with it."""
import re, subprocess
b = '/root/port/'; V = '202404'
S, X, P, W, OX = (b + p for p in ('s/system/system/etc/selinux/', 's/system_ext/etc/selinux/', 's/product/etc/selinux/', 'o/vendor/etc/selinux/', 'o/system_ext/etc/selinux/'))
L = [S+'plat_sepolicy.cil', S+f'mapping/{V}.cil', S+f'mapping/{V}.compat.cil', X+'system_ext_sepolicy.cil', X+f'mapping/{V}.cil',
     X+f'mapping/{V}.compat.cil', P+'product_sepolicy.cil', P+f'mapping/{V}.cil', W+'plat_pub_versioned.cil', W+'vendor_sepolicy.cil']
t = {f: open(f, encoding='utf8', errors='ignore').read() for f in L}
decl = set()
for s in t.values():
    decl |= set(re.findall(r'^\((?:type|typeattribute|typealias) ([^\s()]+)', s, re.M))
lines = [f'(typeattribute {n})' for n in sorted(set(re.findall(r'\(expandtypeattribute \(([^\s()]+)\)', t[X+f'mapping/{V}.cil'])) - decl)]
print('missing attributes declared:', len(lines))
# OnePlus types its vendor policy refers to through versioned names
om = open(OX + f'mapping/{V}.cil', encoding='utf8', errors='ignore').read()
osets = dict(re.findall(r'\(typeattributeset ([^\s()]+) \(([^()]*)\)\)', om))
smap = set()
for f in (S+f'mapping/{V}.cil', X+f'mapping/{V}.cil', P+f'mapping/{V}.cil'):
    smap |= set(re.findall(r'\(typeattributeset ([^\s()]+) ', t[f]))
vend = t[L[-1]] + t[L[-2]]
need = sorted(n for n in osets if n not in smap and re.search(r'(?<![\w.-])' + re.escape(n) + r'(?![\w.-])', vend))
types = sorted({x for n in need for x in osets[n].split()})
new = [x for x in types if x not in decl]
print('OnePlus public names vendor needs:', len(need), '| types to add:', len(new), new[:15])
for x in new: lines += [f'(type {x})', f'(roletype object_r {x})']
for n in need: lines.append(f'(typeattributeset {n} ({osets[n].strip()}))')
fix = b + 'out/compat_fix.cil'
open(fix, 'w').write('\n'.join(lines) + '\n')
r = subprocess.run(['secilc', *L, fix, '-m', '-M', 'true', '-G', '-N', '-c', '30', '-o', b+'out/precompiled_sepolicy', '-f', '/dev/null'], capture_output=True, text=True)
print('secilc exit', r.returncode); print((r.stdout + r.stderr)[:3000])
