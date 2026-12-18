# Reads the PD lines of out/*.out and prints the duel read's tables (markdown). usage: python analyse.py <outDir>
import sys, json, glob, math, collections, statistics
out = sys.argv[1]
rows = []
for f in sorted(glob.glob(out + '/*.out')):
    for l in open(f, encoding='utf-8', errors='replace'):
        if l.startswith('PD '):
            r = json.loads(l[3:])
            name = f.replace('\\', '/').split('/')[-1]
            r['cell'] = name.split('_')[1] if name.count('_') >= 2 else ''
            parts = name[:-4].split('_')
            r['variant'] = '_'.join(parts[1:-1])
            rows.append(r)
cells = collections.defaultdict(list)
for r in rows: cells[(r['level'], r['variant'])].append(r)
def mean(x): return sum(x) / len(x) if x else float('nan')
def sd(x): return statistics.pstdev(x) if len(x) > 1 else float('nan')
def sem(x): return statistics.stdev(x) / math.sqrt(len(x)) if len(x) > 1 else float('nan')
def pct(a, b): return 100.0 * a / b if b else float('nan')
def wilson(k, n, z=1.96):
    if n == 0: return (float('nan'), float('nan'))
    p = k / n; d = 1 + z * z / n; c = p + z * z / (2 * n); h = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n))
    return (100 * (c - h) / d, 100 * (c + h) / d)
order = ['off', 'on', 'on_half', 'on_double']
print('## Cells (matches, KO, mean length, wins)\n')
print('| Level | Variant | n | KO | length s, mean (sd) | median | Protagonist wins of KOs | Rival wins of KOs | Protag as slot 0 | as slot 1 | Rival under-quarter? |')
print('| :--- | :--- | ---: | ---: | :--- | ---: | :--- | :--- | :--- | :--- | :--- |')
for lv in ['medium', 'hard']:
    for v in order:
        R = cells.get((lv, v), [])
        if not R: continue
        ko = [r for r in R if r['ko']]
        L = [r['endT'] for r in R]
        pw = sum(1 for r in ko if r['protagWon']); rw = len(ko) - pw
        s0 = [r for r in ko if r['slot'] == 0]; s1 = [r for r in ko if r['slot'] == 1]
        pw0 = sum(1 for r in s0 if r['protagWon']); pw1 = sum(1 for r in s1 if r['protagWon'])
        lo, hi = wilson(pw, len(ko))
        print(f"| {lv} | {v} | {len(R)} | {len(ko)} | {mean(L):.1f} ({sd(L):.1f}) | {statistics.median(L):.1f} | {pw} ({pct(pw, len(ko)):.0f}%, CI {lo:.0f}-{hi:.0f}) | {rw} ({pct(rw, len(ko)):.0f}%) | {pw0}/{len(s0)} | {pw1}/{len(s1)} | {'yes' if min(pw, rw) < 0.25 * len(ko) else 'no'} |")
print('\n## Length, on against off (Welch z on the match length, sim seconds)\n')
print('| Level | off mean | on mean | difference | z | within noise (|z| < 2) |\n| :--- | ---: | ---: | ---: | ---: | :--- |')
for lv in ['medium', 'hard']:
    a = [r['endT'] for r in cells.get((lv, 'off'), [])]; b = [r['endT'] for r in cells.get((lv, 'on'), [])]
    if a and b:
        z = (mean(b) - mean(a)) / math.sqrt(sem(a) ** 2 + sem(b) ** 2)
        print(f"| {lv} | {mean(a):.1f} | {mean(b):.1f} | {mean(b) - mean(a):+.1f} | {z:+.2f} | {'yes' if abs(z) < 2 else 'NO'} |")
print('\n## Destruction: building sends, structures lost, craters (per match)\n')
print('| Level | Variant | building sends | all launches | structures lost | craters | civilians lost |\n| :--- | :--- | ---: | ---: | ---: | ---: | ---: |')
for lv in ['medium', 'hard']:
    for v in order:
        R = cells.get((lv, v), [])
        if not R: continue
        print(f"| {lv} | {v} | {mean([r['bsends'] for r in R]):.2f} | {mean([r['launches'] for r in R]):.1f} | {mean([r['structs'] for r in R]):.1f} | {mean([r['craters'] for r in R]):.1f} | {mean([r['cas'] for r in R]):.1f} |")
print('\nBuilding sends, on against off (the line: at least half of off):')
for lv in ['medium', 'hard']:
    a = [r['bsends'] for r in cells.get((lv, 'off'), [])]; b = [r['bsends'] for r in cells.get((lv, 'on'), [])]
    if a and b: print(f"- {lv}: off {mean(a):.2f}, on {mean(b):.2f}: ratio {mean(b) / mean(a) if mean(a) else float('nan'):.2f} (CI of each mean +-{1.96 * sem(a):.2f} / +-{1.96 * sem(b):.2f})")
print('\n## Craters and falls by the higher tier at the time (total over the cell, per match in brackets)\n')
for lv in ['medium', 'hard']:
    for v in ['off', 'on']:
        R = cells.get((lv, v), [])
        if not R: continue
        c = collections.Counter(); fl = collections.Counter()
        for r in R:
            for k, x in r['cratersByTier'].items(): c[k] += x
            for k, x in r['fallsByTier'].items(): fl[k] += x
        print(f"- {lv} {v}: craters " + ', '.join(f"T{k} {c[k]} ({c[k] / len(R):.1f})" for k in sorted(c)) + '; structure falls ' + ', '.join(f"T{k} {fl[k]} ({fl[k] / len(R):.1f})" for k in sorted(fl)))
print('\n## Witness share of the branch picks (Protagonist, steps II and IV)\n')
print('| Level | Variant | picks | Witness | Trial | Witness share | 95% CI | matches with a pick |\n| :--- | :--- | ---: | ---: | ---: | ---: | :--- | ---: |')
share = {}
for lv in ['medium', 'hard']:
    for v in order:
        R = cells.get((lv, v), [])
        if not R: continue
        pk = [p for r in R for p in r['picks']]
        w = sum(1 for p in pk if p['branch'] == 'witness'); t = sum(1 for p in pk if p['branch'] == 'trial')
        lo, hi = wilson(w, w + t)
        share[(lv, v)] = pct(w, w + t)
        print(f"| {lv} | {v} | {w + t} | {w} | {t} | {pct(w, w + t):.1f}% | {lo:.0f}-{hi:.0f} | {sum(1 for r in R if r['picks'])} |")
print('\nWitness share with the rate halved or doubled, against the data\'s 0.002 (the line: under 10 points):')
for lv in ['medium', 'hard']:
    b = share.get((lv, 'on'))
    for v in ['on_half', 'on_double']:
        s = share.get((lv, v))
        if b is not None and s is not None: print(f"- {lv} {v}: {s:.1f}% against {b:.1f}%: {s - b:+.1f} points")
# the pooled over both levels
for v in order:
    pk = [p for lv in ['medium', 'hard'] for r in cells.get((lv, v), []) for p in r['picks']]
    w = sum(1 for p in pk if p['branch'] == 'witness')
    if pk: print(f"- both levels pooled, {v}: {pct(w, len(pk)):.1f}% of {len(pk)}")
bad = [r for r in rows if not r['ko']]
print(f"\nMatches that ended without a K.O. (cap or time): {len(bad)} of {len(rows)}")
