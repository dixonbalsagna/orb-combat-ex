"""spell_fade_check.py <tree>: flee_check rows for F7 (a) (Simulation, scratch). The old F7 row runs with fadeInSpell true (F7 as it was);
new rows for the spell: the runner and the chaser, the spell's end, the slots, and the key's load."""
import os
import sys

T = sys.argv[1]
p = os.path.join(T, "sim/core/tools/flee_check.gd")
t = open(p, encoding="utf-8", newline="").read()


def rep(old, new):
    global t
    assert t.count(old) == 1, old[:80]
    t = t.replace(old, new)


rep("func _rowF7Fade() -> void:\n\tvar on: Array = _fadeRun(true, true, 300)\n",
    "func _rowF7Fade() -> void:\n\tvar keepSpell: bool = SimFlee.fadeInSpell\n\tSimFlee.fadeInSpell = true   # F7 as it was: only the turned back holds the fade (F7 (a)'s rows are _rowF7Spell)\n"
    "\tvar on: Array = _fadeRun(true, true, 300)\n")
rep("\t_ok(backT >= 150 and fadedBack == 0 and fadedBefore > 0 and offFaded >= 250,\n"
    "\t\t\"F7: the runner's wear fades before his back turns (%d ticks) and on none of the %d ticks it's turned (%d), out and breath alike; the rules off fade both on %d of 299\" % [fadedBefore, backT, fadedBack, offFaded])\n",
    "\t_ok(backT >= 150 and fadedBack == 0 and fadedBefore > 0 and offFaded >= 250,\n"
    "\t\t\"F7 (with fadeInSpell true, as it was): the runner's wear fades before his back turns (%d ticks) and on none of the %d ticks it's turned (%d), out and breath alike; the rules off fade both on %d of 299\" % [fadedBefore, backT, fadedBack, offFaded])\n"
    "\tSimFlee.fadeInSpell = keepSpell\n")
rep("## A guarding runner moving 1,000 a second away (the shooter 300 behind)",
    """## F7 (a): slot 0 runs for runN ticks (LT and the stick away) then lets go for the rest of n; slot 1, the chaser, is held 900 behind him. Both
## have the arms worn under battered (out fades) and the legs battered (breath fades, quiet for long). Per tick: [runner's arms, legs, back,
## spell as latched, chaser's arms, legs].
func _spellRun(flee: bool, runN: int, n: int) -> Array:
	var m: Array = _padMatch({"flee": flee})
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var c = S.fighters[1]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	for f in [r, c]:
		f.wear[SimWounds.ARMS] = 300000
		f.wear[SimWounds.LEGS] = 400000
		SimWounds.updateStages(S, f)
		f.exT = S.T - 100.0
		f.breathT = S.T - 100.0
	hub.pad_stick(7, 1.0, 0.0)
	hub.pad_trigger(7, "lt", 1.0)
	var out: Array = []
	for t in range(n):
		if t == runN:
			hub.pad_stick(7, 0.0, 0.0)
			hub.pad_trigger(7, "lt", 0.0)
		_step0(S, hub, r.x - 900.0, r.y)
		out.append([int(r.wear[SimWounds.ARMS]), int(r.wear[SimWounds.LEGS]), r.fle.back if flee else false, r.fle.run if flee else false,
			int(c.wear[SimWounds.ARMS]), int(c.wear[SimWounds.LEGS])])
	SimCore.dispose(S)
	return out


func _faded(a: Array, b: Array, k: int) -> bool:
	return int(b[k]) < int(a[k]) or int(b[k + 1]) < int(a[k + 1])


func _rowF7Spell() -> void:
	_ok(SimFlee.errors().is_empty() and not SimFlee.fadeInSpell, "F7 (a): vitals.json flee.wounds.fadeInSpell loads, false: no wear fades in a running spell")
	var runN: int = 150
	var on: Array = _spellRun(true, runN, 300)
	var spellT: int = 0
	var runFaded: int = 0
	var chaseFaded: int = 0
	var firstSpell: int = -1
	var firstStillR: int = -1
	var firstStillC: int = -1
	var endT: int = -1
	var againR: int = -1
	var againC: int = -1
	for t in range(1, on.size()):
		var fr: bool = _faded(on[t - 1], on[t], 0)
		var fc: bool = _faded(on[t - 1], on[t], 4)
		if bool(on[t][3]):
			spellT += 1
			if firstSpell < 0:
				firstSpell = t
			if fr:
				runFaded += 1
			if fc:
				chaseFaded += 1
		if firstStillR < 0 and not fr and t < runN:
			firstStillR = t
		if firstStillC < 0 and not fc and t < runN:
			firstStillC = t
		if t > runN and endT < 0 and not bool(on[t][3]) and not bool(on[t][2]):
			endT = t
		if endT > 0 and t >= endT:
			if againR < 0 and fr:
				againR = t
			if againC < 0 and fc:
				againC = t
	_ok(spellT >= 140 and runFaded == 0 and chaseFaded == 0,
		"F7 (a): through the running spell (%d ticks) neither the runner's wear (%d ticks faded) nor the chaser's (%d) fades, out and breath alike" % [spellT, runFaded, chaseFaded])
	_ok(firstSpell > 0 and firstStillR == firstStillC and firstStillR <= firstSpell,
		"F7 (a): the runner and the chaser stop fading on the same tick (%d and %d), as the spell is latched (tick %d)" % [firstStillR, firstStillC, firstSpell])
	_ok(endT > runN and endT - runN <= 31 + SimFlee.turnTicks and againR >= endT and againR - endT <= 1 and againC >= endT and againC - endT <= 1,
		"F7 (a): once he lets go the spell ends as his count drains (%d ticks after) and both fade again (runner %d, chaser %d)" % [endT - runN, againR - endT, againC - endT])
	var off: Array = _spellRun(false, runN, 300)
	var offC: int = 0
	for t in range(1, off.size()):
		if _faded(off[t - 1], off[t], 4):
			offC += 1
	SimFlee.fadeInSpell = true
	var was: Array = _spellRun(true, runN, 300)
	SimFlee.fadeInSpell = false
	var wasC: int = 0
	for t in range(1, was.size()):
		if _faded(was[t - 1], was[t], 4):
			wasC += 1
	_ok(offC >= 250 and wasC >= 250, "F7 (a): the chaser fades on %d of 299 ticks with the rules off and %d with fadeInSpell true (F7 as it was)" % [offC, wasC])
	# the slots: a spell latched on either slot holds both fighters' fade, and the latch reads the count as the tick began
	var m: Array = _padMatch({"flee": true}, true)
	var S: SimState = m[0]
	var rows: Array = []
	for k in [0, 1]:
		for f in S.fighters:
			f.fle.openT = 0
			f.fle.back = false
		S.fighters[k].fle.openT = 1
		SimFlee.latch(S)
		rows.append([SimFlee.fadeHeld(S, S.fighters[0]), SimFlee.fadeHeld(S, S.fighters[1])])
		S.fighters[k].fle.openT = 0
		SimFlee.latch(S)
		rows.append([SimFlee.fadeHeld(S, S.fighters[0]), SimFlee.fadeHeld(S, S.fighters[1])])
	SimCore.dispose(S)
	_ok(rows == [[true, true], [false, false], [true, true], [false, false]],
		"F7 (a): a spell on either slot holds both fighters' fade, and none holds it with no spell: %s" % str(rows))


## A guarding runner moving 1,000 a second away (the shooter 300 behind)""")
rep("\t_rowF7Fade()\n\t_rowF7Core()\n", "\t_rowF7Fade()\n\t_rowF7Spell()\n\t_rowF7Core()\n")
open(p, "w", encoding="utf-8", newline="").write(t)
print("ok")
