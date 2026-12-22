"""Reads late_throw.gd's and first_throw.gd's logs (Combat, 22 December 2026; docs/combat/the-throw.md sections 8 and 9).
  python late_read.py <log> [<log> ...] [--before <log> ...]   the counts; with --before, the same counts of the older run beside them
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


def late_line(name, R):
    c = [r for r in R if r['cross']]; n = [r for r in R if not r['cross']]
    up = lambda Q: sum(r['high'] > 5 for r in Q)
    return '%-24s %3d throws | cross a crater %3d, over 5 bh up %3d, good %3d | cross none %3d, over 5 bh up %3d, good %3d | highest %.0f bh' % (
        name, len(R), len(c), up(c), sum(map(good, c)), len(n), up(n), sum(map(good, n)), max([r['high'] for r in R] or [0]))


def show(title, files):
    late, first, skip = load(files)
    print('== ' + title)
    if not late and not first: sys.exit('no throws in these logs')
    for d in sorted(set(r.get('dish', '') for r in first)):
        R = [r for r in first if r.get('dish', '') == d]
        print('first throws%s: %d of %d good, %d over 5 bh up, highest %.0f bh' % (' dish ' + d if d else '', sum(map(good, R)), len(R), sum(r['offHigh'] > 5 for r in R), max(r['offHigh'] for r in R)))
    for arm in sorted(set(r['arm'] for r in late)):
        A = [r for r in late if r['arm'] == arm]
        print(late_line(arm + ', all', A))
        for a in sorted(set(r['at'] for r in A)): print(late_line('  after %d s' % a, [r for r in A if r['at'] == a]))
        for t in sorted(set(r['tier'] for r in A)): print(late_line('  tier %d' % t, [r for r in A if r['tier'] == t]))
        P = {}
        for r in A: P.setdefault((r['at'], r['planet']), []).append(r)
        for a in sorted(set(k[0] for k in P)):
            Q = [v for k, v in P.items() if k[0] == a]
            print('  places after %d s: %d; a crater on some throw %d; a throw over 5 bh up %d' % (a, len(Q), sum(any(r['cross'] for r in v) for v in Q), sum(any(r['high'] > 5 for r in v) for v in Q)))
        print('  not sent %d; throws the lip rule touched where no crater is %d' % (sum(r['how'] == 'NOT SENT' for r in A), sum(r['ghost'] > 0 for r in A)))
    for s in skip: print('  ' + s)


a = sys.argv[1:]
if not a: sys.exit(__doc__)
i = a.index('--before') if '--before' in a else len(a)
if a[i + 1:]: show('BEFORE', a[i + 1:])
show('NOW' if a[i + 1:] else 'THE RUN', a[:i])
