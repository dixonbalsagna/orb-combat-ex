extends SceneTree
## X-17 for A2 (the EP, 2026-12-01; docs/ep/reviews/A2-sprint.md, "What does X-17 mean for A2?"): the computer uses only inputs a
## player has. Read-only: it plays matches on the tree it is given and reads the computer's own record (SimIntent, f.input) on every
## tick, as the sim read it, and the beams it starts. Take it on the candidate's export, with the candidate's data.
##   bash tools/godot-run.sh --path <tree> --script res://sim/director/tools/ai_inputs_check.gd -- [matches a cell, 1] [base seed, 1701] [--capsec=240]
## Cells: easy, medium and hard, each computer against computer and computer against an idle player (its pacing against a human).
## Rows, for the computer's slots only:
##   R1 carried: every field of its record survives SimIntent.canon, the form a pad's input, a replay and a peer all take. A field that
##      changes is an input no player can send. The stick's grid (k / 127) is R1s, reported apart: finer than a pad, not another input.
##   R2 the legacy stance: i.stance at 0 or above, which no pad layout writes (SimLayout writes -1).
##   R3 masks: stanceMask and rsMask are masks a pad's layout can send: 0, one shoulder button, or an enabled hybrid (SimStance.hybrids()).
##   R4 beams, X-17's own line: each beam a computer slot starts (the exchange beam's beam_charge start, or the beam trial's beam_fire
##      "space") is "stick" when its beam_stage cue came within 5 ticks before (QA's rule, qa/godot/x17_count.gd), or its record let RB's
##      right stick go (rsRelease on the RB layer) within the stick beam's maxWaitTicks before it (the signature spec's source rule; more than
##      5 ticks late is listed apart as "late", with its delay); "rtb" with RT held (stanceMask bit 4: RT + B); anything else is "other".
## The director's own presses for the computer (a press queued by a number: DirAI.react, the riposte, the punish, the exchange's AI
## press beats) are not in its record, so R1 to R3 can't see them; a beam from one is still R4's. They are listed in the park's README.
## Fails when R1, R2, R3 or R4's other is above 0. The last line is the verdict: "AI INPUTS: N check(s) failed".

var failed: int = 0
var capsec: float = 240.0
var tot: Dictionary = {}
var _fields: Array = []
var _masks: Array = [0, 1, 2, 4, 8]
const EXAMPLES: int = 4


func ok(cond: bool, what: String) -> void:
	if cond:
		print("ok   " + what)
	else:
		failed += 1
		print("FAIL " + what)


func _init() -> void:
	SimInputData.load_and_apply()
	var n: int = 1
	var base: int = 1701
	var pos: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capsec="):
			capsec = float(a.substr(9))
		else:
			pos.append(a)
	if pos.size() > 0:
		n = int(pos[0])
	if pos.size() > 1:
		base = int(pos[1])
	for p in SimIntent.new().get_property_list():
		if (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and p.name != "mx" and p.name != "my":
			_fields.append(p.name)
	for h in SimStance.hybrids():
		if not _masks.has(int(h)):
			_masks.append(int(h))
	print("AI INPUTS: fields %d (%s); masks a pad sends %s; %d a cell, base seed %d, cap %.0f s" % [_fields.size(), ",".join(_fields), str(_masks), n, base, capsec])
	_unit()
	tot = _blank()
	var cell: int = 0
	for level in ["easy", "medium", "hard"]:
		for kind in ["cvc", "cvi"]:
			for m in range(n):
				var r: Dictionary = _match(base + cell * 100 + m, level, kind)
				_add(tot, r)
			cell += 1
	print("AI TOTAL slot-ticks %d; R1 lost %d %s; R1s off the stick grid %d; R2 %d; R3 %d %s; R4 stick %d (late %d), rtb %d, other %d" % [tot.ticks, tot.r1, str(tot.r1f), tot.r1s, tot.r2, tot.r3, str(tot.r3m), tot.stick, tot.late, tot.rtb, tot.other])
	ok(tot.ticks > 0, "the computer played: %d slot-ticks" % tot.ticks)
	ok(tot.r1 == 0, "R1: every field of the computer's record is one a player's input carries (%d ticks lost a field %s)" % [tot.r1, str(tot.r1f)])
	ok(tot.r2 == 0, "R2: the computer never sends the legacy stance no pad writes (%d ticks)" % tot.r2)
	ok(tot.r3 == 0, "R3: every stance mask the computer sends is one a pad's layout sends (%d ticks: %s)" % [tot.r3, str(tot.r3m)])
	ok(tot.stick + tot.rtb + tot.other > 0, "R4 has beams to read: %d" % (tot.stick + tot.rtb + tot.other))
	ok(tot.other == 0, "R4: every computer beam came from the stick beam or RT + B (stick %d, rtb %d, other %d)" % [tot.stick, tot.rtb, tot.other])
	print("R1s (reported, not failed): %d slot-ticks with the stick off the pad's 1 / 127 grid" % tot.r1s)
	print("AI INPUTS: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _blank() -> Dictionary:
	return {"ticks": 0, "r1": 0, "r1f": {}, "r1s": 0, "r2": 0, "r3": 0, "r3m": {}, "stick": 0, "late": 0, "rtb": 0, "other": 0, "ex": []}


func _add(a: Dictionary, b: Dictionary) -> void:
	for k in ["ticks", "r1", "r1s", "r2", "r3", "stick", "late", "rtb", "other"]:
		a[k] += int(b[k])
	for d in ["r1f", "r3m"]:
		for k in b[d]:
			a[d][k] = int(a[d].get(k, 0)) + int(b[d][k])


## R4's source of a beam started at tick t: its thrower's last beam_stage cue, last RB-layer release and stance mask then.
func _src(t: int, stage: int, rel: int, mask: int, wait: int) -> String:
	if t - stage <= 5:
		return "stick"
	if t - rel <= wait:
		return "stick" if t - rel <= 5 else "late"
	if (mask & 4) != 0:
		return "rtb"
	return "other"


## R4's rule on hand-made cases, so a count of 0 is a rule that can say "other".
func _unit() -> void:
	var w: int = 90
	ok(_src(100, 97, -100000, 0, w) == "stick", "R4 rule: a stage cue 3 ticks before is the stick beam")
	ok(_src(100, -100, 98, 2, w) == "stick", "R4 rule: an RB release 2 ticks before is the stick beam")
	ok(_src(100, -100, 40, 0, w) == "late", "R4 rule: an RB release 60 ticks before is the stick beam, fired late")
	ok(_src(100, -100, 5, 4, w) == "rtb", "R4 rule: a release past maxWaitTicks with RT held is RT + B")
	ok(_src(100, -100, -100000, 4, w) == "rtb", "R4 rule: RT held and nothing else is RT + B")
	ok(_src(100, 90, -100000, 0, w) == "other", "R4 rule: a stage cue 10 ticks before and no RT is other")
	ok(_src(100, -100, -100000, 2, w) == "other", "R4 rule: B with RB held and no release is other")
	ok(_src(100, -100, -100000, 0, w) == "other", "R4 rule: B alone is other")


func _offGrid(v: float) -> bool:
	return absf(v * 127.0 - roundf(v * 127.0)) > 1e-6 or absf(v) > 1.0


func _match(seed_: int, level: String, kind: String) -> Dictionary:
	var hub := SimInputHub.new()
	var su: Dictionary = hub.setup().duplicate()
	su["intro"] = false
	su["aiLevel"] = level
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": kind == "cvc", "p2": true}, su)
	var r: Dictionary = _blank()
	var stageT: Dictionary = {}
	var relT: Dictionary = {}
	var wait: int = int(DirBeamMove.cfg().get("maxWaitTicks", 90))
	var t: int = 0
	while (S.T < capsec or S.game.ko != null) and not (S.game.ko != null and S.game.koT > 3.0) and t < 100000:
		SimCore.step(S)
		t += 1
		for k in range(S.fighters.size()):
			var f = S.fighters[k]
			if f.ai == null:
				continue
			r.ticks += 1
			var i: SimIntent = f.input
			if i.rsRelease and (int(i.rsMask) & 2) != 0:
				relT[k] = t
			var c: SimIntent = SimIntent.canon(i)
			var lost: Array = []
			for nm in _fields:
				if i.get(nm) != c.get(nm):
					lost.append(nm)
			if not lost.is_empty():
				r.r1 += 1
				for nm in lost:
					r.r1f[nm] = int(r.r1f.get(nm, 0)) + 1
				if r.ex.size() < EXAMPLES:
					r.ex.append("R1 t=%d slot %d %s: %s" % [t, k, f.name, ", ".join(lost.map(func(x): return "%s %s -> %s" % [x, str(i.get(x)), str(c.get(x))]))])
			if _offGrid(i.mx) or _offGrid(i.my):
				r.r1s += 1
			if i.stance >= 0.0:
				r.r2 += 1
				if r.ex.size() < EXAMPLES:
					r.ex.append("R2 t=%d slot %d %s: stance %s" % [t, k, f.name, str(i.stance)])
			for mk in [["stanceMask", int(i.stanceMask)], ["rsMask", int(i.rsMask)]]:
				if not _masks.has(int(mk[1])):
					r.r3 += 1
					var key: String = "%s=%d" % [mk[0], int(mk[1])]
					r.r3m[key] = int(r.r3m.get(key, 0)) + 1
					if r.ex.size() < EXAMPLES:
						r.ex.append("R3 t=%d slot %d %s: %s" % [t, k, f.name, key])
		for e in S.out.fx:
			if e.type != "cue":
				continue
			var a: int = int(e.actor)
			if a < 0 or a >= S.fighters.size() or S.fighters[a].ai == null:
				continue
			var k2: String = str(e.kind)
			if k2 == "beam_stage":
				stageT[a] = t
			elif (k2 == "beam_charge" and str(e.text) == "start") or (k2 == "beam_fire" and str(e.text) == "space"):
				var dl: int = t - int(relT.get(a, -100000))
				var src: String = _src(t, int(stageT.get(a, -100)), int(relT.get(a, -100000)), int(S.fighters[a].input.stanceMask), wait)
				if src == "stick" or src == "late":
					r.stick += 1
					if src == "late":
						r.late += 1
						if r.ex.size() < EXAMPLES:
							r.ex.append("R4 late t=%d slot %d %s: the stick beam fired %d ticks after its release (%s)" % [t, a, S.fighters[a].name, dl, k2])
				elif src == "rtb":
					r.rtb += 1
				else:
					r.other += 1
					if r.ex.size() < EXAMPLES:
						var fi: SimIntent = S.fighters[a].input
						r.ex.append("R4 t=%d slot %d %s: a beam with no stick stage and no RT (sig %s, sigHeld %s, mask %d, exchange %s)" % [t, a, S.fighters[a].name, str(fi.sig), str(fi.sigHeld), int(fi.stanceMask), (str(DirBrawl.exOf(S).kind) if DirBrawl.exOf(S) != null else "none")])
		S.out.fx.clear()
		S.out.feed.clear()
	print("AI CELL %s %s seed %d: T %.0f s%s, slot-ticks %d; R1 %d %s; R1s %d; R2 %d; R3 %d %s; R4 stick %d (late %d), rtb %d, other %d" % [level, kind, seed_, S.T, (" KO" if S.game.ko != null else ""), r.ticks, r.r1, str(r.r1f), r.r1s, r.r2, r.r3, str(r.r3m), r.stick, r.late, r.rtb, r.other])
	for x in r.ex:
		print("  " + x)
	SimCore.dispose(S)
	return r
