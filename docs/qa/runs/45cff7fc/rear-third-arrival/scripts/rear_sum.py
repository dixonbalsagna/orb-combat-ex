# The rear third, switch on against off: python rear_sum.py <folder of out/*.out, or a .jsonl of the same lines>
import sys, os, json, glob, statistics as st

def load(path):
    R = {}
    if os.path.isdir(path):
        for f in glob.glob(os.path.join(path, '*.out')):
            arm, n, seed = os.path.basename(f)[:-4].split('_')
            text = open(f, encoding='utf-8', errors='replace').read()
            if '\nEXIT 0' not in text:
                continue
            line = next(l for l in text.split('\n') if l.startswith('PILE {'))
            R[(arm, int(n), int(seed))] = json.loads(line[5:])
    else:
        for l in open(path, encoding='utf-8'):
            j = json.loads(l)
            R[(j['arm'], j['players'], j['seed'])] = j['run']
    return R

def med(a): return st.median(a)
def span(a, f='%.1f'): return (f + ' (' + f + ' to ' + f + ')') % (med(a), min(a), max(a))

def arm(R, a, n):
    keys = sorted(k for k in R if k[0] == a and k[1] == n)
    return keys, [R[k] for k in keys]

def report(R, n):
    both = sorted(set(k[2] for k in R if k[0] == 'on' and k[1] == n) & set(k[2] for k in R if k[0] == 'off' and k[1] == n))
    print('\n## %s, %d seeds (%d to %d), both arms' % ('Alone' if n == 1 else 'Two players', len(both), both[0], both[-1]) if both else '\nno pairs for %d' % n)
    if not both:
        return
    for a in ('off', 'on'):
        rs = [R[(a, n, s)] for s in both]
        mins = [r['runT'] / 3600.0 for r in rs]
        w8 = [r['waveTicks'][7] / 60.0 for r in rs if len(r.get('waveTicks', [])) >= 8]
        print('### switch %s' % a)
        print('run, minutes: %s; reached wave 8: %d of %d; runs over: %s' % (span(mins, '%.2f'), len(w8), len(rs), sorted(set(r['over'] for r in rs))))
        print('wave 8, s: median %.1f, mean %.1f, %.1f to %.1f; 60 s or more: %d of %d' % (med(w8), st.mean(w8), min(w8), max(w8), sum(x >= 60.0 for x in w8), len(w8)))
        for s in range(n):
            sw = [r['rear']['all'][s] / m for r, m in zip(rs, mins)]
            cu = [r['rear']['cue'][s] / m for r, m in zip(rs, mins)]
            lost = [100 * r['lost'][s] for r in rs]
            held = [r['rear']['heldTicks'][s] / 60.0 / m for r, m in zip(rs, mins)]
            print('player %d: pack swings a minute %s; warned a minute %s; runs outside 3 to 7: %d of %d' % (s + 1, span(sw), span(cu), sum(not 3 <= x <= 7 for x in cu), len(cu)))
            print('  body lost %%: median %.0f, mean %.1f, %.0f to %.0f; runs under 20: %d, over 45: %d' % (med(lost), st.mean(lost), min(lost), max(lost), sum(x < 20 for x in lost), sum(x > 45 for x in lost)))
            print('  held back, body-seconds a minute: %s' % span(held))
            am = [r['rear']['arrMiss'][s] / m for r, m in zip(rs, mins)]
            print("  misses the rule causes (unwarned, judged on arrival, reason rear), a minute: %s; runs over 6: %d of %d; Encounter's count of touches from the rear third with no warning: %d (rule is 0)" % (span(am), sum(x > 6 for x in am), len(am), sum(r['rear']['rowBad'][s] for r in rs)))
        q = [r['qa'] for r in rs]
        if a == 'on':
            print('longest one body was held without a break: %.1f s; holds over 2 s: %d' % (max(x['heldMax'] for x in q) / 60.0, sum(x['held2s'] for x in q)))
            print('warned blows that resolved: %d; shortest warning to blow %d ticks; under 30: %d (Encounter\'s count of wind-ups planned under 30: %d)' % (
                sum(x['warnedLanded'] for x in q), min(x['leadMin'] for x in q), sum(x['leadShort'] for x in q), sum(sum(r['rear']['short']) for r in rs)))
            print('closest two warnings at one player: %d ticks; closest two warned blows: %d ticks; gap %d (Encounter\'s count of too-close pairs: %d)' % (
                min(min(x['warnGapMin'][:n]) for x in q), min(min(x['landGapMin'][:n]) for x in q), q[0]['gapTicks'], sum(sum(r['rear']['close']) for r in rs)))
            print('at the wind-up: warned from outside the rear third %d; from inside it and not warned %d' % (sum(x['warnedNotRear'] for x in q), sum(x['rearNotWarned'] for x in q)))
        land, how = {}, {}
        for x in q:
            for k, v in x['rearAtLand'].items(): land[k] = land.get(k, 0) + v
            for k, v in x['rearAtLandUnwarned'].items(): how[k] = how.get(k, 0) + v
        total_min = sum(mins) * n
        for label, outs in (('every outcome', ('hit', 'guarded', 'blocked', 'miss', 'dodged')), ('that touched (hit, guarded, blocked)', ('hit', 'guarded', 'blocked'))):
            w = sum(land.get('warned ' + o, 0) for o in outs)
            u = sum(land.get('unwarned ' + o, 0) for o in outs)
            print('blows arriving from the rear third, %s: %.1f a minute per player; warned %d, not warned %d (%.0f%%)' % (label, (w + u) / total_min, w, u, 100.0 * u / max(1, w + u)))
        if a == 'on':
            turned = sum(v for k, v in how.items() if k.endswith('you turned'))
            same = sum(v for k, v in how.items() if k.endswith('it came round'))
            print('the unwarned ones (switch on): the player faced another way than at the wind-up %d; same facing, one of them had moved %d' % (turned, same))
        print('unmatched blow events: %d' % sum(x.get('unmatched', 0) for x in q))
    d = [R[('on', n, s)]['lost'][0] - R[('off', n, s)]['lost'][0] for s in both]
    w = [(R[('on', n, s)]['waveTicks'][7] - R[('off', n, s)]['waveTicks'][7]) / 60.0 for s in both if len(R[('on', n, s)]['waveTicks']) >= 8 and len(R[('off', n, s)]['waveTicks']) >= 8]
    print('paired, on minus off: player 1 body lost %+.1f points (mean); wave 8 %+.1f s (mean), %+.1f (median)' % (100 * st.mean(d), st.mean(w), med(w)))

R = load(sys.argv[1])
report(R, 1)
report(R, 2)
