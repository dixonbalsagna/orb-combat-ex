"""pp_arm.py <out dir>: F7 (a)'s read by arm: who sits where, the flee spells and the fade held in them per slot, wins. Scratch tool (Simulation)."""
import glob, json, os, statistics, sys
d = sys.argv[1]
def load(sw):
    out = {}
    for f in sorted(glob.glob(os.path.join(d, "hard_%s_*.out" % sw))):
        arm = os.path.basename(f)[:-4].split("_")[-1]
        for line in open(f, encoding="utf-8", errors="replace"):
            if line.startswith("WAVE {"):
                w = json.loads(line[5:]); out[(arm, int(w["seed"]))] = w
    return out
A, B = load("base"), load("lever")
mn = statistics.mean
for arm in ["default", "swap"]:
    ks = sorted(k for k in A if k[0] == arm and k in B)
    print("%s: names %s" % (arm, A[ks[0]]["names"]))
    for tag, W in (("base", A), ("lever", B)):
        fs = [W[k]["split"]["fadeSpell"] for k in ks]
        wins = [W[k]["winner"] for k in ks]
        print("  %-5s fade in spells slot0 %8.0f slot1 %8.0f | spellT %5.1f s | spells %4.1f | wins slot0 %d slot1 %d | fade apart %8.0f" % (
            tag, mn(x[0] for x in fs), mn(x[1] for x in fs), mn(float(W[k]["split"]["spellT"]) for k in ks),
            mn(len(W[k]["spells"]) for k in ks),
            sum(1 for x in wins if x == 0), sum(1 for x in wins if x == 1),
            mn(sum(float(W[k]["split"]["fadeB"][i].get("apart", 0.0)) for i in range(2)) for k in ks)))
