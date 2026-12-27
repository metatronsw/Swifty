import re, glob, json, collections
meta = json.load(open('meta.json')); bad = set(); kinds = collections.Counter()
for f in glob.glob('T*.err'):
    for l in open(f, errors='replace'):
        m = re.search(r'(T\d+)\.swift:(\d+):\d+: error: (.*)', l)
        if m: bad.add((m.group(1), int(m.group(2)))); kinds[re.sub(r"'[^']*'", 'X', m.group(3))] += 1
kept = 0; good_idx = []
for f in sorted(glob.glob('T*.swift')):
    name = f[:-6]; lines = open(f).read().split('\n'); c = int(name[1:])
    out = [lines[0]]
    for i, l in enumerate(lines[1:], start=2):
        if not l: continue
        if (name, i) in bad: continue
        out.append(l); kept += 1; good_idx.append(c * meta['chunk'] + i - 2)
    open(f, 'w').write('\n'.join(out) + '\n')
print('hibás sorok:', len(bad)); [print('  ', n, k) for k, n in kinds.most_common(8)]
print('leforduló kötés:', kept, 'az összes', meta['total'], 'tagból:', f"{100 * kept / meta['total']:.1f} %")
good = [meta['made'][i] for i in good_idx]
per = collections.Counter(p[0] for _, p, _ in good)
json.dump({'per_type': per, 'kept': kept, 'total': meta['total']}, open('kept.json', 'w'))
