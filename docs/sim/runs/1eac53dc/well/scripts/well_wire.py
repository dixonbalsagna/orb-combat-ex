"""well_wire.py <tree>: wires SimWell into a scratch tree of main (Simulation, scratch). Each anchor must occur once."""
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


# state.gd: the switch, the draw's arm, the state class and the fighter's field
edit("sim/core/state.gd",
     "var kickClimb: int = 8                # ... and its ticks to top speed: the data's, or the setup's \"climbTicks\"\n",
     "var wellOn: bool = false              # the gravity well (sim/core/well.gd): data/fight/well.json's switch, or the setup's \"well\"\n"
     "var wellDraw: int = 1                 # ... the draw's arm (SimWell.DRAW_*: 0 off, 1 rest, 2 capped): the data's draw.mode, or the setup's \"wellDraw\"\n")
edit("sim/core/state.gd",
     "## A fighter's kick and coin turn while S.kickOn (sim/core/kick.gd).\n",
     "## A fighter's gravity well while S.wellOn (sim/core/well.gd). Whole numbers, so the hash reads them exactly.\n"
     "class WellState:\n"
     "\tvar zone: int = -1         # against the rival's well: 0 inside, 1 the edge band, 2 outside; -1 not written yet\n"
     "\tvar r: int = 0             # his own well's radius, whole units\n"
     "\tvar chg: int = 0           # the charge count, 0 to chargeRiseTicks\n"
     "\tvar ext: int = 0           # 1: the director reported a charge of its own last tick (SimWell.charged)\n"
     "\tvar quiet: int = 0         # ticks of silence, 0 to quietTicks\n"
     "\tvar own: int = 1           # 1: his last movement was his own; 0: something else moved him and he hasn't acted since\n"
     "\tvar dx: int = 0            # this tick's draw, 1/16 unit a second\n"
     "\tvar dy: int = 0\n\n\n", before=True)
edit("sim/core/state.gd",
     "\tvar kik = null                   # the kick: KickState while S.kickOn (sim/core/kick.gd), null otherwise\n",
     "\tvar wel = null                   # the gravity well: WellState while S.wellOn (sim/core/well.gd), null otherwise\n")

# sim.gd: the setup word and the tick
edit("sim/core/sim.gd",
     "## The kick and the coin turn: \"kick\": true turns them on for this match (S.kickOn); \"instant\" and \"climbTicks\" try other values of the takeoff.\n",
     "## The gravity well: \"well\": true turns it on for this match (S.wellOn); \"wellDraw\" (\"rest\", \"capped\" or \"off\") picks the draw's arm.\n")
edit("sim/core/sim.gd",
     "\tSimKick.setup(S, setup)\n\tJ.phase = 4\n",
     "", before=False)
edit("sim/core/sim.gd",
     "\tSimKick.setup(S, setup)\n\tJ.phase = 4\n",
     "\tS.wellOn = setup.get(\"well\", SimWell.enabled()) == true   # the gravity well: the data's switch (data/fight/well.json), or the setup's; \"wellDraw\" the draw's arm\n"
     "\tSimWell.setup(S, setup)\n", before=True)
edit("sim/core/sim.gd",
     "\t\tSimControl.control(S, S.fighters[k], inputs[k] if inputs != null and k < inputs.size() else null)\n\tfor f in S.fighters:\n\t\tSimFighter.stepFighter(S, f, dt)\n",
     "", before=False)
edit("sim/core/sim.gd",
     "\tfor f in S.fighters:\n\t\tSimFighter.stepFighter(S, f, dt)\n\tDirExchange.dirUpdate(S, dt)\n",
     "\tif S.wellOn:\n\t\tSimWell.tick(S)   # the wells: each fighter's zone against the rival's well, and the draw, from the bodies as the tick began\n",
     before=True)

# fighter.gd: the draw at the free flight's position step
edit("sim/core/fighter.gd",
     "\t\t\tSimDir.arrive(S, f, dt)   # Encounter's arrival: the dash eases into striking distance, never through it (bands.arrive, off)\n"
     "\t\t\tf.x = SimWrap.wrap(f.x + f.vx * dt)\n\t\t\tf.y += f.vy * dt\n",
     "", before=False)
p = os.path.join(T, "sim/core/fighter.gd")
t = open(p, encoding="utf-8", newline="").read()
old = ("\t\t\tSimDir.arrive(S, f, dt)   # Encounter's arrival: the dash eases into striking distance, never through it (bands.arrive, off)\n"
       "\t\t\tf.x = SimWrap.wrap(f.x + f.vx * dt)\n\t\t\tf.y += f.vy * dt\n")
new = ("\t\t\tSimDir.arrive(S, f, dt)   # Encounter's arrival: the dash eases into striking distance, never through it (bands.arrive, off)\n"
       "\t\t\tif S.wellOn:   # the well's draw (sim/core/well.gd): its own movement, not his speed, so it leaves nothing behind on the tick his stick moves\n"
       "\t\t\t\tf.x = SimWrap.wrap(f.x + (f.vx + SimWell.drawX(S, f)) * dt)\n"
       "\t\t\t\tf.y += (f.vy + SimWell.drawY(S, f)) * dt\n"
       "\t\t\telse:\n"
       "\t\t\t\tf.x = SimWrap.wrap(f.x + f.vx * dt)\n\t\t\t\tf.y += f.vy * dt\n")
assert t.count(old) == 1
t = t.replace(old, new)
open(p, "w", encoding="utf-8", newline="").write(t)

# hash.gd: only while on
edit("sim/core/hash.gd",
     "\t\t\tout.append(S.kickInstant); out.append(float(S.kickClimb))\n",
     "\t\tif S.wellOn:   # the gravity well: only when on, so a match without it hashes as before\n"
     "\t\t\t_obj(out, f.wel, SimWell.HASHED)\n"
     "\t\t\tout.append(float(S.wellDraw))\n")

# replay.gd: the key folds well.json (and power.json: the snap reads flat out) for a match with the well on
edit("sim/core/replay.gd",
     "\t\th.text(SimKick.dataHash())\n",
     "\tif setup.get(\"well\", SimWell.enabled()) == true:   # the gravity well: data/fight/well.json, only for a match with it on\n"
     "\t\th.text(SimWell.dataHash())\n"
     "\t\tif setup.get(\"power\", SimPower.enabled()) != true:\n"
     "\t\t\th.text(SimPower.dataHash())   # the snap's speed reads power.json's flat out and level even with the energy model off\n")

# dir.gd: the approach, for the draw
edit("sim/core/dir.gd",
     "## Is f zipping, from his press to the end of his way out? (DirZip.zipping). The kick's overspeed waits for it.\n",
     "## DirBands.pending: f's approach is on, from his press to its arrival (the well's draw waits for it).\n"
     "static func approaching(f) -> bool:\n"
     "\treturn _d(\"bands.gd\").pending(f)\n\n\n", before=True)

# power.gd: flat out for the level, the snap's speed
edit("sim/core/power.gd",
     "## Flat out, far from the rival: the base by level, for his build and with what his stance and wounds do to his speed. Close to the rival the dash is what it always was.\n",
     "## Flat out for f's level and build, whatever his stance, range, the sea or the dash's switches (the gravity well's snap reads it:\n"
     "## the faster of well.json snap.floorSpeed and this). Pure.\n"
     "static func flatFor(S: SimState, f) -> float:\n"
     "\treturn S.powerFlat * SimDetMath.pow(flatGrowth, level(f)) * f.spd\n\n\n", before=True)
print("ok")
