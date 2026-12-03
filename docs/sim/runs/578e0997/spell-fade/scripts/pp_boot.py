"""pp_boot.py <out dir>: F7 (a)'s read, the spread: per arm means, paired differences, and a seeded bootstrap of the lever's median match
length and of the shift (lever - base). Scratch tool (Simulation)."""
import glob, json, os, random, statistics, sys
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
keys = sorted(set(A) & set(B))
T = lambda W, k: float(W[k]["T"])
for arm in ["default", "swap", "all"]:
    ks = [k for k in keys if arm == "all" or k[0] == arm]
    a = [T(A, k) for k in ks]; b = [T(B, k) for k in ks]; dd = [y - x for x, y in zip(a, b)]
    print("%-8s n %2d  base mean %6.1f median %6.1f | lever mean %6.1f median %6.1f | paired diff mean %+6.1f median %+6.1f, shorter %d longer %d" % (
        arm, len(ks), statistics.mean(a), statistics.median(a), statistics.mean(b), statistics.median(b), statistics.mean(dd), statistics.median(dd),
        sum(1 for x in dd if x < 0), sum(1 for x in dd if x > 0)))
rng = random.Random(20261202)
a = [T(A, k) for k in keys]; b = [T(B, k) for k in keys]
med_b, shift, over = [], [], 0
for _ in range(10000):
    ia = [rng.randrange(len(a)) for _ in a]; ib = [rng.randrange(len(b)) for _ in b]
    mb = statistics.median([b[i] for i in ib]); ma = statistics.median([a[i] for i in ia])
    med_b.append(mb); shift.append(mb - ma); over += mb > 510.0
med_b.sort(); shift.sort()
print("bootstrap (10,000, seed 20261202): lever median 95%% [%.1f, %.1f]; share over 510: %.0f%%; shift (lever - base) median 95%% [%+.1f, %+.1f]" % (
    med_b[250], med_b[9749], 100.0 * over / 10000, shift[250], shift[9749]))
print("lever over 510: %d of %d matches; base over 510: %d of %d" % (sum(1 for x in b if x > 510), len(b), sum(1 for x in a if x > 510), len(a)))
for k in keys:
    fs = sum(B[k]["split"]["fadeSpell"])
    if fs > 0:
        print("lever spell fade in %s seed %d: %.0f (match %.1f s, first brink %.2f s)" % (k[0], k[1], fs, T(B, k), B[k]["split"]["first"]))
