"""pp_sum.py <out dir> [level]: the on-arm pre-brink split, from onarm_probe.gd's WAVE lines (hard_off_*.out against hard_on_*.out). Pairs by
(arm, seed). Prints: match length, the first brink (either fighter) and the loser's, off / on / on - off; the seconds before the first brink
by bucket (their differences add up to the first brink's); wear before each fighter's own first brink by source (both fighters), a match and
a minute; the unknown and faded wear. Scratch tool (Simulation)."""
import glob
import json
import os
import statistics
import sys

d = sys.argv[1]
level = sys.argv[2] if len(sys.argv) > 2 else "hard"
BUCKETS = ["struggle", "beam", "grab", "back", "running", "exchange", "apart"]


def load(sw):
    out = {}
    for f in sorted(glob.glob(os.path.join(d, "%s_%s_*.out" % (level, sw)))):
        arm = os.path.basename(f)[:-4].split("_")[-1]
        for line in open(f, encoding="utf-8", errors="replace"):
            if line.startswith("WAVE {"):
                w = json.loads(line[5:])
                if not w.get("walled"):
                    out[(arm, int(w["seed"]))] = w
    return out


def group(k):
    base = k.split("/")[0]
    return k if "/" in k else base


off, on = load("off"), load("on")
keys = sorted(set(off) & set(on))
print("pairs: %d (off %d, on %d)" % (len(keys), len(off), len(on)))
if not keys:
    sys.exit(0)
md = lambda xs: statistics.median(xs) if xs else float("nan")
mn = lambda xs: statistics.mean(xs) if xs else float("nan")


def row(name, f):
    a = [f(off[k]) for k in keys]
    b = [f(on[k]) for k in keys]
    a2 = [x for x in a if x is not None]
    b2 = [x for x in b if x is not None]
    print("%-46s off median %6.1f mean %6.1f | on median %6.1f mean %6.1f | on - off, mean %+6.1f" % (name, md(a2), mn(a2), md(b2), mn(b2), mn(b2) - mn(a2)))


def loserBrink(w):
    L = (w.get("ko") or {}).get("loser")
    if L is None:
        return None
    b = w["split"]["brink"][int(L)]
    return b if b >= 0 else None


row("match length, s", lambda w: float(w["T"]))
row("first brink (either fighter), s", lambda w: w["split"]["first"] if w["split"]["first"] >= 0 else float(w["T"]))
row("the loser's first brink, s", loserBrink)
print()
print("seconds before the first brink, by what is happening (a match, mean):")
tot = [0.0, 0.0]
for b in BUCKETS:
    a = mn([float(off[k]["split"]["pre"].get(b, 0.0)) for k in keys])
    c = mn([float(on[k]["split"]["pre"].get(b, 0.0)) for k in keys])
    tot[0] += a
    tot[1] += c
    print("  %-10s off %6.1f   on %6.1f   on - off %+6.1f" % (b, a, c, c - a))
print("  %-10s off %6.1f   on %6.1f   on - off %+6.1f   (= the first brink's mean difference)" % ("all", tot[0], tot[1], tot[1] - tot[0]))
print()
print("over the whole match, by what is happening (a match, mean):")
for b in BUCKETS:
    a = mn([float(off[k]["split"]["all"].get(b, 0.0)) for k in keys])
    c = mn([float(on[k]["split"]["all"].get(b, 0.0)) for k in keys])
    print("  %-10s off %6.1f   on %6.1f   on - off %+6.1f" % (b, a, c, c - a))
print()
print("wear before each fighter's own first brink, by source (both fighters; a match, mean): damage, wear; and wear a minute of that time")


def ledger(w):
    out = {}
    for i in range(2):
        for k, v in w["split"]["wear"][i].items():
            g = group(k)
            cur = out.get(g, [0.0, 0.0])
            out[g] = [cur[0] + float(v[0]), cur[1] + float(v[1])]
    return out


def preTime(w):   # both fighters' time before their own first brink, minutes
    s = 0.0
    for i in range(2):
        b = w["split"]["brink"][i]
        s += (b if b >= 0 else float(w["T"])) / 60.0
    return s


lo = [ledger(off[k]) for k in keys]
lc = [ledger(on[k]) for k in keys]
to = mn([preTime(off[k]) for k in keys])
tc = mn([preTime(on[k]) for k in keys])
srcs = sorted(set(g for l in lo + lc for g in l), key=lambda g: -mn([l.get(g, [0, 0])[1] for l in lc + lo]))
sw = [0.0, 0.0]
for g in srcs:
    a = mn([l.get(g, [0.0, 0.0])[1] for l in lo])
    c = mn([l.get(g, [0.0, 0.0])[1] for l in lc])
    da = mn([l.get(g, [0.0, 0.0])[0] for l in lo])
    dc = mn([l.get(g, [0.0, 0.0])[0] for l in lc])
    sw[0] += a
    sw[1] += c
    print("  %-26s damage off %7.0f on %7.0f | wear off %7.0f on %7.0f (on - off %+7.0f) | a minute off %6.1f on %6.1f" % (g, da, dc, a, c, c - a, a / to, c / tc))
print("  %-26s wear off %7.0f on %7.0f; both fighters' minutes before their brinks off %.1f on %.1f; wear a minute off %.1f on %.1f" % ("all", sw[0], sw[1], to, tc, sw[0] / to, sw[1] / tc))
print("  unknown wear (a rise with no damage event): off %.0f on %.0f; faded: off %.0f on %.0f" % (
    mn([sum(off[k]["split"]["unknown"]) for k in keys]), mn([sum(on[k]["split"]["unknown"]) for k in keys]),
    mn([sum(off[k]["split"]["fade"]) for k in keys]), mn([sum(on[k]["split"]["fade"]) for k in keys])))
