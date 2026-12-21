extends SceneTree
## The swing's pose list from its index (sim/core/swing.gd, SimSwing._ixCand; Performance's cause 2, docs/perf/rotation-drops-2026-12-19.md):
## godot --headless --path . --script res://sim/core/tools/pose_index_check.gd
## - on the default field world and on planets 7 and 12: for 1,000 sets of centres (one to four, anywhere on the planet, each reach from
##   nothing to past half the sphere, the data's three among them), the buildings the index's candidates pass are exactly the buildings
##   a walk of every one passes, in the same order
## - a city match with a swing asked every 300 ticks, once with the index and once with the walk (SimSwing.ixOff): the pose list and the
##   gameplay hash the same (the list at every tick, the hash every 60 ticks), in a duel and in Pile-On
## --negative-control takes the cells' radius away (SimSwing.ixBlind): the index then misses buildings, and the checks have to see it.
##   It runs the default world's sets only, which is where the blind index fails first (about a minute; CI's budget, 2026-12-21).
## Each part prints its time (the machine's, not a result).

const SETS: int = 1000

var fails: int = 0


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)


func _pass(S: SimState, list: PackedInt32Array, cx: PackedFloat64Array, cc: PackedFloat64Array) -> PackedInt32Array:
	var q: PackedFloat64Array = S.bDir
	var out := PackedInt32Array()
	var nc: int = cc.size()
	for i in list:
		var ax: float = q[i * 3]
		var ay: float = q[i * 3 + 1]
		var az: float = q[i * 3 + 2]
		for c in range(nc):
			if ax * cx[c * 3] + ay * cx[c * 3 + 1] + az * cx[c * 3 + 2] >= cc[c]:
				out.append(i)
				break
	return out


func _sets(name: String, setup: Dictionary) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, setup)
	if S.frame == null or S.bX.size() == 0:
		ok(false, "%s: a field world with buildings" % name)
		return
	var n: int = S.bX.size()
	var rng := SimRng.new(1220 + n)
	var all := PackedInt32Array(range(n))
	var d: Dictionary = SimSwing.data()
	var reaches: Array = [float(d.poseReach), float(d.poseBody), float(d.poseShot), 0.0, 1.0, 20000.0, 60000.0, 90000.0]
	var bad: int = 0
	var met: int = 0
	var first: String = ""
	var t0: int = Time.get_ticks_msec()
	for t in range(SETS):
		var cx := PackedFloat64Array()
		var cc := PackedFloat64Array()
		var k: int = 1 + int(rng.next() * 4.0)
		for c in range(k):
			var x: float = rng.next() * SimConst.NC * SimConst.COL
			var z: float = (rng.next() - 0.5) * 2.0 * SimField.R * 1.5
			SimField.placeIn(S.frame, x, z)
			cx.append(SimField.ox)
			cx.append(SimField.oy)
			cx.append(SimField.oz)
			var r: float = reaches[int(rng.next() * reaches.size())] if rng.next() < 0.5 else rng.next() * 30000.0
			cc.append(SimDetMath.cos(r / SimField.R))
		var walk: PackedInt32Array = _pass(S, all, cx, cc)
		var idx: PackedInt32Array = _pass(S, SimSwing._ixCand(S, cx, cc), cx, cc)
		met += walk.size()
		if walk != idx:
			bad += 1
			if first == "":
				first = "set %d: the walk %d buildings, the index %d" % [t, walk.size(), idx.size()]
	print("  %s: %d buildings, %d sets, %d met in all; %d differ%s (%d ms)" % [name, n, SETS, met, bad, "" if first == "" else " (" + first + ")", Time.get_ticks_msec() - t0])
	ok(bad == 0, "%s: the index's list is the walk's, for every set (%d differ)" % [name, bad])
	SimCore.dispose(S)


func _stage(S: SimState) -> void:
	var w: float = SimConst.PLANET_NC * SimConst.COL
	var n: int = int(w / 2000.0)
	var bins := PackedInt32Array()
	bins.resize(n)
	for b in S.buildings:
		if b.alive:
			bins[clampi(int(SimWrap.wrap(b.x) / 2000.0), 0, n - 1)] += 1
	var best: int = 0
	var score: int = -1
	for i in range(n):
		var sum: int = bins[(i + n - 1) % n] + bins[i] + bins[(i + 1) % n]
		if sum > score:
			score = sum
			best = i
	var cx: float = best * 2000.0 + 1000.0
	var x0: float = S.fighters[0].x
	for f in S.fighters:
		if f.hd != null and f.out:
			continue
		f.x = SimWrap.wrap(cx + SimWrap.sdx(x0, f.x))
		f.y = maxf(float(f.y), WorldTerrain.groundY(S, f.x) + 100.0)


func _match(setup: Dictionary, walk: bool) -> Array:
	SimSwing.ixOff = walk
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, setup)
	var way: float = 1.0
	var out: Array = []
	for t in range(2400):
		if t == 120:
			_stage(S)
		if t > 120 and t % 300 == 0:
			if SimSwing.ask(S, {"deg": 90.0 * way, "cause": "launch"}):
				way = -way
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
		out.append(str(S.bList.size()) + ":" + str(hash(S.bList)) + (":" + str(SimHash.stateHash(S).gameplay) if t % 60 == 0 else ""))   # the list every tick, the whole state every 60 (a state hash every tick was most of the check's time)
	SimCore.dispose(S)
	SimSwing.ixOff = false
	return out


func _init() -> void:
	SimInputData.load_and_apply()
	var neg: bool = OS.get_cmdline_user_args().has("--negative-control")
	if neg:
		SimSwing.ixBlind = 1
	_sets("the default world", {"intro": false, "horde": false})
	if neg:
		print("pose_index_check negative control %s: cells with no radius made %d checks fail" % ["PASS" if fails > 0 else "FAIL", fails])
		quit(0 if fails > 0 else 1)
		return
	_sets("planet 7", {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3})
	_sets("planet 12", {"intro": false, "horde": false, "planet": 12, "touch": 1, "planetGen": 3})
	for c in [["a duel", {"intro": false, "horde": false}], ["Pile-On", {"intro": false, "horde": true}], ["a duel with the walls on (their stop-short reads the cells)", {"intro": false, "horde": false, "walls": true}]]:
		var t0: int = Time.get_ticks_msec()
		var a: Array = _match(c[1], false)
		var b: Array = _match(c[1], true)
		var differ: int = 0
		var at: int = -1
		for t in range(a.size()):
			if a[t] != b[t]:
				differ += 1
				if at < 0:
					at = t
		print("  %s in the city, swings every 300 ticks: %d ticks, %d differ%s (%d ms, both runs)" % [c[0], a.size(), differ, "" if at < 0 else " (first at %d)" % at, Time.get_ticks_msec() - t0])
		ok(differ == 0, "%s: the pose list (every tick) and the hash (every 60) with the index are the walk's" % c[0])
	print("POSE INDEX CHECK: %d failed" % fails)
	quit(1 if fails > 0 else 0)
