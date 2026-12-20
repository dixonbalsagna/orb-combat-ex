"""Screen the juggle and slam pools with the movegen generator's sequence rules: every ordered pair inside a juggle pool,
every juggle piece followed by every slam piece, airborne. argv[1] = repo."""
import importlib.util
import itertools
import json
import sys

REPO = sys.argv[1]
MG = REPO + "/docs/combat/pending/movegen/"
spec = importlib.util.spec_from_file_location("gen_moveset", MG + "gen_moveset.py")
gm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gm)
parts = json.load(open(MG + "parts.json", encoding="utf-8"))
sys.path.insert(0, REPO)
POOLS = {
    "rival": (["strike.cross_fist", "strike.short_elbow", "strike.spear_fist", "strike.hook", "strike.knee_hook", "strike.backfist"], ["strike.su_heel", "strike.dropping_elbow", "strike.su_plate_arm", "strike.spike_knee"], ["strike.low_kick", "strike.sweep", "strike.fist_sweep"]),
    "protagonist": (["strike.palm_heel", "strike.short_elbow", "strike.back_chop", "strike.knife_chop", "strike.spinning_back_kick"], ["strike.axe_kick", "strike.su_drive", "strike.su_blade_fall", "strike.spike_heel"], ["strike.low_kick", "strike.knee_hook", "strike.sweep"]),
}
bad = 0
for f, (air0, slam, ground) in POOLS.items():
    air = air0 + [g for g in ground if g not in air0]   # a ground-window blow bounces it into a fresh juggle, so the two pools mix in one string
    ms = json.load(open(MG + "moveset.%s.json" % f, encoding="utf-8"))
    by = {}
    for c in ms["cells"].values():
        for m in c.get("moves", []):
            fr = (m.get("keys") or {}).get("from")
            if fr and fr not in by:
                by[fr] = {k: m[k] for k in ("limb", "tip", "path", "target", "weight") if k in m}
    # Animation's two spikes (waves protag13, rival10 manifests): not in the movegen sets
    by["strike.spike_heel"] = {"limb": "foot", "tip": "heel", "path": "drop", "target": "chest", "weight": "light"}
    by["strike.spike_knee"] = {"limb": "knee", "tip": "cap", "path": "drop", "target": "chest", "weight": "light"}
    missing = [i for i in air + slam if i not in by]
    assert all(by[i]["target"] != "head" and by[i]["path"] not in ("drop", "rise") for i in ground if i in by), f
    if missing:
        print(f, "MISSING parts", missing)
        bad += len(missing)
    rises = [i for i in air if by.get(i, {}).get("path") == "rise"]   # the air and ground pools
    print(f, "air pool rises:", rises or "none")
    pairs = list(itertools.permutations(air, 2)) + [(a, b) for a in air for b in slam]
    hits = {}
    for a, b in pairs:
        br = gm.sequence_breaks(parts["strike"], [by[a], by[b]], True)
        if br:
            hits.setdefault(",".join(br), []).append(a.split(".")[1] + ">" + b.split(".")[1])
    for k, v in hits.items():
        print(" ", f, k, len(v), v[:6])
    def ok(seq):   # the picker never repeats one of its last two pieces
        return all(seq[k] not in seq[max(0, k - 2):k] for k in range(1, len(seq)))
    runs = []
    for n in (3, 4):   # s01's run is 3, s02's 2: every break shows in a window of 4
        for seq in itertools.product(air, repeat=n):
            if ok(seq):
                br = gm.sequence_breaks(parts["strike"], [by[x] for x in seq], True)
                if br:
                    runs.append((",".join(br), "|".join(x.split(".")[1] for x in seq)))
        for seq in itertools.product(air, repeat=n - 1):   # then the slam
            for sl in slam:
                if ok(seq + (sl,)):
                    br = gm.sequence_breaks(parts["strike"], [by[x] for x in seq + (sl,)], True)
                    if br:
                        runs.append((",".join(br), "|".join(x.split(".")[1] for x in seq + (sl,))))
    print(" ", f, "strings of 3 and 4 the picker can draw, the slam last or not, breaking a rule:", len(runs), sorted({r[0] for r in runs}), runs[:4])
    bad += len(runs)
print("missing parts or breaks:", bad)
