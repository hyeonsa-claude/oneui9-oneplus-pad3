"""List names that the combined policy uses in mapping files but nobody declares."""
import re
b = '/root/port/'; V = '202404'
S, X, P, W = (b + p for p in ('s/system/system/etc/selinux/', 's/system_ext/etc/selinux/', 's/product/etc/selinux/', 'o/vendor/etc/selinux/'))
files = {'plat': S+'plat_sepolicy.cil', 'plat_map': S+f'mapping/{V}.cil', 'plat_compat': S+f'mapping/{V}.compat.cil',
         'sysext': X+'system_ext_sepolicy.cil', 'sysext_map': X+f'mapping/{V}.cil', 'sysext_compat': X+f'mapping/{V}.compat.cil',
         'prod': P+'product_sepolicy.cil', 'prod_map': P+f'mapping/{V}.cil', 'vpub': W+'plat_pub_versioned.cil', 'vendor': W+'vendor_sepolicy.cil'}
t = {k: open(f, encoding='utf8', errors='ignore').read() for k, f in files.items()}
decl = {}
for k, s in t.items():
    for kind, n in re.findall(r'^\((type|typeattribute|typealias|role|class|common) ([\w.]+)', s, re.M):
        decl.setdefault(n, []).append((k, kind))
print({k: (len(s) >> 10, s.count('\n')) for k, s in t.items()})
for m in ('plat_map', 'sysext_map', 'prod_map'):
    exp = set(re.findall(r'\(expandtypeattribute \(([\w.]+)\)', t[m]))
    miss = sorted(n for n in exp if n not in decl)
    sets = dict(re.findall(r'\(typeattributeset ([\w.]+) \(([^()]*)\)\)', t[m]))
    mt = sorted({x for v in sets.values() for x in v.split() if x not in decl})
    print(f'{m}: attributes {len(exp)}, undeclared {len(miss)}, undeclared member types {len(mt)}')
    print('   ', miss[:12]); print('   ', mt[:12])
used = set(re.findall(r'\b([\w]+_' + V + r')\b', t['vendor'] + t['vpub']))
print('versioned names vendor uses but nobody declares:', sorted(n for n in used if n not in decl)[:20])
mapped = set().union(*(re.findall(r'\(typeattributeset ([\w.]+) ', t[m]) for m in ('plat_map', 'sysext_map', 'prod_map')))
un = sorted(n for n in used if n in decl and n not in mapped)
print('vendor versioned names with no Samsung mapping:', len(un), un[:60])
dup = sorted((n, d) for n, d in decl.items() if sum(k == 'type' for _, k in d) > 1)
print('types declared twice:', len(dup), dup[:40])
