"""pp_sum2.py <out dir> [level]: F7 (a)'s read, from onarm_probe2.gd's WAVE lines: hard_base_*.out (the window-4 target tree, QA's six rows on)
against hard_lever_*.out (the same with spell-fade.patch). Pairs by (arm, seed). Prints match length (median, mean, p10, and against 480 with
the lone-cell tolerance of 30 s), the first brink, the seconds before it by bucket, the fade in flee spells (both fighters, the whole match to
the K.O.), the fade by bucket (apart reported), the seconds a flee spell was on, and K.O.s. Scratch tool (Simulation)."""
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
                out[(arm, int(w["seed"]))] = w
    return out


A, B = load("base"), load("lever")
keys = sorted(set(A) & set(B))
print("pairs: %d (base %d, lever %d); walled: base %d, lever %d" % (len(keys), len(A), len(B), sum(1 for k in keys if A[k].get("walled")), sum(1 for k in keys if B[k].get("walled"))))
if not keys:
    sys.exit(0)
md = lambda xs: statistics.median(xs) if xs else float("nan")
mn = lambda xs: statistics.mean(xs) if xs else float("nan")


def p10(xs):
    s = sorted(xs)
    return s[max(0, int(round(0.1 * (len(s) - 1))))] if s else float("nan")


def row(name, f):
    a = [x for x in (f(A[k]) for k in keys) if x is not None]
    b = [x for x in (f(B[k]) for k in keys) if x is not None]
    print("%-44s base median %6.1f mean %6.1f p10 %6.1f | lever median %6.1f mean %6.1f p10 %6.1f | lever - base, mean %+6.1f, median %+6.1f" % (
        name, md(a), mn(a), p10(a), md(b), mn(b), p10(b), mn(b) - mn(a), md(b) - md(a)))
    return a, b


la, lb = row("match length, s", lambda w: float(w["T"]))
row("first brink (either fighter), s", lambda w: w["split"]["first"] if w["split"]["first"] >= 0 else float(w["T"]))
for arm in ["default", "swap"]:
    a = [float(A[k]["T"]) for k in keys if k[0] == arm]
    b = [float(B[k]["T"]) for k in keys if k[0] == arm]
    print("  %-8s match length median: base %.1f, lever %.1f" % (arm, md(a), md(b)))
print("Hard on's median against 480 (lone-cell tolerance 30 s): base %.1f (%+.1f), lever %.1f (%+.1f): %s" % (
    md(la), md(la) - 480.0, md(lb), md(lb) - 480.0, "within" if md(lb) <= 510.0 else "OVER the tolerance"))
print()
print("seconds before the first brink, by what is happening (a match, mean):")
for b in BUCKETS:
    x = mn([float(A[k]["split"]["pre"].get(b, 0.0)) for k in keys])
    y = mn([float(B[k]["split"]["pre"].get(b, 0.0)) for k in keys])
    print("  %-10s base %6.1f   lever %6.1f   lever - base %+6.1f" % (b, x, y, y - x))
print()
fsA = [sum(A[k]["split"]["fadeSpell"]) for k in keys]
fsB = [sum(B[k]["split"]["fadeSpell"]) for k in keys]
print("fade in flee spells (both fighters, to the K.O.; a match): base mean %.0f, lever mean %.0f, lever max %.0f; matches with any: base %d, lever %d" % (
    mn(fsA), mn(fsB), max(fsB), sum(1 for x in fsA if x > 0), sum(1 for x in fsB if x > 0)))
print("seconds a flee spell was on (a match): base %.1f, lever %.1f" % (mn([float(A[k]["split"]["spellT"]) for k in keys]), mn([float(B[k]["split"]["spellT"]) for k in keys])))
print("fade by bucket (both fighters, to the K.O.; a match, mean):")
for b in BUCKETS:
    x = mn([sum(float(A[k]["split"]["fadeB"][i].get(b, 0.0)) for i in range(2)) for k in keys])
    y = mn([sum(float(B[k]["split"]["fadeB"][i].get(b, 0.0)) for i in range(2)) for k in keys])
    print("  %-10s base %9.0f   lever %9.0f   lever - base %+9.0f" % (b, x, y, y - x))
print("fade before each fighter's own brink (both; a match): base %.0f, lever %.0f" % (mn([sum(A[k]["split"]["fade"]) for k in keys]), mn([sum(B[k]["split"]["fade"]) for k in keys])))
ko = lambda W: sum(1 for k in keys if (W[k].get("ko") or {}).get("loser") is not None)
print("K.O.s: base %d of %d, lever %d of %d" % (ko(A), len(keys), ko(B), len(keys)))
