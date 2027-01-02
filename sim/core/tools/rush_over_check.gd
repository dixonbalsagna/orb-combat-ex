extends SceneTree
## A lunge over a house (data/combat/depth.json "rushOver"; Camera's jump, 2027-01-02). Staged, so it holds on any tree: on
## planet 5, the tallest house with clear ground 25 bh to each side, a lunge from one side to a fighter standing on the other,
## 60 ticks. With the switch it is never stuck, put back or jumping, and is there on its own tick. Without it (the control) it is stuck.
##   godot --headless --path . --script res://sim/core/tools/rush_over_check.gd

const BH: float = 75.0
const TICKS: int = 70
const SIDE: float = 1875.0   # 25 bh
const OFF: float = 187.5     # beside the mark, as the director's lunges stop

var fails: int = 0


func _ok(c: bool, what: String) -> void:
	if c:
		print("ok    " + what)
	else:
		fails += 1
		print("FAIL  " + what)


## Both on the ground 25 bh each side of the tallest house that leaves them clear of any other, and the lunge begun.
func _stage(over: bool, out: Dictionary) -> SimState:
	var S: SimState = null
	var best: float = 0.0
	var at: float = 0.0
	var atZ: float = 0.0
	for pl in [5, 1, 2, 3, 4, 6, 7, 8]:   # the first planet with such a house; towns may stand none on the fighters' own plane
		if S != null:
			SimCore.dispose(S)
		S = SimCore.createSim()
		SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": pl, "planetGen": 3, "walls": true, "rushOver": over})
		for b in S.buildings:
			var tall: float = WorldStructures.curH(b)
			var z: float = 0.0 if SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz) else b.z   # else both stand at its depth
			if not b.alive or tall < 15.0 * BH or tall <= best or not SimBox.span(b, z, SimDepth.rx, SimDepth.rz):
				continue
			var ya: float = WorldTerrain.groundY(S, SimWrap.wrap(b.x - SIDE)) + 2.0 * BH
			var yb: float = WorldTerrain.groundY(S, SimWrap.wrap(b.x + SIDE)) + 2.0 * BH
			if DirWalls.inside(S, SimWrap.wrap(b.x - SIDE), ya, z) == null and DirWalls.inside(S, SimWrap.wrap(b.x + SIDE), yb, z) == null:
				best = tall
				at = b.x
				atZ = z
		if best > 0.0:
			break
	var A = S.fighters[0]
	var B = S.fighters[1]
	out["z"] = atZ
	out.house = best / BH
	for f in [A, B]:
		f.x = SimWrap.wrap(at + (-SIDE if f == A else SIDE))
		f.y = WorldTerrain.groundY(S, f.x) + 2.0 * BH
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
	var r := SimState.Rush.new()
	r.tgt = B
	r.off = -OFF
	r.end = S.T + 60.5 * SimConst.DT
	A.z = atZ
	B.z = atZ
	A.rush = r
	return S


func _run(over: bool) -> Dictionary:
	var out: Dictionary = {"house": 0.0, "long": 0, "over": 0, "stuck": 0, "back": 0, "jumps": 0, "worst": 0.0, "first": "", "hash": "", "there": -1, "miss": 0.0}
	var S: SimState = _stage(over, out)
	var seen: Array = [null, null]
	var pace: Array = [0.0, 0.0]
	for t in range(TICKS):
		var was: Array = []
		for k in range(2):
			var f = S.fighters[k]
			var r = f.rush
			var tx: float = f.x if r == null else (r.tgt.x + r.off if r.tgt != null else r.px)
			was.append([f.x, f.y, r, tx])
		S.fighters[1].z = out.z   # the rival stands where he was put
		var T0: float = S.T
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
		for k in range(2):
			var f = S.fighters[k]
			var r = was[k][2]
			if r == null or f.state == "launched" or f.state == "juggled" or f.state == "down" or (f.rush != null and f.rush != r):
				continue
			var x0: float = was[k][0]
			var tx: float = r.tgt.x + r.off if r.tgt != null else r.px
			var ty: float = r.tgt.y if r.tgt != null else r.py
			var left: float = Vector2(SimWrap.sdx(x0, was[k][3]), ty - float(was[k][1])).length()
			if k == 0 and f.rush == null and out.there < 0:
				out.there = t + 1
				out.miss = absf(SimWrap.sdx(f.x, tx)) / BH
			if seen[k] != r:
				seen[k] = r
				var n: float = maxf((r.end - T0) / SimConst.DT, 1.0)
				pace[k] = left / n
				if pace[k] > 0.0:
					out.long += 1
					out.over += 1 if r.over else 0
			if pace[k] <= 0.0 or S.T <= T0:
				continue
			var dx: float = SimWrap.sdx(x0, f.x)
			var step: float = Vector2(dx, f.y - float(was[k][1])).length()
			var still: bool = absf(SimWrap.sdx(was[k][3], tx)) < BH
			var bad: String = ""
			if f.rush != null and absf(dx) < 1.0 and absf(SimWrap.sdx(f.x, tx)) > 5.0 * BH and absf(f.y - float(was[k][1])) < 2.0 * BH:
				out.stuck += 1
				bad = "stuck"
			if still and dx * signf(SimWrap.sdx(x0, tx)) < -1.0 and absf(SimWrap.sdx(x0, tx)) > 5.0 * BH:
				out.back += 1
				bad = "put back"
			if step > 6.0 * BH and step > 2.5 * float(pace[k]):
				out.jumps += 1
				bad = "jump of %.1f bh" % (step / BH)
			out.worst = maxf(float(out.worst), step / float(pace[k]))
			if bad != "" and out.first == "":
				out.first = "%s at tick %d, body %d, x %.0f, y %.0f" % [bad, S.tick, k, f.x, f.y]
	out.hash = SimHash.stateHash(S).gameplay
	SimCore.dispose(S)
	return out


func _init() -> void:
	var a: Dictionary = _run(true)
	_ok(float(a.house) >= 15.0 and a.over == 1, "a lunge past a house %.0f bh tall, and the switch takes it" % a.house)
	_ok(a.stuck == 0 and a.back == 0 and a.jumps == 0, "never stuck, put back or jumping (stuck %d ticks, back %d, jumps %d; the fastest tick %.2f times its pace) %s" % [a.stuck, a.back, a.jumps, a.worst, a.first])
	_ok(a.there >= 59 and a.there <= 62 and float(a.miss) < 1.0, "there on its own tick (tick %d, %.1f bh off)" % [a.there, a.miss])
	var a2: Dictionary = _run(true)
	_ok(a2.hash == a.hash, "a second run is the same")
	var b: Dictionary = _run(false)
	_ok(b.stuck + b.back + b.jumps > 0, "CONTROL, without it: stuck %d ticks, back %d, jumps %d, the fastest %.2f times; first: %s" % [b.stuck, b.back, b.jumps, b.worst, b.first])
	print("rush_over_check: %s" % ("ok" if fails == 0 else "%d check(s) failed" % fails))
	quit(1 if fails > 0 else 0)
