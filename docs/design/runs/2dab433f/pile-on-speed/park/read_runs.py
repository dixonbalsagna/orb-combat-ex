# Reads the speed probe's JSON files (Game Design, 2026-12-14): the pack's speed, arrivals on screen, fall to next demand, the run.
import json, sys, bisect, statistics as st
SP = sys.argv[1]
NAMES = sys.argv[2:]

def pct(xs, q):
    if not xs:
        return None
    xs = sorted(xs)
    return xs[min(len(xs) - 1, int(q * len(xs)))]

def mmss(t):
    return "%d:%02d" % (t // 3600, (t // 60) % 60) if t >= 0 else "not over"

for name in NAMES:
    d = json.load(open(f"{SP}/spd1-{name}.json"))
    c = d["circ"]
    bs = c["n"] / 60.0
    hist = c["hist"]
    tot = sum(hist)
    acc = 0
    p90 = None
    for i, h in enumerate(hist):
        acc += h
        if p90 is None and acc >= 0.9 * tot:
            p90 = i + 1
    arr = d["arrivals"]
    ent = [a[1] - a[0] for a in arr if a[1] >= 0]
    seen = [a[3] - a[1] for a in arr if a[1] >= 0 and a[3] >= 0]
    seen25 = [a[3] - a[2] for a in arr if a[2] >= 0 and a[3] >= 0]
    nowind = sum(1 for a in arr if a[3] < 0)
    winds = sorted(d["winds"])
    ons = sorted(a[1] for a in arr if a[1] >= 0)
    gaps, gw, ga = [], [], []
    for tf in d["falls"]:
        i = bisect.bisect_right(winds, tf)
        j = bisect.bisect_right(ons, tf)
        nw = winds[i] - tf if i < len(winds) else None
        na = ons[j] - tf if j < len(ons) else None
        if nw is not None:
            gw.append(nw)
        if na is not None:
            ga.append(na)
        cand = [x for x in (nw, na) if x is not None]
        if cand:
            gaps.append(min(cand))
    hpLost = (d["hp0"] - d["hpEnd"]) / d["maxhp"]
    print(f"== {name}: sm {d['sm']} refill {d['rt']} entrance x{d['rs']} | run {mmss(d['endT'])} (over {d['over']}), falls {len(d['falls'])}, wind-ups {len(winds)} ({len(winds) / max(1, d['endT']) * 3600:.0f}/min), pack outcomes {d['outcomes']}, body lost {hpLost:.0%} downs {d['downs']}")
    print(f"   circling: mean {c['sum'] / max(1, c['n']):.1f} bh/s (vs you {c['rel'] / max(1, c['n']):.1f}), p90 {p90} bh/s, reversals {c['rev'] / bs:.2f}/s, coin turns {d['coin'] / bs:.2f}/s, per body")
    print(f"   arrival: entrance to on-screen (20 bh) median {pct(ent, .5)} ticks; on screen before its first wind-up median {pct(seen, .5)} p10 {pct(seen, .1)} min {min(seen) if seen else None} ticks (25 bh view: median {pct(seen25, .5)}); felled before winding {nowind}/{len(arr)}")
    print(f"   fall to next demand (a wind-up at you or a body entering the picture): median {pct(gaps, .5)} p10 {pct(gaps, .1)}; under 15 ticks {sum(1 for g in gaps if g < 15) / max(1, len(gaps)):.0%}; to next wind-up median {pct(gw, .5)}, to next arrival on screen median {pct(ga, .5)}")
    w = d["waves"]
    print(f"   waves start (ticks): {[x[1] for x in w]}")
