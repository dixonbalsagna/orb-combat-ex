"""spell_fade.py <tree>: Game Design's lever (a) (wave1-balance-read.md section 7 item 1): no wear fades on either fighter during a running
spell, the flee or the chase as the flee rules count it; F7 extended from the turned back to the whole spell. Behind flee_rules. Scratch
(Simulation). Each anchor must occur once."""
import os
import sys

T = sys.argv[1]


def edit(rel, anchor, new, before=False, replace=False):
    p = os.path.join(T, rel)
    t = open(p, encoding="utf-8", newline="").read()
    n = t.count(anchor)
    assert n == 1, (rel, n, anchor[:80])
    t = t.replace(anchor, new if replace else ((new + anchor) if before else (anchor + new)))
    open(p, "w", encoding="utf-8", newline="").write(t)


# flee.gd: the doc, the key, the latch and the held fade
edit("sim/core/flee.gd",
     "##       (SimDamage.hurt). A fighter whose back never turns fades and is worn as before.\n",
     "##       (SimDamage.hurt). A fighter whose back never turns fades and is worn as before.\n"
     "##       Extended (Game Design, wave1-balance-read.md section 7 item 1 (a)): no wear fades on either fighter while a running spell is on in\n"
     "##       his fight, the flee or the chase (wounds.fadeInSpell false). A spell is the flee rules' own count: a fighter's opening count\n"
     "##       above 0 (it rises while he opens the gap and drains after) or his back still turned. It's read for every fighter as the tick\n"
     "##       begins (latch, from SimCore's fight tick), so the slot order changes nothing. Fade between exchanges, apart, stays.\n",
     replace=True)
edit("sim/core/flee.gd",
     "static var backWearMul: float = 1.0           # F7: flee.wounds.turnedBackWearMul (the lever: 1.5)\n",
     "static var fadeInSpell: bool = true          # F7 (a): flee.wounds.fadeInSpell; false, no wear fades on either fighter during a running spell\n")
edit("sim/core/flee.gd",
     "\tbackWearMul = _num(\"flee.wounds.turnedBackWearMul\", wj.get(\"turnedBackWearMul\"), 0.0, 10.0)\n",
     "\tfadeInSpell = _bool(\"flee.wounds.fadeInSpell\", wj.get(\"fadeInSpell\"))\n")
edit("sim/core/flee.gd",
     "## F7: no wear fades on f this tick (his back is turned and wounds.fadeWhenTurned is false). False with the rules off.\n"
     "static func fadeHeld(f) -> bool:\n"
     "\tvar fl = f.fle\n"
     "\treturn fl != null and fl.back and not fadeWhenTurned\n",
     "## F7: no wear fades on f this tick: his back is turned (with wounds.fadeWhenTurned false), or a running spell is on in his fight, his\n"
     "## own or his rival's as the tick began (with wounds.fadeInSpell false). False with the rules off.\n"
     "static func fadeHeld(S: SimState, f) -> bool:\n"
     "\tvar fl = f.fle\n"
     "\tif fl == null:\n"
     "\t\treturn false\n"
     "\tif fl.back and not fadeWhenTurned:\n"
     "\t\treturn true\n"
     "\tif fadeInSpell:\n"
     "\t\treturn false\n"
     "\tif fl.run:\n"
     "\t\treturn true\n"
     "\tvar o = rival(S, f)\n"
     "\treturn o != null and o.fle != null and o.fle.run\n"
     "\n\n"
     "## F7 (a): each fighter's running spell as the tick begins (his opening count above 0, or his back still turned), for every fighter\n"
     "## before any of them steps, so a fighter reads his rival's spell from the same moment whichever slot he is in. Once a live tick\n"
     "## from SimCore's fight tick, while S.fleeOn.\n"
     "static func latch(S: SimState) -> void:\n"
     "\tfor f in S.fighters:\n"
     "\t\tif f.fle != null:\n"
     "\t\t\tf.fle.run = f.fle.openT > 0 or f.fle.back\n",
     replace=True)

# wounds.gd: the call
edit("sim/core/wounds.gd",
     "\tif SimFlee.fadeHeld(f):\n\t\treturn   # the flee rules (F7): no wear fades while his back is turned\n",
     "\tif SimFlee.fadeHeld(S, f):\n\t\treturn   # the flee rules (F7): no wear fades while his back is turned, or (F7 (a)) while a running spell is on in his fight\n",
     replace=True)

# state.gd: the latched spell (derived from hashed fields as each tick begins, never read before it's written: not hashed)
edit("sim/core/state.gd",
     "\tvar restWait: int = 0      # R3: ticks left before the wind may rest (stamina.restDelaySec from the last spend)\n",
     "\tvar run: bool = false      # F7 (a): a running spell is on for him as this tick began (SimFlee.latch: openT above 0 or his back turned). Not hashed: it's derived from hashed fields at each live tick's start, before anything reads it\n")

# sim.gd: the latch, as the live tick begins (before the control loop and the bodies)
edit("sim/core/sim.gd",
     "\tSimPause.liveTick(S)   # Q10: the pause bank accrues on match time\n",
     "\tif S.fleeOn:\n\t\tSimFlee.latch(S)   # F7 (a): each fighter's running spell as the tick begins, for the wear's fade\n")

# vitals.json: the key and its note
edit("data/fight/vitals.json",
     '      "turnedBackWearMul": 1.0\n',
     '      "turnedBackWearMul": 1.0,\n'
     '      "fadeInSpell": false,\n'
     '      "_fadeInSpell": "F7 (a) (Game Design, wave1-balance-read.md section 7 item 1, 2026-12-01): false, no wear fades on either fighter while a running spell is on in his fight, the flee or the chase, as the flee rules count it (a fighter\'s opening count above 0, or his back still turned). A chase is the fight, not a rest. true is F7 as it was: only the turned back holds the fade. The pre-set, if Hard on is still over 480 by more than 30 s: (b), a longer quiet wait before low-wear fade"\n',
     replace=True)
print("ok")
