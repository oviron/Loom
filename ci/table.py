import glob, json, statistics as st, sys
out = sys.argv[1]
runs = {}
for f in glob.glob(out + '/*.json'):
    name, side = f.split('/')[-1].split('.')[:2]
    r = json.load(open(f)); f95 = sorted(r['frameMs'])[int(len(r['frameMs']) * .95)]
    runs.setdefault(name, {}).setdefault(side, []).append((r['processMs'] / r['frames'], f95, r['peakMegabytes']))
print('| Bench | CPU per frame, ms | | p95, ms | | Memory, MB | |\n|---|---:|---:|---:|---:|---:|---:|')
for name, s in sorted(runs.items()):
    row = [f'`{name}`']
    for k in range(3):
        if 'base' not in s or 'head' not in s: row += ['-', '-']; continue
        b, h = (st.median(x[k] for x in s[v]) for v in ('base', 'head'))
        row += [f'{b:.1f} → {h:.1f}', f'{(h / b - 1) * 100:+.0f}%']
    print('| ' + ' | '.join(row) + ' |')
