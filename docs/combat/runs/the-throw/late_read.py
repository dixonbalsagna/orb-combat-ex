"""Reads late_throw.gd's and first_throw.gd's logs (Combat, 22 December 2026; docs/combat/the-throw.md sections 8 to 10).
  python late_read.py <log> [<log> ...] [--before <log> ...] [--list] [--same <log> ...]   the counts; with --before, the same counts of the older run beside them; --list, every throw over 5 bh up or not good;
  --same, first throws row by row against an older run: whose length, height or stop changed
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
    """The depth 3 bh before the body, by tier, against Game Design's end size for the ground there."""
    R = [r for r in R if 'deep3' in r]
    for t in sorted(set(r['tier'] for r in R)):
        Q = [r for r in R if r['tier'] == t]; d = sorted(r['deep3'] for r in Q)
        need = lambda r, T: min(T[t] * SHARE.get(r['look3'], 1), .3 if r['look3'] == 'ice' else 9) - .005
        print('    tier %d, 3 bh before the body: least %.2f, middle %.2f, most %.2f bh; at the end size %d of %d, at the copy\'s least %d; in the air over it %d%s' % (
            t, d[0], d[len(d) // 2], d[-1], sum(r['deep3'] >= need(r, END) for r in Q), len(Q), sum(r['deep3'] >= need(r, COPY) for r in Q), sum(r['air3'] for r in Q), '; READ OFF THE SPOT %d' % sum(abs(r['at3'] - 3) > .5 for r in Q) if any(abs(r['at3'] - 3) > .5 for r in Q) else ''))


def same(new, old):
    k = lambda r: (r['planet'], r['side'], r['tier'], r.get('arm', 'game'))
    O = {k(r): r for r in load(old)[1]}; N = [r for r in load(new)[1] if k(r) in O]
    print('== THE SAME THROWS, row by row: %d' % len(N))
    if not N: sys.exit('no throw is in both')
    F = ['len', 'offHigh', 'how', 'v', 'bounces']
    for a in sorted(set(k(r)[3] for r in N)):
        Q = [r for r in N if k(r)[3] == a]; ch = [r for r in Q if any(r[f] != O[k(r)][f] for f in F)]
        print('%s: %d of %d unchanged in length, height and stop' % (a, len(Q) - len(ch), len(Q)))
        for r in ch: print('    planet %2d tier %d %-4s: %s' % (r['planet'], r['tier'], r['side'], ', '.join('%s %s -> %s' % (f, O[k(r)][f], r[f]) for f in F if r[f] != O[k(r)][f])))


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
    for d, a in sorted(set((r.get('dish', ''), r.get('arm', 'game')) for r in first)):
        R = [r for r in first if (r.get('dish', ''), r.get('arm', 'game')) == (d, a)]
        print('first throws, %s%s: %d of %d good, %d over 5 bh up, highest %.0f bh, no trench (under 1 bh) %d' % (a, ' dish ' + d if d else '', sum(map(good, R)), len(R), ups(R), max(map(high, R)), sum(r['trench'] < 1 for r in R)))
        for t in sorted(set(r['tier'] for r in R)):
            Q = [r for r in R if r['tier'] == t]
            m = lambda k: sorted(r[k] for r in Q)[len(Q) // 2]
            print('  tier %d: %d of %d good, %d over 5 bh up; middle slide %.0f bh, trench %.0f' % (t, sum(map(good, Q)), len(Q), ups(Q), m('len'), m('trench')))
        buried(R); deep3(R)
        if full:
            for r in R:
                if high(r) > 5 or not good(r): print(row(r))
    for arm in sorted(set(r['arm'] for r in late)):
        A = [r for r in late if r['arm'] == arm]
        print(late_line(arm + ', all', A))
        for a in sorted(set(r['at'] for r in A)): print(late_line('  after %d s' % a, [r for r in A if r['at'] == a]))
        for t in sorted(set(r['tier'] for r in A)): print(late_line('  tier %d' % t, [r for r in A if r['tier'] == t]))
        P = {}
        for r in A: P.setdefault((r['at'], r['planet']), []).append(r)
        for a in sorted(set(k[0] for k in P)):
            Q = [v for k, v in P.items() if k[0] == a]
            print('  places after %d s: %d; a crater on some throw %d; a throw over 5 bh up %d' % (a, len(Q), sum(any(r['cross'] for r in v) for v in Q), sum(any(high(r) > 5 for r in v) for v in Q)))
        print('  not sent %d; throws the lip rule touched where no crater is %d' % (sum(r['how'] == 'NOT SENT' for r in A), sum(r['ghost'] > 0 for r in A)))
        buried(A)
        if full:
            for r in A:
                if high(r) > 5 or not good(r): print(row(r))
    K = {}   # the same throw in both arms
    for r in late: K.setdefault((r['planet'], r['at'], r['side'], r['tier']), {})[r['arm']] = r
    B = [v for v in K.values() if len(v) == 2]
    if B:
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
