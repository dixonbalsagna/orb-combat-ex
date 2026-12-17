# python rear_sum2.py <label>=<log> ...: the rear third's read from pile_rear3.gd's PILE lines (medians over the runs, a minute of run time)
import sys, json, statistics as st
def med(a): return st.median(a) if a else float('nan')
def mean(a): return st.mean(a) if a else float('nan')
for arg in sys.argv[1:]:
    label, path = arg.split('=', 1)
    rs = [json.loads(l[5:]) for l in open(path, encoding='utf-8', errors='replace') if l.startswith('PILE {')]
    if not rs:
        print(label, 'no runs'); continue
    n = len(rs[0]['lost'])
    mins = [r['runT'] / 3600.0 for r in rs]
    w8 = [r['waveTicks'][7] / 60.0 for r in rs if len(r.get('waveTicks', [])) >= 8]
    on = rs[0]['rear'].get('on', False)
    print('== %s (%s): %d runs, %s, rule %s; run %.2f min (%.2f to %.2f), waves %s' % (label, path.split('/')[-1], len(rs), 'two players' if n == 2 else 'one player', 'on' if on else 'off',
          med(mins), min(mins), max(mins), sorted(r['wave'] for r in rs)))
    print('  wave 8: mean %.1f s, median %.1f s, %.1f to %.1f; %d of %d at 60 s or more' % (mean(w8), med(w8), min(w8), max(w8), sum(1 for x in w8 if x >= 60.0), len(w8)))
    for s in range(n):
        sw = [r['rear']['all'][s] / m for r, m in zip(rs, mins)]
        cu = [r['rear']['cue'][s] / m for r, m in zip(rs, mins)]
        lost = [r['lost'][s] for r in rs]
        tot = sum(r['rear']['all'][s] for r in rs)
        wt = sum(r['rear'].get('waited', [0, 0])[s] for r in rs)
        sh = sum(r['rear'].get('short', [0, 0])[s] for r in rs)
        cl = sum(r['rear'].get('close', [0, 0])[s] for r in rs)
        ht = [r['rear'].get('heldTicks', [0, 0])[s] / 60.0 / m for r, m in zip(rs, mins)]
        am = [r['rear'].get('arrMiss', [0, 0])[s] / m for r, m in zip(rs, mins)]
        rt = [r['rear'].get('rearTouch', [0, 0])[s] / m for r, m in zip(rs, mins)]
        rb = sum(r['rear'].get('rowBad', [0, 0])[s] for r in rs)
        print('  player %d: swings %.1f a minute (%.1f to %.1f); warned %.1f (%.1f to %.1f); waited %d of %d swings (%.1f%%), held %.1f s a minute; body lost median %d%%, mean %d%% (%d to %d); short %d, close %d'
              % (s + 1, med(sw), min(sw), max(sw), med(cu), min(cu), max(cu), wt, tot, 100.0 * wt / max(1, tot), med(ht), round(100 * med(lost)), round(100 * mean(lost)), round(100 * min(lost)), round(100 * max(lost)), sh, cl))
        print('            misses judged on arrival %.1f a minute (%.1f to %.1f); blows touching from the rear third %.1f a minute, unwarned %d in all' % (med(am), min(am), max(am), med(rt), rb))
