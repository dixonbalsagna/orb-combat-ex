"""well_pass2.py <tree> <repo>: the well's second pass in its scratch tree (Simulation, scratch), after the EP's addendum and Encounter's asks:
the snap keys Encounter reads (enabled, floorSpeed, maxStepBh, trackMax, missSlackBh) in well.json, its schema, fixture and a case; the
trial row re-based on HEAD's trial-switches.json (Tools took dev_keys out); Netcode's desync coverage row reads the well; a check row."""
import json
import os
import shutil
import sys

T, R = sys.argv[1], sys.argv[2]


def rd(rel, root=T):
    return open(os.path.join(root, rel), encoding="utf-8", newline="").read()


def wr(rel, t):
    open(os.path.join(T, rel), "w", encoding="utf-8", newline="").write(t)


def rep(rel, old, new):
    t = rd(rel)
    assert t.count(old) == 1, (rel, t.count(old), old[:80])
    wr(rel, t.replace(old, new))


# well.json: the snap block as Encounter's spec names it
rep("data/fight/well.json",
    '''  "snap": {
    "floorSpeed": 4000,
    "_floorSpeed": "S2's ruling 1: the snap flies at the faster of today's lunge (4,000) and flat out for his level (SimPower.flatFor). Read by Encounter's snap, not by the core",
    "maxStepBh": 3,
    "_maxStepBh": "never more than 3 body heights a tick (the creative rulebook's m02)",
    "trackMaxBh": 1.5,
    "_trackMaxBh": "Research's question 1: the snap follows at most this much of his movement over its flight; a dodge or LT during it commits it"
  }''',
    '''  "snap": {
    "_snap": "the snap's numbers, Encounter's to read (docs/director/snap-rules-spec.md; docs/sim/well-api.md). The core reads none of them",
    "enabled": true,
    "_enabled": "a press inside the rival's well or on its edge snaps in (only with the well on)",
    "floorSpeed": 4000,
    "_floorSpeed": "S2's ruling 1: the snap flies at the faster of today's lunge (4,000) and flat out for his level (SimPower.flatFor)",
    "maxStepBh": 3,
    "_maxStepBh": "never more than 3 body heights a tick (the creative rulebook's m02)",
    "trackMax": 1.5,
    "_trackMax": "body heights. Research's question 1 (Game Design, golden): the snap follows at most this much of his movement over its flight; a dodge or LT during it commits it",
    "missSlackBh": 0.5,
    "_missSlackBh": "Game Design (golden): at the engage, a rival further than engageBh plus this from the attacker is a missed snap, with no exchange"
  }''')
shutil.copyfile(os.path.join(T, "data/fight/well.json"), os.path.join(T, "tools/fixtures/virtual/data/fight/well.json"))
rep("tools/schemas/fight-well.schema.json",
    '''      "required": ["floorSpeed", "maxStepBh", "trackMaxBh"],
      "properties": {
        "floorSpeed": { "type": "number", "exclusiveMinimum": 0, "maximum": 100000 },
        "maxStepBh": { "type": "number", "exclusiveMinimum": 0, "maximum": 20 },
        "trackMaxBh": { "type": "number", "minimum": 0, "maximum": 50 }
      },''',
    '''      "required": ["enabled", "floorSpeed", "maxStepBh", "trackMax", "missSlackBh"],
      "properties": {
        "enabled": { "type": "boolean" },
        "floorSpeed": { "type": "number", "exclusiveMinimum": 0, "maximum": 100000 },
        "maxStepBh": { "type": "number", "exclusiveMinimum": 0, "maximum": 20 },
        "trackMax": { "type": "number", "minimum": 0, "maximum": 50 },
        "missSlackBh": { "type": "number", "minimum": 0, "maximum": 50 }
      },''')
# two more cases, after the well's own
c = [
    {"id": "fight-well-snap-track-negative", "schema": "fight-well.schema.json",
     "mutate": [{"file": "data/fight/well.json", "set": {"/snap/trackMax": -1}}], "expect": {"rule": "minimum", "pointer": "/snap/trackMax"}},
    {"id": "fight-well-snap-miss-required", "schema": "fight-well.schema.json",
     "mutate": [{"file": "data/fight/well.json", "del": ["/snap/missSlackBh"]}], "expect": {"rule": "required", "pointer": "/snap"}},
]
t = rd("tools/fixtures/cases.json")
anchor = '    {\n      "id": "fight-vitals-valid",\n'
assert t.count(anchor) == 1
block = ""
for x in c:
    s = json.dumps(x, indent=2, ensure_ascii=False)
    block += "\n".join("    " + ln for ln in s.split("\n")) + ",\n"
wr("tools/fixtures/cases.json", t.replace(anchor, block + anchor))

# trial-switches.json: HEAD's file (dev_keys gone) with the well's row, the same row as before
mine = json.loads(rd("tools/trial-switches.json"))
row = [r for r in mine["rows"] if r["id"] == "well"][0]
h = rd("tools/trial-switches.json", R)
end = '''      "needs": ["beam_trial"]
    }
  ]
}'''
assert h.count(end) == 1
rowtxt = json.dumps(row, indent=2, ensure_ascii=False)
rowtxt = "\n".join("    " + ln for ln in rowtxt.split("\n"))
wr("tools/trial-switches.json", h.replace(end, '''      "needs": ["beam_trial"]
    },
''' + rowtxt + '''
  ]
}'''))

# Netcode: the desync check's coverage row reads the well's fields too
rep("net/tools/desync_check.gd",
    "\tif S.fleeOn and f.fle != null:\n\t\tfor k in SimFlee.HASHED:\n\t\t\ttryField.call(\"fle.\" + k, f.fle, k)\n",
    "\tif S.fleeOn and f.fle != null:\n\t\tfor k in SimFlee.HASHED:\n\t\t\ttryField.call(\"fle.\" + k, f.fle, k)\n"
    "\tif S.wellOn and f.wel != null:   # the gravity well (SimWell.HASHED, read with the well on)\n\t\tfor k in SimWell.HASHED:\n\t\t\ttryField.call(\"wel.\" + k, f.wel, k)\n")

# the check: the snap's keys, as Encounter's spec names them
rep("sim/core/tools/well_check.gd",
    "\tprint(\"well: the snap's speed by tier (power 0, flat out %.0f): %s\" % [P.powerFlat, str(row2)])\n",
    "\tprint(\"well: the snap's speed by tier (power 0, flat out %.0f): %s\" % [P.powerFlat, str(row2)])\n"
    "\tvar sn: Dictionary = SimWell.cfg().snap\n"
    "\tok(sn.get(\"enabled\") == true and float(sn.get(\"trackMax\", -1.0)) == 1.5 and float(sn.get(\"missSlackBh\", -1.0)) == 0.5 and float(sn.get(\"maxStepBh\", -1.0)) == 3.0,\n"
    "\t\t\"the snap's numbers for Encounter: enabled, trackMax 1.5, missSlackBh 0.5, maxStepBh 3 (%s)\" % str(sn))\n")
print("ok")
