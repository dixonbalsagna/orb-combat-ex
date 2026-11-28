import json, sys, os, glob, collections
# meas.py <kitdir> [<kitdir> ...]: the stand-in's measurements from the instrumented kit batches (CMB lines).
# Side 0 is QA's kit player, side 1 the computer.


def load(d):
    out = {}
    for lvl in ('easy', 'medium'):
        ms = []
        for k in range(4):
            p = os.path.join(d, 'kit_%s_%d.out' % (lvl, k))
            if not os.path.exists(p):
                continue
            seed0 = 1 + 25 * k
            i = 0
            for line in open(p, encoding='utf8', errors='replace'):
                if line.startswith('CMB '):
                    m = json.loads(line[4:])
                    m['_seed'] = seed0 + i
                    i += 1
                    ms.append(m)
        out[lvl] = ms
    return out


def share(st):
    # how far the knot starts from the player's own hands (1 = at the computer's hands); higher is better for the player
    mid = float(st.get('mid', -1))
    if mid < 0:
        return None
    return mid if int(st['by']) == 0 else 1.0 - mid


ZERO = {'PASS', 'MISS', 'DODGE', 'ESCAPE', 'GUARDNONE'}
for d in sys.argv[1:]:
    data = load(d)
    print('==', os.path.basename(d.rstrip('/')))
    for lvl, ms in data.items():
        if not ms:
            continue
        n = len(ms)
        sts = [s for m in ms for s in m.get('struggles', [])]
        by = collections.Counter(int(s['by']) for s in sts)
        win = collections.Counter(int(s['winner']) for s in sts)
        how = collections.Counter(str(s.get('how', '')) for s in sts)
        shares = [share(s) for s in sts if share(s) is not None]
        space = [s for s in sts if float(s.get('meet', -1)) >= 0]
        print(' %s: %d matches; struggles %d (%.2f a match); A (who opened the meet / the struggle\'s A) player %d computer %d; winner player %d computer %d draw %d; how %s'
              % (lvl, n, len(sts), len(sts) / max(1, n), by[0], by[1], win[0], win[1], win[-1], dict(how)))
        if shares:
            sh = sorted(shares)
            b = collections.Counter(min(4, int(x * 5)) for x in sh)
            print('   start, room from the player\'s hands: mean %.2f, median %.2f, min %.2f, max %.2f; fifths %s; in space %d'
                  % (sum(sh) / len(sh), sh[len(sh) // 2], sh[0], sh[-1], [b[i] for i in range(5)], len(space)))
            wl = collections.Counter(('lost' if x < 0.4 else 'mid' if x <= 0.6 else 'ahead', int(s['winner'])) for x, s in [(share(s), s) for s in sts if share(s) is not None])
            print('   start band x winner:', dict(wl))
        # N2: damage per beam fired
        for side, nm in ((0, 'player'), (1, 'computer')):
            fired = sum(int(m['beamFire'][side]) for m in ms)
            dmg = sum(float(m['beamDmg'][side]) for m in ms)
            outs = collections.Counter(o for m in ms for (sd, o) in m.get('beamOut', []) if int(sd) == side)
            nout = sum(outs.values())
            zero = sum(v for k2, v in outs.items() if k2 in ZERO)
            print('   %s beams: fired %d, damage %.0f, per beam %.1f; outcomes %s; no-damage outcomes %d of %d (%.0f%%)'
                  % (nm, fired, dmg, dmg / max(1, fired), dict(outs), zero, nout, 100.0 * zero / max(1, nout)))
        # G1: full charges let go by the player
        fc = [c for m in ms for c in m.get('fullCharges', []) if int(c['side']) == 0]
        rel = [c for c in fc if c.get('how') == 'released']
        def fate(c):
            h = c.get('hits', [])
            if any(x.startswith('0 heavy/heavy') for x in h):
                return 'landed'
            if any(x.split(' ')[1].startswith('guard/heavy') for x in h if len(x.split(' ')) > 1):
                return 'guarded'
            if c.get('slip'):
                return 'slipped'
            if any('heavy/heavy' in x for x in h):
                return 'landed late'
            return 'missed'
        fates = collections.Counter(fate(c) for c in rel)
        bycause = collections.defaultdict(collections.Counter)
        for c in rel:
            bycause[str(c.get('cause'))][fate(c)] += 1
        print('   full charges let go: %d; %s' % (len(rel), dict(fates)))
        for cz, ct in sorted(bycause.items(), key=lambda kv: -sum(kv[1].values())):
            print('     answer "%s": %s' % (cz, dict(ct)))
        far = [c for c in rel if fate(c) == 'missed']
        if far:
            f12 = sorted(float(c.get('far12', 0)) for c in far)
            print('     missed: far after 12 ticks median %.2f bh, max %.2f' % (f12[len(f12) // 2], f12[-1]))
        # grabs from range
        gr = [(m['_seed'], g) for m in ms for g in m.get('grabs', [])]
        past = [(sd, g) for sd, g in gr if float(g[2]) > 0.6]
        print('   grab tries %d (computer %d); past 0.6 bh: %s' % (len(gr), sum(1 for _, g in gr if int(g[0]) == 1),
              [(sd, g[1], g[2], g[6] if len(g) > 6 else None, 'computer' if int(g[0]) == 1 else 'player') for sd, g in past]))
