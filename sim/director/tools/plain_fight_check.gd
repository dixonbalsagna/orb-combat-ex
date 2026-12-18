extends SceneTree
## The plain fight's rows (Game Design, rulings-2026-12-18.md section 1.1; data/director/plain_fight.json, DirPlainFight.on()).
##   godot --headless --path . --script res://sim/director/tools/plain_fight_check.gd
## - In a duel beside a town, the computer's input moves it only at its rival, or away by its retreat rules. Computer against computer at the
##   most lived-in spot on the ring, the Protagonist with Witness's care and the wall lean's shares forced to every string: with the switch on
##   the roam never leads, the brawl nudge's people branch never fires and the wall lean takes no target. The same staging with it off: the
##   roam leads, which proves the staging (the people branch and the lean are printed).
## - A launch, a throw and a swing score the same whichever fighter attacks. Beside the town, the attacker's care (a hero's, a villain's,
##   none, so its role) changes no launch candidate's score, no throw the computer picks and no swing direction's score with the switch on.
##   With it off each one moves, which proves the staging.
## Ends on the verdict line.

var failed: int = 0
const FIELD: Dictionary = {"intro": false, "planet": 7, "touch": 1, "planetGen": 3, "aiLevel": "medium", "horde": false}
const TICKS: int = 1800


func _init() -> void:
	_duel()
	_alike()
	DirPlainFight.setForce(-1)
	print("PLAIN FIGHT: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


func _match(ai: bool) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": ai, "p2": ai}, FIELD)
	return S


## The most lived-in spot on the ring (livedNear over radius r, the launch planner's by default, in 1 bh steps): [x, its livedNear].
func _town(S: SimState, r: float = DirLaunch.CARE_R) -> Array:
	var best: float = -1.0
	var bx: float = 0.0
	for k in range(int(SimConst.W / DirBands.BH)):
		var x: float = SimWrap.wrap(float(k) * DirBands.BH)
		var v: float = float(WorldStructures.livedNear(S, x, r))
		if v > best:
			best = v
			bx = x
	return [bx, best]


## The defender at x, the attacker 300 units before him, both on the ground in the fight's plane.
func _place(S: SimState, x: float) -> void:
	S.fighters[1].x = SimWrap.wrap(x)
	S.fighters[0].x = SimWrap.wrap(x - 300.0)
	for f in [S.fighters[0], S.fighters[1]]:
		f.y = WorldTerrain.groundY(S, f.x) + 2.0
		f.z = 0.0


func _duel() -> void:
	print("-- a duel beside a town: the computer's input")
	var w: Dictionary = DirWalk.cfg().ai
	var keep: Dictionary = w.duplicate(true)
	DirWalk.setForce(1)
	w["enabled"] = true
	w["hero"] = 1.0
	w["villain"] = 1.0
	var got: Array = []
	for plain in [0, 1]:
		DirPlainFight.setForce(plain)
		var S := _match(true)
		var tw: Array = _town(S)
		_place(S, float(tw[0]))
		S.fighters[0].care = 0.5   # Witness's care (the Protagonist's branch), so the people branch and the aims have something to read
		DirAI.roamLedForTests = 0
		DirBrawl.peopleNudgeForTests = 0
		var lean: int = 0
		for _t in range(TICKS):
			for f in S.fighters:
				f.hp = f.maxhp   # (no brink, no end: the roam yields on the brink)
			SimCore.step(S, [null, null])
			S.out.fx.clear()
			S.out.feed.clear()
			for f in S.fighters:
				if DirWalk._g(f, DirWalk.W_TGT) > 0:
					lean += 1
		got.append([DirAI.roamLedForTests, DirBrawl.peopleNudgeForTests, lean, float(tw[0]), float(tw[1])])
		SimCore.dispose(S)
	for k in keep:
		w[k] = keep[k]
	DirWalk.setForce(-1)
	var off: Array = got[0]
	var on: Array = got[1]
	_expect(int(off[0]) > 0, "the staging: switch off, %d ticks beside a town (x %.0f, livedNear %.2f): the roam led %d ticks; the people branch %d nudges, the lean %d ticks" % [TICKS, float(off[3]), float(off[4]), int(off[0]), int(off[1]), int(off[2])])
	_expect(int(on[0]) == 0 and int(on[1]) == 0 and int(on[2]) == 0, "the plain fight: the computer's input takes nothing from the town: the roam led %d ticks, the people branch %d nudges, the lean %d ticks" % [int(on[0]), int(on[1]), int(on[2])])


func _alike() -> void:
	print("-- a launch, a throw and a swing, whichever fighter attacks")
	var cand: Dictionary = {"d": 1200.0, "turn": 40.0, "id": -1, "k": 0.0, "b": 6.0, "kind": "city", "far": false}
	var across: float = float(DirGrapple.cfg().throw.acrossBh) * DirInterrupt.BH
	var popR: float = DirLaunch.CARE_R   # the staging: the throw's people read over the launch planner's radius (its own popR, 3 bh, finds nobody on the test field)
	for plain in [0, 1]:
		DirPlainFight.setForce(plain)
		var launches: Array = []
		var throws: Array = []
		var swings: Array = []
		var lived: float = 0.0
		var thrown: float = 0.0
		for care in [0.5, -0.5, 0.0]:
			# each attacker on a fresh match, the same seed and setup: the planner keeps counts between asks
			var S := _match(false)
			var tw: Array = _town(S)
			lived = float(tw[1])
			var A = S.fighters[0]
			var D = S.fighters[1]
			A.care = care
			A.anguish = 50.0
			_place(S, float(tw[0]))
			var r: Dictionary = DirLaunch.chooseLaunch(S, A, D, 2400.0, false, "", 0, false, false, false, 7)   # (drawKey 7: keyed noise)
			var ls: Array = []
			for c in r.all:
				ls.append([String(c.name), snappedf(float(c.s), 0.0001)])
			launches.append(ls)
			swings.append(snappedf(float(DirSwing._direction(S, cand, A, 1, 1200.0, 40.0, null, {}).s), 0.0001))
			var tt: Array = _town(S, popR)   # the throw reads people within its own popR of where it lands
			thrown = float(tt[1]) / maxf(0.001, float(WorldStructures.livedNearRef(S)))
			_place(S, float(tt[0]) - across)   # the throw across lands acrossBh beyond him: among the people
			var th: Array = []
			var ta: Dictionary = DirGrapple.cfg().throw.ai
			var cw = ta.get("careW", 1.0)
			var pr = ta.get("popR", 3.0)
			ta["careW"] = 2.0 / maxf(thrown, 0.000001)   # the staging: the people term raised so a care of 0.5 doubles or floors across (the test town is a tiny share of World's reference)
			ta["popR"] = popR / DirInterrupt.BH
			for k in range(256):
				th.append(DirGrapple._aiThrowQ(S, A, D, k))
			ta["careW"] = cw
			ta["popR"] = pr
			throws.append(th)
			SimCore.dispose(S)
		var sameL: bool = launches[0] == launches[1] and launches[1] == launches[2]
		var sameT: bool = throws[0] == throws[1] and throws[1] == throws[2]
		var sameS: bool = swings[0] == swings[1] and swings[1] == swings[2]
		var n: Array = []
		for t in throws:
			n.append((t as Array).count(2))
		if plain == 0:
			_expect(not sameL, "the staging: switch off, beside a town (livedNear %.2f), the launch candidates' scores move with the attacker's care (%s)" % [lived, _diff(launches)])
			_expect(not sameT, "the staging: switch off, where a throw lands among people (a share %.5f of World's reference; careW and popR raised for the row), the computer's throws move with its care (across %s of 256)" % [thrown, str(n)])
			_expect(not sameS, "the staging: switch off, a swing direction's score moves with the attacker's care (%s)" % str(swings))
		else:
			_expect(sameL, "the plain fight: every launch candidate scores the same whoever attacks (%d candidates; %s)" % [(launches[0] as Array).size(), _diff(launches)])
			_expect(sameT, "the plain fight: the computer's throws are the same whoever throws, careW and popR raised and all (across %s of 256)" % str(n))
			_expect(sameS, "the plain fight: a swing direction scores the same whoever attacks (%s)" % str(swings))


## The first candidate whose score differs between the three attackers, or "all alike".
func _diff(L: Array) -> String:
	for i in range(maxi((L[0] as Array).size(), maxi((L[1] as Array).size(), (L[2] as Array).size()))):
		var row: Array = []
		for l in L:
			row.append(l[i] if i < (l as Array).size() else null)
		if row[0] != row[1] or row[1] != row[2]:
			return "first difference at %d: %s" % [i, str(row)]
	return "all alike, best %s" % _best(L[0])


func _best(ls: Array) -> String:
	return "none" if ls.is_empty() else "%s %.1f" % [String(ls[0][0]), float(ls[0][1])]
