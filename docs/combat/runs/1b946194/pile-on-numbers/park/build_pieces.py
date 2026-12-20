"""Combat's Pile-On juggle and slam pieces (Game Design rulings-2026-12-20 section 2, as committed at b231f9908) in
data/combat/recipes.json: four pools a fighter (brawl.juggle.air, brawl.juggle.ground, brawl.slam, brawl.slam.down), four
brawl-map keys (airJuggle, groundJuggle, slam, slamDown) and the two spikes' rows in the pieces table. argv[1] in, argv[2] out.
Every piece is posed and in its fighter's pools already, but Animation's two spikes (posed in waves protag13 and rival10); none
of fist_drop, plate_hammer or palm_heave (Legal); the air pool has no rising piece (the creative rulebook's s05: no rise after a
rise while airborne); the ground pool is torso and limbs only, never a stomp or any drop (RL-134, s09); the slam pools are drops
onto the chest or an arm, never the head, never a stomp, never a clasped two-hand overhead (s06): brawl.slam for B (Animation's
picks first), brawl.slam.down for the right stick's down strike and any other blow that slams after the cap (the light spikes)."""
import json
import re
import sys

POOLS = {
    "rival": {
        "brawl.juggle.air": ["strike.cross_fist", "strike.short_elbow", "strike.spear_fist", "strike.hook", "strike.knee_hook", "strike.backfist"],
        "brawl.slam": ["strike.su_heel", "strike.dropping_elbow", "strike.su_plate_arm"],
        "brawl.slam.down": ["strike.spike_knee", "strike.dropping_elbow"],
        "brawl.juggle.ground": ["strike.low_kick", "strike.sweep", "strike.fist_sweep"],
    },
    "protagonist": {
        "brawl.juggle.air": ["strike.palm_heel", "strike.short_elbow", "strike.back_chop", "strike.knife_chop", "strike.spinning_back_kick"],
        "brawl.slam": ["strike.axe_kick", "strike.su_drive", "strike.su_blade_fall"],
        "brawl.slam.down": ["strike.spike_heel", "strike.axe_kick"],
        "brawl.juggle.ground": ["strike.low_kick", "strike.knee_hook", "strike.sweep"],
    },
    "reference": {
        "brawl.juggle.air": ["strike.short_elbow", "strike.palm_heel", "strike.front_kick"],
        "brawl.slam": ["strike.axe_kick", "strike.dropping_elbow"],
        "brawl.slam.down": ["strike.dropping_elbow", "strike.axe_kick"],
        "brawl.juggle.ground": ["strike.low_kick", "strike.knee_hook", "strike.sweep"],
    },
}
LEGAL3 = {"strike.fist_drop", "strike.plate_hammer", "strike.palm_heave"}

src = open(sys.argv[1], "rb").read().decode("utf-8")
assert "\r\n" not in src

# 1. the brawl map: two keys after "lift"
a = '    "lift": "brawl.lift"\n'
assert src.count(a) == 1
src = src.replace(a, '    "lift": "brawl.lift",\n    "airJuggle": "brawl.juggle.air",\n    "groundJuggle": "brawl.juggle.ground",\n    "slam": "brawl.slam",\n    "slamDown": "brawl.slam.down"\n', 1)


def block(name, ids):
    items = ",\n".join('        {\n          "id": "%s",\n          "status": "posed"\n        }' % i for i in ids)
    return '      "%s": [\n%s\n      ],\n' % (name, items)


# 2. the pools: after each fighter's brawl.lift pool (the pools section's three fighters, in file order)
starts = [(m.start(), m.group(1)) for m in re.finditer(r'\n    "(rival|protagonist|reference)": \{', src)]
pools_at = src.index('\n  "pools": {')
order = [(p, f) for p, f in starts if p > pools_at]
assert [f for _, f in order] == ["rival", "protagonist", "reference"], order
out = []
last = 0
for i, (p, f) in enumerate(order):
    end = order[i + 1][0] if i + 1 < len(order) else len(src)
    seg = src[p:end]
    k = seg.index('      "brawl.lift": [')
    close = seg.index('\n      ],\n', k) + len('\n      ],\n')
    ins = block("brawl.juggle.air", POOLS[f]["brawl.juggle.air"]) + block("brawl.slam", POOLS[f]["brawl.slam"]) + block("brawl.slam.down", POOLS[f]["brawl.slam.down"]) + block("brawl.juggle.ground", POOLS[f]["brawl.juggle.ground"])
    out.append(src[last:p] + seg[:close] + ins)
    last = p + close
out.append(src[last:])
src = "".join(out)

# 3. the pieces table: Animation's two spikes (waves protag13 and rival10), after su_heel, as their manifest rows say
a = '    "strike.su_heel": {\n      "limb": "foot",\n      "target": "chest",\n      "path": "drop",\n      "sends": [\n        "down"\n      ]\n    },\n'
assert src.count(a) == 1
spikes = ''.join('    "strike.%s": {\n      "limb": "%s",\n      "target": "chest",\n      "path": "drop",\n      "sends": [\n        "down"\n      ]\n    },\n' % (n, l) for n, l in (("spike_heel", "foot"), ("spike_knee", "knee")))
src = src.replace(a, a + spikes, 1)

d = json.loads(src)
assert d["pieces"]["strike.spike_heel"]["limb"] == "foot" and d["pieces"]["strike.spike_knee"]["limb"] == "knee"
for f, pools in POOLS.items():
    have = {x["id"] for v in json.loads(open(sys.argv[1], encoding="utf-8").read())["pools"][f].values() if isinstance(v, list) for x in v if x.get("status") == "posed"}
    for name, ids in pools.items():
        assert [x["id"] for x in d["pools"][f][name]] == ids
        for i in ids:
            row = d["pieces"][i]
            assert i not in LEGAL3, i
            assert i in have or i in ("strike.spike_heel", "strike.spike_knee"), (f, i)
            assert i not in ("strike.stomp", "strike.double_hammer"), i
            if name == "brawl.juggle.air":
                assert row["path"] != "rise", i
            elif name == "brawl.juggle.ground":
                assert row["target"] in ("chest", "gut", "legs", "shins", "arm_l", "arm_r") and row["path"] not in ("drop", "rise"), i
            else:
                assert row["path"] == "drop" and row["target"] != "head" and "down" in row.get("sends", []), i
for f, pools in POOLS.items():
    # s02 by construction: the picker never repeats one of its last two pieces, so a run to one target is at most as long as the
    # pieces aimed there; a slam adds one more to its target. So: at most 2 a target, 1 to the gut, and 1 where a slam lands.
    tgt = lambda i: re.sub(r"_[lr]$", "", d["pieces"][i]["target"])
    slammed = {tgt(i) for i in pools["brawl.slam"] + pools["brawl.slam.down"]}
    tg = {}
    for i in dict.fromkeys(pools["brawl.juggle.air"] + pools["brawl.juggle.ground"]):
        tg.setdefault(tgt(i), []).append(i)
    for t, ids in tg.items():
        assert len(ids) <= (1 if t == "gut" or t in slammed else 2), (f, t, ids)
    # s01 by construction, where the pieces table can tell (it has no tip): at most 2 pieces of one limb and path in the two juggle pools
    cls = {}
    for i in dict.fromkeys(pools["brawl.juggle.air"] + pools["brawl.juggle.ground"]):
        cls.setdefault((d["pieces"][i]["limb"], d["pieces"][i]["path"]), []).append(i)
    assert all(len(v) <= 2 for v in cls.values()), (f, cls)
assert d["brawl"]["airJuggle"] == "brawl.juggle.air" and d["brawl"]["groundJuggle"] == "brawl.juggle.ground" and d["brawl"]["slam"] == "brawl.slam" and d["brawl"]["slamDown"] == "brawl.slam.down"
open(sys.argv[2], "wb").write(src.encode("utf-8"))
print("built")
