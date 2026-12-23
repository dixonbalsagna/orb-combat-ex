"""Reads late_throw.gd's and first_throw.gd's logs (Combat, 22 December 2026; docs/combat/the-throw.md sections 8 to 11).
  python late_read.py <log> [<log> ...] [--before <log> ...] [--list] [--same <log> ...]   the counts; with --before, the same counts of the older run beside them; --list, every throw over 5 bh up or not good;
  --same, first throws row by row: whose length, height or stop changed, both arms against the older run's game arm, and one against the other
A good throw: a trench at least a third as long as the slide, a slide over 5 bh, and no stop over 900 u/s."""
import json, sys


def load(files):
    late, first, skip = [], [], []
    for f in files:
        for x in open(f, encoding='utf-8', errors='replace'):
            if x.startswith('L {'): late.append(json.loads(x[2:]))
            elif x.startswith('T {'): first.append(json.loads(x[2:]))
            elif x.startswith('SKIP'): skip.append(x.strip())
    return late, first, skip


def good(r): return r.get('trench', 0) >= r['len'] / 3 and r['len'] > 5 and r['v'] <= 900
def high(r): return r['offHigh'] if 'offHigh' in r else max([r['high']] + [l['high'] for l in r['leaves']])   # a bounce as they land counts: the probe's own `high` starts at the first slide
def ups(Q): return sum(high(r) > 5 for r in Q)


END = {1: .5, 2: .7, 3: .9, 4: 1.2}   # Game Design's end size, ground-that-breaks.md section 1.9: the depth until 3 bh before the body, on rock and soil
COPY = {1: 0, 2: .35, 3: .55, 4: .8}   # ... and the least of it for the 26 December copy
SHARE = {'paving': .7, 'sand': .5, 'rubble': .8, 'ice': .25, 'frost': .7, 'ash': .8, 'crust': .8, 'shingle': .7}   # trench.json's ground table, depth; the rest 1


def deep3(R):
    """The depth 3 bh before the body, by tier and by ground, against Game Design's end size there. A body in the air over that spot is counted apart: nothing touched the ground."""
    R = [r for r in R if 'deep3' in r]
    air = [r for r in R if r['air3']]; Q = [r for r in R if not r['air3']]
    if not Q: return
    size = lambda r: min(END[r['tier']] * SHARE.get(r['look3'], 1), .3 if r['look3'] == 'ice' else 9)
    mid = lambda v: sorted(v)[len(v) // 2]
    who = lambda r: 'planet %d tier %d %s%s' % (r['planet'], r['tier'], r['side'], ' after %d s' % r['at'] if 'at' in r else '')
    print('    3 bh before the body. In the air there, left out below: %d of %d%s' % (len(air), len(R), ' (%s)' % ', '.join(map(who, air)) if air else ''))
    for key, name in (('deep3', 'WHERE THE BODY WENT (the pass line)'), ('seen3', 'ALONG THE LINE AS IT IS AT THE STOP')):
        if key not in Q[0]: continue
        share = lambda r: r[key] / size(r)
        low = lambda r: r[key] < COPY[r['tier']] * SHARE.get(r['look3'], 1) - .005
        print('    ' + name)
        for t in sorted(set(r['tier'] for r in Q)):
            q = [r for r in Q if r['tier'] == t]; w = min(q, key=share)
            print('    tier %d, %2d throws: end size %.1f; depth middle %.2f, worst %.2f bh on %s, %s (%.2f of the end size there); under 0.9 of the end size %d; under the 26th\'s limit %d' % (
                t, len(q), END[t], mid([r[key] for r in q]), w[key], w['look3'], who(w), share(w), sum(share(r) < .9 for r in q), sum(map(low, q))))
        bad = [r for r in Q if share(r) < .9]
        if key == 'deep3': print('    %s: %d of %d at 0.9 of the end size or more%s' % ('PASS' if not bad else 'FAIL', len(Q) - len(bad), len(Q), ''.join('\n        %s: %.2f of %.2f bh, ring turned %.0f deg, cut %.1f bh aside' % (who(r), r[key], size(r), r['turn'], r.get('aside', 0)) for r in bad)))
        for g in sorted(set(r['look3'] for r in Q)):
            q = [r for r in Q if r['look3'] == g]
            print('    on %-8s %2d throws: depth middle at tiers 1 to 4 %s bh; share of the end size there, middle %.2f, worst %.2f' % (
                g, len(q), ' '.join('%.2f' % mid([r[key] for r in q if r['tier'] == t]) if any(r['tier'] == t for r in q) else '-' for t in (1, 2, 3, 4)), mid(list(map(share, q))), min(map(share, q))))
    ends(R, size, mid, who)
    off = [r for r in R if abs(r['at3'] - 3) > .5]
    if off: print('    READ MORE THAN HALF A BH OFF THE SPOT: %s' % ', '.join(map(who, off)))
    if 'bare' not in R[0]: return
    for turned in (False, True):   # a line that turns puts a cut made 3 bh behind the body beside its track
        q = [r for r in R if (r['turn'] >= 1) == turned]
        if not q: continue
        print('    THE LINE %s: %d throws, %d that hop, %d of them only by 1 bh or less; trench depth where the body stopped, %.2f bh at most' % ('TURNED' if turned else 'DID NOT TURN', len(q), sum(bool(r['hops']) for r in q), sum(bool(r['hops']) and all(h[1] - h[0] <= 1 for h in r['hops']) for r in q), max(r.get('under0', 0) for r in q)))
        if turned:
            for t in sorted(set(r['tier'] for r in q)):
                v = [r for r in q if r['tier'] == t]
                print('        tier %d, %d throws: the cut beside the track, middle %.1f, most %.1f bh; by more than 1 bh for %.0f bh of the slide, most %.0f' % (t, len(v), mid([r['aside'] for r in v]), max(r['aside'] for r in v), mid([r['asideBh'] for r in v]), max(r['asideBh'] for r in v)))
        for name, k in (('bare ground the body touched (under a fifth of the end size)', 'bare'), ('thin there (under half of it)', 'thin'), ('trench under a body in the air (over a fifth of it)', 'dug'), ('deep under it (over half)', 'dugDeep')):
            h = [r for r in q if r[k]]
            print('        %s: %d throws' % (name, len(h)))
            if not turned or k in ('dug', 'dugDeep'):
                for r in h: print('            %s, slid %.1f: at %s bh; hops %s' % (who(r), r['len'], ', '.join('%.1f to %.1f' % tuple(x) for x in r[k]), ', '.join('%.1f to %.1f%s' % (x[0], x[1], ' tumbling' if x[2] else '') for x in r['hops']) or 'none'))


def ends(R, size, mid, who):
    """The slope up to the body, and a body that comes down from a hop and lies: the logs from 22 December's night on have them. Throws a chase cut short are left out: their trench ends in a blow, not a stop."""
    Q = [r for r in R if r.get('end3') and r['how'] != 'CAUGHT']
    if not Q: return
    even = (.75, .5, .25)
    for key, name in (('end3', 'where the body went'), ('endS', 'along the line at the stop')):
        q = [r for r in Q if not r['air3'] and not (r['last'] and r['last'][0] < 3)]   # one stretch all the way: the slope has the whole 3 bh
        if q: print('    the slope up to the body, %s, %d throws: share of the end size at 2.25, 1.5 and 0.75 bh before the stop, middle %s, least %s (even: 0.75 0.50 0.25); under half of even at any of them %d' % (
            name, len(q), ' '.join('%.2f' % mid([r[key][k] / size(r) for r in q]) for k in range(3)), ' '.join('%.2f' % min(r[key][k] / size(r) for r in q) for k in range(3)), sum(any(r[key][k] / size(r) < even[k] / 2 for k in range(3)) for r in q)))
    b = [r for r in Q if r['bare1']]
    print('    bare ground in the last 3 bh (under a fifth of the even slope): %d of %d throws' % (len(b), len(Q)))
    h = [r for r in Q if r['last']]
    z = [r for r in h if r['last'][1] < .05]
    print('    down again after a hop: %d throws; no mark at all where they came down and lay: %d%s' % (len(h), len(z), ''.join('\n        %s: %.1f bh to the stop' % (who(r), r['last'][0]) for r in z)))


def ring(R):
    """How far the ring turned: under the slide, which is what bends the trench, from the first touch or 10 ticks after the release, whichever is later (logs before 22 December 21:00: from the touch); from 10 ticks after the release on, Game Design's row; and whether it still turns after the throw."""
    if not R or 'turnSlide' not in R[0]: return
    t = [r for r in R if r['turnSlide'] >= 1]
    print('    the ring turned 1 deg or more after the touch in %d of %d, %.1f deg at most; from the send on, %d, %.1f at most' % (len(t), len(R), max(r['turnSlide'] for r in R), sum(r['turn'] >= 1 for r in R), max(r['turn'] for r in R)))
    if 'turnRest' in R[0]:
        z = [r for r in R if r['turnRest'] >= .01]
        print('    from 10 ticks after the release until the stop or the catch: %s, it turned in %d of %d, %.2f deg at most; sent %d to %d ticks after the release' % ('PASS' if not z else 'FAIL', len(z), len(R), max(r['turnRest'] for r in R), min(r['sentAfter'] for r in R), max(r['sentAfter'] for r in R)))
    if 'turnAfter' in R[0]: print('    in the 1.5 s after the throw the ring turned again in %d of %d' % (sum(r['turnAfter'] >= .1 for r in R), len(R)))
    c = [r for r in R if r['how'] == 'CAUGHT']
    if c: print('    caught by the chase: %d of %d, %d of them before the first touch, %d in the air on a hop; caught %.0f bh along at the middle' % (len(c), len(R), sum(r['caught'] < 0 for r in c), sum(r['caughtAir'] for r in c), sorted(r['caught'] for r in c)[len(c) // 2]))


def same(new, old):
    """Whose length, height or stop changed: each arm against the older run's own arm (game), and the two arms of this run against each other."""
    k = lambda r: (r['planet'], r['side'], r['tier'], r.get('chase', 'none'))
    arm = lambda R, a: {k(r): r for r in R if r.get('arm', 'game') == a}
    N, O = load(new)[1], arm(load(old)[1], 'game')
    F = ['len', 'offHigh', 'how', 'v', 'bounces']
    print('== THE SAME THROWS, row by row')
    for name, A, B in [('game against the older run', arm(N, 'game'), O), ('try against the older run', arm(N, 'try'), O), ('game against try', arm(N, 'game'), arm(N, 'try'))]:
        both = [q for q in A if q in B]
        if not both: continue
        ch = [q for q in both if any(A[q][f] != B[q][f] for f in F)]
        print('%s: %d of %d unchanged in length, height and stop' % (name, len(both) - len(ch), len(both)))
        for q in ch: print('    planet %2d tier %d %-4s%s: %s' % (q[0], q[2], q[1], '' if q[3] == 'none' else ' chase ' + q[3], ', '.join('%s %s -> %s' % (f, B[q][f], A[q][f]) for f in F if A[q][f] != B[q][f])))


def late_line(name, R):
    c = [r for r in R if r['cross']]; n = [r for r in R if not r['cross']]
    return '%-24s %3d throws | cross a crater %3d, over 5 bh up %3d, good %3d | cross none %3d, over 5 bh up %3d, good %3d | highest %.0f bh' % (
        name, len(R), len(c), ups(c), sum(map(good, c)), len(n), ups(n), sum(map(good, n)), max(map(high, R)) if R else 0)


def buried(R):
    """How far over and under the ground as drawn they slid: the logs from 22 December's evening on have it."""
    if not R or 'under' not in R[0]: return
    for t in sorted(set(r['tier'] for r in R)):
        Q = [r for r in R if r['tier'] == t]
        u = sorted(r['under'] for r in Q); o = sorted(r['over'] for r in Q)
        print('    tier %d: under the drawn ground, median %.1f, most %.1f bh, more than half a bh for %d ticks at most%s; over it while sliding, most %.1f bh, for %d ticks at most' % (
            t, u[len(u) // 2], u[-1], max(r['underT'] for r in Q), ', tumbling there in %d throws, %d ticks at most' % (sum(r['dugIn'] > 0 for r in Q), max(r['dugIn'] for r in Q)) if 'dugIn' in Q[0] else '', o[-1], max(r['overT'] for r in Q)))


def row(r):
    return '    planet %2d %s tier %d %-4s: up %.1f bh, slid %.1f, trench %.1f, ended %s at %d%s' % (
        r['planet'], 'after %d s' % r['at'] if 'at' in r else 'first', r['tier'], r['side'], high(r), r['len'], r['trench'], r['how'], r['v'],
        '; crossed %.1f bh deep, %.1f wide; left the ground %s' % (r['deepest'], r['widest'], ', '.join('%s at %.0f bh (u %.2f, rose %.1f)' % (l['why'], l['at'], l['u'], l['high']) for l in r['leaves']) or 'never') if 'cross' in r else
        '; slope ahead %.0f/%.0f deg; %s' % (r['slope2'], r['slope20'], ', '.join(r['hits']) or 'hit nothing'))


def show(title, files, full):
    late, first, skip = load(files)
    print('== ' + title)
    if not late and not first: sys.exit('no throws in these logs')
    g = lambda r: (r.get('dish', ''), r.get('chase', 'none'), r.get('arm', 'game'))
    for d, c, a in sorted(set(map(g, first)), key=lambda k: (k[0], k[1] != 'none', k[1], k[2])):
        R = [r for r in first if g(r) == (d, c, a)]
        a += '' if c == 'none' else ', chase ' + c
        print('first throws, %s%s: %d of %d good, %d over 5 bh up, highest %.0f bh, no trench (under 1 bh) %d' % (a, ' dish ' + d if d else '', sum(map(good, R)), len(R), ups(R), max(map(high, R)), sum(r['trench'] < 1 for r in R)))
        for t in sorted(set(r['tier'] for r in R)):
            Q = [r for r in R if r['tier'] == t]
            m = lambda k: sorted(r[k] for r in Q)[len(Q) // 2]
            print('  tier %d: %d of %d good, %d over 5 bh up; middle slide %.0f bh, trench %.0f' % (t, sum(map(good, Q)), len(Q), ups(Q), m('len'), m('trench')))
        buried(R); ring(R); deep3(R)
        if full:
            for r in R:
                if high(r) > 5 or not good(r): print(row(r))
    for chase, arm in sorted(set((r.get('chase', 'none'), r['arm']) for r in late), key=lambda k: (k[0] != 'none', k)):
        A = [r for r in late if (r.get('chase', 'none'), r['arm']) == (chase, arm)]
        if chase != 'none': arm += ' ' + chase
        print(late_line(arm + ', all', A))
        for a in sorted(set(r['at'] for r in A)): print(late_line('  after %d s' % a, [r for r in A if r['at'] == a]))
        for t in sorted(set(r['tier'] for r in A)): print(late_line('  tier %d' % t, [r for r in A if r['tier'] == t]))
        P = {}
        for r in A: P.setdefault((r['at'], r['planet']), []).append(r)
        for a in sorted(set(k[0] for k in P)):
            Q = [v for k, v in P.items() if k[0] == a]
            print('  places after %d s: %d; a crater on some throw %d; a throw over 5 bh up %d' % (a, len(Q), sum(any(r['cross'] for r in v) for v in Q), sum(any(high(r) > 5 for r in v) for v in Q)))
        print('  not sent %d; throws the lip rule touched where no crater is %d' % (sum(r['how'] == 'NOT SENT' for r in A), sum(r['ghost'] > 0 for r in A)))
        buried(A); ring(A); deep3(A)
        if full:
            for r in A:
                if high(r) > 5 or not good(r): print(row(r))
    K = {}   # the same throw in both arms
    for r in late: K.setdefault((r['planet'], r['at'], r['side'], r['tier'], r.get('chase', 'none')), {})[r['arm']] = r
    for chase in sorted(set(k[4] for k in K), key=lambda c: (c != 'none', c)):
        B = [v for k, v in K.items() if len(v) == 2 and k[4] == chase]
        if not B: continue
        if chase != 'none': print('chase ' + chase)
        for name, Q in [('some crater in the way (either arm)', [v for v in B if v['game']['cross'] or v['try']['cross']]), ('none', [v for v in B if not v['game']['cross'] and not v['try']['cross']])]:
            g = [v['game'] for v in Q]; t = [v['try'] for v in Q]
            print('pairs, %s: %d; good game %d, try %d; over 5 bh up game %d, try %d; better in game %d, worse %d' % (name, len(Q), sum(map(good, g)), sum(map(good, t)), ups(g), ups(t),
                sum(good(v['game']) and not good(v['try']) for v in Q), sum(good(v['try']) and not good(v['game']) for v in Q)))
    for s in skip: print('  ' + s)


a = sys.argv[1:]
full = '--list' in a
a = [x for x in a if x != '--list']
j = a.index('--same') if '--same' in a else len(a)
older = a[j + 1:]; a = a[:j]
if not a: sys.exit(__doc__)
i = a.index('--before') if '--before' in a else len(a)
if a[i + 1:]: show('BEFORE', a[i + 1:], False)
show('NOW' if a[i + 1:] else 'THE RUN', a[:i], full)
if older: same(a[:i], older)
