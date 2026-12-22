import csv, sys

# read.py <csv>...: per run, the frame's wall time, the GPU's, the sim's and the view's; then the frames with a body over 2,000 units a second, the frames with a
# house drawn open, those with two beams meeting, and the still picture without and with a meeting (a driver with no such columns gives the first two only)
def q(v, p):
    s = sorted(v)
    return s[min(len(s) - 1, int(p * len(s)))] if s else 0.0

for path in sys.argv[1:]:
    every = list(csv.DictReader(open(path)))
    rows = [r for r in every if int(r.get('arm') or 0) == 0]
    g = lambda r, k: float(r[k])
    cols = {
        'wall ms': [g(r, 'wall_us') / 1000.0 for r in rows],
        'gpu ms': [g(r, 'gpu_us') / 1000.0 for r in rows],
        'sim tick ms': [g(r, 'sim_us') / 1000.0 for r in rows],
        'view ms': [g(r, 'view_ms') for r in rows],
    }
    print('%s: %d frames, last tick %s, wave %s, falls %d, over 20 ms wall %d, over 33 ms wall %d' % (
        path.split('/')[-1].split('\\')[-1], len(rows), rows[-1]['tick'], rows[-1]['wave'], sum(int(r['falls']) for r in rows),
        sum(1 for v in cols['wall ms'] if v > 20), sum(1 for v in cols['wall ms'] if v > 33.4)))
    for k, v in cols.items():
        print('   %-24s mean %6.2f  p50 %6.2f  p95 %6.2f  p99 %6.2f  max %7.2f' % (k, sum(v) / len(v), q(v, .5), q(v, .95), q(v, .99), max(v)))
    fast = [(g(r, 'wall_us') / 1000.0, g(r, 'view_ms')) for r in rows if g(r, 'max_speed') > 2000]
    if fast:
        print('   fast-body frames %d: wall p50 %.2f, view p50 %.2f p95 %.2f' % (len(fast), q([a for a, b in fast], .5), q([b for a, b in fast], .5), q([b for a, b in fast], .95)))
    else:
        print('   no frame had a body over 2,000 units a second')
    falls = [max(cols['wall ms'][i:i + 3]) for i, r in enumerate(rows) if int(r['falls']) > 0]
    print('   frame rate %.1f; over 33.4 ms %.1f%%; house falls %d frames, worst of the 3 frames from each: p50 %.1f max %.1f' % (
        1000.0 * len(rows) / sum(cols['wall ms']), 100.0 * sum(1 for v in cols['wall ms'] if v > 33.4) / len(rows), len(falls), q(falls, .5), max(falls or [0])))

    if 'open' in rows[0]:
        for label, pick in (('house open', [r for r in rows if int(r['open']) > 0]), ('no house open', [r for r in rows if int(r['open']) == 0]),
                            ('beams meeting', [r for r in rows if int(r['clash'])])):
            if pick:
                print('   %-14s %5d frames, most open %2d: wall p50 %.1f p95 %.1f, view p50 %.2f p95 %.2f, gpu p50 %.2f' % (
                    label, len(pick), max(int(r['open']) for r in pick), q([g(r, 'wall_us') / 1000.0 for r in pick], .5), q([g(r, 'wall_us') / 1000.0 for r in pick], .95),
                    q([g(r, 'view_ms') for r in pick], .5), q([g(r, 'view_ms') for r in pick], .95), q([g(r, 'gpu_us') / 1000.0 for r in pick], .5)))
            else:
                print('   %-14s no frame' % label)
        for arm, label in ((1, 'still, no beams'), (2, 'still, two meeting')):
            pick = [r for r in every if int(r['arm']) == arm]
            if pick:
                print('   %-18s %4d frames: view p50 %.2f p95 %.2f, render cpu p50 %.2f, gpu p50 %.2f p95 %.2f, wall p50 %.1f' % (
                    label, len(pick), q([g(r, 'view_ms') for r in pick], .5), q([g(r, 'view_ms') for r in pick], .95), q([g(r, 'rcpu_us') / 1000.0 for r in pick], .5),
                    q([g(r, 'gpu_us') / 1000.0 for r in pick], .5), q([g(r, 'gpu_us') / 1000.0 for r in pick], .95), q([g(r, 'wall_us') / 1000.0 for r in pick], .5)))
