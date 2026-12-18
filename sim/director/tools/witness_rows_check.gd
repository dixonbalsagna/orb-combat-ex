extends SceneTree
## Witness's fill under plain_fight (Game Design, docs/design/rulings-2026-12-18.md section 6; Combat's rows, parked in
## docs/combat/pending/plain-fight-witness/). It needs Encounter's switch (DirPlainFight, sim/director/plain_fight.gd) and
## Simulation's fill in sim/core/forms.gd: it reads only what any fill must show (a hit through SimDamage.hit, the
## fill, a wreck through SimForms.wrecked), so it fits whatever Simulation names its own code. From the repo root:
##   bash tools/godot-run.sh --path . --script res://sim/director/tools/witness_rows_check.gd
## Rows, with plain_fight on:
##   1. a guarded heavy fills Witness more than a guarded light, each by guardFill x the damage it would have done
##      unguarded (the blow's damage with the guard's stance multiplier taken out);
##   2. a guard break (a blow that ignores the stance) fills nothing;
##   3. a building brought down near him fills nothing, nor does one he brings down himself take any off.
## With plain_fight off, as today: a guarded blow fills nothing; the building fills by perMass and his own costs ownMass.
## And, with it on, his care stays 0 in a Witness form (section 1: its care goes); off, it is the data's care.
## Ends on the verdict line.

var failed: int = 0


func ok(cond: bool, what: String) -> void:
	print(("ok    " if cond else "FAIL  ") + what)
	if not cond:
		failed += 1


func _init() -> void:
	for on in [true, false]:
		DirPlainFight.setForce(1 if on else 0)
		_rows(on)
	DirPlainFight.setForce(-1)
	print("WITNESS ROWS: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _sim() -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"forms": true, "horde": false})
	return S


## The protagonist (the fighter with branches) and his rival, in a sim with forms on.
func _pair(S: SimState) -> Array:
	for f in S.fighters:
		if f.fd != null and f.fd.branchAt.size() == 2:
			return [f, SimRoster.opp(S, f)]
	return []


## One blow of the rival's on him: its kind, its damage, guarded or not, a guard break or not. Returns the fill it added.
func _blow(S: SimState, p, r, kind: String, dmg: float, guarded: bool, breaks: bool) -> float:
	p.stance = 1.0 if guarded else 2.0   # DEFENSIVE is the guard (SimDamage.STANCE_MUL[1]); EVASIVE takes the blow whole
	var ex = DirExchange.newEx(r, p, kind)
	ex.sA = r.stance
	ex.sD = p.stance
	var w0: float = p.form.witness
	SimDamage.hit(S, ex, r, p, dmg, {"ignoreStance": true} if breaks else {})
	return p.form.witness - w0


func _rows(on: bool) -> void:
	var tag: String = "plain_fight " + ("on" if on else "off")
	var S := _sim()
	var pr: Array = _pair(S)
	ok(not pr.is_empty(), tag + ": a fighter with Witness and Trial (forms on)")
	if pr.is_empty():
		return
	var p = pr[0]
	var r = pr[1]
	var light: float = _blow(S, p, r, "light", 9.0, true, false)
	var heavy: float = _blow(S, p, r, "heavy", 24.0, true, false)
	var broke: float = _blow(S, p, r, "heavy", 24.0, true, true)
	var open: float = _blow(S, p, r, "heavy", 24.0, false, false)
	if on:
		ok(light > 0.0 and heavy > light, "%s: a guarded heavy fills Witness more than a guarded light (%.3f against %.3f)" % [tag, heavy, light])
		ok(absf(heavy / light - 24.0 / 9.0) < 0.02, "%s: ... in proportion to the damage each would have done unguarded (%.3f, want %.3f)" % [tag, heavy / light, 24.0 / 9.0])
		ok(broke == 0.0, "%s: a guard break fills nothing (%.3f)" % [tag, broke])
		ok(open == 0.0, "%s: a blow he doesn't guard fills nothing (%.3f)" % [tag, open])
	else:
		ok(light == 0.0 and heavy == 0.0 and broke == 0.0, "%s: guarded blows fill nothing, as today (%.3f, %.3f, %.3f)" % [tag, light, heavy, broke])
	# A building brought down near him, by his rival, and one by himself
	var bw = null
	for c in S.buildings:
		if bw == null and c.alive:
			bw = c
	ok(bw != null, tag + ": a standing building to stand in for a wreck")
	if bw != null:
		var m: float = WorldBrunt.massOf(bw)
		p.x = SimWrap.wrap(bw.x + 100.0)   # he stands beside it (a building's place is its own: moving him is the sure way)
		p.form.witness = 0.0
		SimForms.wrecked(S, bw, r)
		var byRival: float = p.form.witness
		p.form.witness = 1000.0
		SimForms.wrecked(S, bw, p)
		var byHim: float = p.form.witness - 1000.0
		p.form.witness = 0.0
		if on:
			ok(absf(SimWrap.sdx(p.x, bw.x)) <= p.fd.wRange and byRival == 0.0 and byHim == 0.0, "%s: a building near him fills nothing (by his rival %.3f; by him %.3f)" % [tag, byRival, byHim])
		else:
			ok(absf(SimWrap.sdx(p.x, bw.x)) <= p.fd.wRange and m > 0.0 and byRival == m * p.fd.wPerMass and byHim == -m * p.fd.wOwnMass, "%s: as today, a building near him fills by perMass (%.3f, want %.3f) and his own costs ownMass (%.3f, want %.3f)" % [tag, byRival, m * p.fd.wPerMass, byHim, -m * p.fd.wOwnMass])
	# His care in a Witness form: the pick at II with Witness the fuller (as parity.gd's branch rows stage it)
	p.power = 35.0
	SimForms.readyTick(S, p, SimConst.DT)
	SimFighter.transform(S, p)   # one step a transformation: I first
	p.form.witness = 30.0
	p.form.trial = 10.0
	SimFighter.transform(S, p)
	var want: float = float(FighterData.def(p.id).care) + (0.0 if on else p.fd.wCare)
	ok(p.form.step == 2 and p.form.branch == "witness" and p.care == want, "%s: in a Witness form his care is %.2f (want %.2f; step %d, %s)" % [tag, p.care, want, p.form.step, p.form.branch])
	SimCore.dispose(S)
