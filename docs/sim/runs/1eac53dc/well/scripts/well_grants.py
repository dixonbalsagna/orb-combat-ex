"""well_grants.py <tree>: the well's grant edits in a scratch tree (Simulation, scratch): Tools' trial row; Netcode's trial setup and desync
digest. Each anchor must occur once."""
import os
import sys

T = sys.argv[1]


def edit(rel, anchor, new, before=False):
    p = os.path.join(T, rel)
    t = open(p, encoding="utf-8", newline="").read()
    n = t.count(anchor)
    assert n == 1, (rel, n, anchor[:80])
    t = t.replace(anchor, (new + anchor) if before else (anchor + new))
    open(p, "w", encoding="utf-8", newline="").write(t)


# Tools: the trial row, last in the list
edit("tools/trial-switches.json",
     '''      "needs": ["beam_trial"]
    }
''',
     '''    ,{
      "id": "well",
      "what": "the gravity well (Orb's own mechanic; docs/design/gravity-well-reading.md): each fighter has a well around him, 12.5 body heights at base, bigger with his tier, his form and while he charges, with an edge band past it; two fighters who let go of their sticks inside a well drift slowly together (at most a quarter of flying speed, never closer than 2.5 body heights, and never after a knock-back until they move again). The snap that pulls a press in is Encounter's, on top, and isn't in yet",
      "owner": "Simulation (sim/core/well.gd; the snap: Encounter)",
      "file": "data/fight/well.json",
      "path": ["enabled"],
      "from": false,
      "to": true
    }
''')
p = os.path.join(T, "tools/trial-switches.json")
t = open(p, encoding="utf-8", newline="").read()
t = t.replace('''      "needs": ["beam_trial"]
    }
    ,{''', '''      "needs": ["beam_trial"]
    },
    {''')
open(p, "w", encoding="utf-8", newline="").write(t)

# Netcode: the trial setup knows the row (a setup key, so it is in the match key), and the desync digest reads the well as the hash does
edit("net/tools/trial.gd",
     'const SETUP: Dictionary = {"flee": true, "beamSeg": true, "intro": false}   # flee_rules and beam_segments by their setup keys; no intro, so the ticks go to the fight\n',
     'const SETUP: Dictionary = {"flee": true, "beamSeg": true, "well": true, "intro": false}   # flee_rules, beam_segments and the well by their setup keys; no intro, so the ticks go to the fight\n')
p = os.path.join(T, "net/tools/trial.gd")
t = open(p, encoding="utf-8", newline="").read()
a = 'const SETUP: Dictionary = {"flee": true, "beamSeg": true, "intro": false}   # flee_rules and beam_segments by their setup keys; no intro, so the ticks go to the fight\n'
assert t.count(a) == 1
t = t.replace(a, "")
a = 'const PER_MATCH: Dictionary = {"flee_rules": "flee", "beam_segments": "beamSeg"}   # switch id -> its setup key (SimCore.newMatch reads it)\n'
assert t.count(a) == 1
t = t.replace(a, 'const PER_MATCH: Dictionary = {"flee_rules": "flee", "beam_segments": "beamSeg", "well": "well"}   # switch id -> its setup key (SimCore.newMatch reads it)\n')
open(p, "w", encoding="utf-8", newline="").write(t)
edit("net/desync.gd",
     "\t\t\t_fields(v, md, f.kik, SimKick.HASHED)\n",
     "\tif S.wellOn:   # the gravity well and the draw's arm, as SimHash reads them\n"
     "\t\tfor f in S.fighters:\n"
     "\t\t\t_fields(v, md, f.wel, SimWell.HASHED)\n"
     "\t\tv.append(float(S.wellDraw))\n")
print("ok")
