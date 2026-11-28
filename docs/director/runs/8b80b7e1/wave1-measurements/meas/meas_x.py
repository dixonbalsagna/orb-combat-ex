import json, sys, os, glob, collections
# meas_x.py <rerundir>: the struggle start points from kitseeds.sh's one-match reruns (side 0 the kit player, 1 the computer).
# room = how far the knot starts from the player's own hands (0 at his hands: lost at once; 1 at the computer's).
d = sys.argv[1]
rows = collections.defaultdict(list)
for p in sorted(glob.glob(os.path.join(d, '*.out'))):
    b = os.path.basename(p).replace('\r', '').replace('', '')
    lvl, seed = b[:-4].split('_')
    for line in open(p, encoding='utf8', errors='replace'):
        if line.startswith('CMB '):
            m = json.loads(line[4:])
            for s in m.get('struggles', []):
                s['_seed'] = int(seed)
                rows[lvl].append(s)
for lvl in ('easy', 'medium'):
    sts = rows[lvl]
    if not sts:
        continue
    room = []
    for s in sts:
        mid = float(s['mid'])
        r = mid if int(s['by']) == 0 else 1.0 - mid
        f = s.get('fire', [-1, -1])
        gapP = int(s['t']) - int(f[0]) if int(f[0]) >= 0 else -1
        gapC = int(s['t']) - int(f[1]) if int(f[1]) >= 0 else -1
        room.append((r, s, gapP, gapC))
    rs = sorted(x[0] for x in room)
    fifths = collections.Counter(min(4, int(x * 5)) for x in rs)
    print('%s: %d struggles; room from the player\'s hands at the start: mean %.2f, median %.2f, min %.2f, max %.2f; fifths (0-0.2 ... 0.8-1) %s'
          % (lvl, len(rs), sum(rs) / len(rs), rs[len(rs) // 2], rs[0], rs[-1], [fifths[i] for i in range(5)]))
    print('  in space (fronts met): %d; the struggle\'s A: %s; winner: %s; how: %s' % (
        sum(1 for s in sts if float(s.get('meet', -1)) >= 0), dict(collections.Counter(int(s['by']) for s in sts)),
        dict(collections.Counter(int(s['winner']) for s in sts)), dict(collections.Counter(s['how'] for s in sts))))
    pf = sorted(g for _, _, g, _ in room if g >= 0)
    cf = sorted(g for _, _, _, g in room if g >= 0)
    print('  ticks since the player\'s last beam fired: median %d (within 60: %d of %d); since the computer\'s: median %d (within 60: %d)'
          % (pf[len(pf) // 2] if pf else -1, sum(1 for g in pf if g <= 60), len(pf), cf[len(cf) // 2] if cf else -1, sum(1 for g in cf if g <= 60)))
    band = collections.Counter(('under 0.25' if r < 0.25 else '0.25-0.45' if r < 0.45 else '0.45-0.55' if r <= 0.55 else 'over 0.55', s['how']) for r, s, _, _ in room)
    print('  start band x end:', dict(sorted(band.items())))
    print('  each (seed, tick, room, the player fired ago, the computer fired ago, end):', [(s['_seed'], s['t'], round(r, 2), gp, gc, s['how']) for r, s, gp, gc in room][:60])
