extends SceneTree
## QA's duel read for plain_fight (Game Design rulings-2026-12-18 sections 1.1 and 6.1). Computer against computer, a duel (horde false), forms and power on
## (as Combat's Witness probe plays it), Protagonist against Rival, the seating alternating with the seed (even: the Protagonist in slot 0, odd: slot 1).
## One line a match: PD {json}. Read only: it calls the sim's public functions; DirPlainFight.setForce and the Protagonist's guardFill (fd.wGuardFill) are set
## before the match, the two things this read varies.
##   -- <matches> <baseSeed> --level=medium|hard --plain=0|1 [--gf=<guardFill>] [--maxt=900]
## Records per match: end time, who won (and from which slot), the Protagonist's branch picks (step, branch, Witness and Trial fills just before it),
## the launches (all, and BUILDING SMASH by kind of send), structures lost, craters and the fall of structures by the higher tier at the time, civilians (0 by design).

const KO_TAIL: float = 1.0
const MAX_STEPS: int = 400000


func _init() -> void:
	var pos: Array = []
	var level: String = "medium"
	var plain: int = 0
	var gf: float = -1.0
	var maxt: float = 900.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level="):
			level = a.substr(8)
		elif a.begins_with("--plain="):
			plain = int(a.substr(8))
		elif a.begins_with("--gf="):
			gf = float(a.substr(5))
		elif a.begins_with("--maxt="):
			maxt = float(a.substr(7))
		else:
			pos.append(a)
	var n: int = int(pos[0]) if pos.size() > 0 else 2
	var base: int = int(pos[1]) if pos.size() > 1 else 1
	DirAI.level = level
	DirPlainFight.setForce(plain)
	for i in range(n):
		print("PD " + JSON.stringify(_match(base + i, level, plain, gf, maxt)))
	quit(0)


func _match(seed: int, level: String, plain: int, gf: float, maxt: float) -> Dictionary:
	var t0ms: int = Time.get_ticks_msec()
	var S := SimCore.createSim()
	var slots: Array = ["PROTAGONIST", "RIVAL"] if seed % 2 == 0 else ["RIVAL", "PROTAGONIST"]
	SimCore.newMatch(S, seed, {}, {"slots": slots, "forms": true, "power": true, "horde": false})
	var p: int = slots.find("PROTAGONIST")
	var f = S.fighters[p]
	if gf >= 0.0 and SimForms.has(S, f):
		f.fd.wGuardFill = gf
	var rec := {"seed": seed, "level": level, "plain": plain, "gf": (float(f.fd.wGuardFill) if SimForms.has(S, f) else -1.0), "slot": p, "picks": [], "ko": false, "winner": -1, "endT": 0.0,
		"launches": 0, "bsends": 0, "sendKinds": [0, 0, 0, 0, 0], "structs": 0.0, "nStructs": 0, "craters": 0, "cratersByTier": {}, "fallsByTier": {}, "tierMax": [0, 0], "cas": 0.0, "forms": SimForms.has(S, f)}
	var steps: int = 0
	var prev_lost: float = float(S.world.structuresLost)
	var crater_n: int = 0
	while S.T < maxt and steps < MAX_STEPS and not (S.game.ko != null and S.game.koT > KO_TAIL):
		var st0: int = int(f.form.step) if rec.forms else 0
		var w0: float = float(f.form.witness) if rec.forms else 0.0
		var t0: float = float(f.form.trial) if rec.forms else 0.0
		SimCore.step(S)
		steps += 1
		var hi: int = maxi(int(S.fighters[0].tier), int(S.fighters[1].tier))
		for e in S.out.fx:
			var ty: String = String(e.type)
			if ty == "launch_plan":
				var ch: String = String(e.chosen)
				if ch != "" and ch != "KNOCK BACK" and ch != "STAY" and ch != "NONE":
					rec.launches += 1
					var kd: int = DirBrawl.kindOfSend({"name": ch})
					rec.sendKinds[kd] += 1
					if kd == 4:
						rec.bsends += 1
			elif ty == "crater":
				crater_n += 1
				var k: String = str(hi)
				rec.cratersByTier[k] = int(rec.cratersByTier.get(k, 0)) + 1
		S.out.fx.clear()
		S.out.feed.clear()
		var lost: float = float(S.world.structuresLost)
		if lost > prev_lost:
			var kt: String = str(hi)
			rec.fallsByTier[kt] = int(rec.fallsByTier.get(kt, 0)) + int(round(lost - prev_lost))
			prev_lost = lost
		rec.tierMax[0] = maxi(rec.tierMax[0], int(S.fighters[0].tier))
		rec.tierMax[1] = maxi(rec.tierMax[1], int(S.fighters[1].tier))
		if rec.forms:
			var passed: bool = false
			for k2 in f.fd.branchAt:
				if st0 < int(k2) and int(f.form.step) >= int(k2):
					passed = true
			if passed:
				rec.picks.append({"t": snappedf(S.T, 0.01), "step": int(f.form.step), "branch": String(f.form.branch), "W": snappedf(w0, 0.01), "T": snappedf(t0, 0.01)})
	rec.endT = snappedf(S.T, 0.01)
	rec.steps = steps
	rec.ms = Time.get_ticks_msec() - t0ms
	rec.structs = float(S.world.structuresLost)
	rec.nStructs = S.buildings.size()
	rec.craters = crater_n
	rec.cas = float(S.world.casualties)
	if S.game.ko != null:
		rec.ko = true
		rec.winner = 1 - S.fighters.find(S.game.ko)
	rec.protagWon = rec.winner == p
	rec.rivalWon = rec.ko and rec.winner != p
	SimCore.dispose(S)
	return rec
