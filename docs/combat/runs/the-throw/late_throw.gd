extends SceneTree
## Throws late in a real fight (the Executive Producer, 22 December 2026): two computers fight on each of the 12 planets from an entrance that dug no craters; after 60 and 120 seconds both stop, and the first fighter throws
## the second one toward, from where the fight left them, at tiers 2 to 4. How many slides cross a crater, and how many of those go up. One JSON line a throw ("L ").
##   copy into a tree's sim/director/tools/, set that tree to Orb's state, then:
##   godot --headless --path . --script res://sim/director/tools/late_throw.gd -- [--planets=1,2] [--tiers=2,3,4] [--times=60,120] [--level=medium] [--energy=0] [--seed=100] [--arms=game] [--sides=on,back] [--try=res://sim/world/contact.gd:K_RIMLIFT=1]
## The fight is saved before the throws and put back after each (NetSnapshot, the network play's own), so every throw starts from the same tick and the fight goes on as if nobody had thrown (--tiers=none shows that).
## Craters are looked up in the planet's store at the planet point the body is on, never by strip x: u is how far they are from the nearest crater's centre, in its radii. `near` is the game's own lip rule (WorldContact._nearRim), by strip x.
## arms: game, as it is; try, the same throws from the same places with the --try statics set (script:name=value, several with commas), so a cure is judged throw against throw; the fight before them is always the game's.
## 22 December's run was --arms=game,try with the lip rule's extra lift off (K_RIMLIFT 1). Read the logs with late_read.py.
## sides: on, thrown the way they already face each other; back, the thrower stands on the rival's other side.

const BH: float = 75.0

var tries: Array = []   # [script, name, the value tried, the game's own]


func _init() -> void:
	for t in _arg("try", "res://sim/world/contact.gd:K_RIMLIFT=1").split(","):
		var sc: String = t.substr(0, t.rfind(":"))
		var kv: PackedStringArray = t.substr(t.rfind(":") + 1).split("=")
		tries.append([load(sc), kv[0], str_to_var(kv[1]), null])
	for p in _arg("planets", "1,2,3,4,5,6,7,8,9,10,11,12").split(","):
		_match(int(p))
	print("LATE THROW: done")
	quit(0)


func _arg(name_: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name_ + "="):
			return a.substr(name_.length() + 3)
	return d


func _word(dir: int, start: bool, release: bool, held: bool, lvl: int) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = start
	i.rsRelease = release
	i.rsHeld = held
	i.rsDir = dir
	i.rsLevel = lvl
	return i


func _step(S: SimState, a = null) -> void:
	SimCore.step(S, [a if a != null else SimIntent.new(), SimIntent.new()])


func _clear(S: SimState) -> void:
	S.out.fx.clear()
	S.out.feed.clear()


func _axis(S: SimState) -> Array:
	var f = S.frame
	return [f.ty * f.pz - f.tz * f.py, f.tz * f.px - f.tx * f.pz, f.tx * f.py - f.ty * f.px]


func _turn(a: Array, b: Array) -> float:
	var c := Vector3(a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
	return rad_to_deg(atan2(c.length(), a[0] * b[0] + a[1] * b[1] + a[2] * b[2]))


func _up(S: SimState, f) -> float:
	return (f.y - WorldTerrain.groundY(S, f.x, f.z)) / BH


func _match(planet: int) -> void:
	var su: Dictionary = {"horde": false, "intro": "skip", "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "medium", "aiLevel": _arg("level", "medium")}
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	SimIntro._ensure()
	SimIntro.craterE = float(_arg("energy", "0"))
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, int(_arg("seed", "100")) + planet, {"p1": true, "p2": true}, su)   # true: the computer plays it
	for t in tries:   # read once the match has loaded the data
		t[3] = t[0].get(t[1])
		assert(t[3] != null, "no static " + t[1])
	var ax0: Array = _axis(S)
	for at in _arg("times", "60,120").split(","):
		while S.T < float(at) and S.game.ko == null:
			SimCore.step(S, [null, null])
			_clear(S)
		var A = S.fighters[0]
		var D = S.fighters[1]
		print("M " + JSON.stringify({"planet": planet, "at": float(at), "T": snappedf(S.T, 0.01), "tick": S.tick, "ko": S.game.ko != null, "tiers": [A.tier, D.tier], "hp": [snappedf(A.hp, 0.1), snappedf(D.hp, 0.1)], "x": [snappedf(A.x, 0.01), snappedf(D.x, 0.01)],
			"craters": S.craters.size(), "store": S.storeN, "turned": snappedf(_turn(ax0, _axis(S)), 0.1)}))
		if S.game.ko != null:
			break
		if _arg("tiers", "2,3,4") == "none":
			continue
		var fight: NetSnapshot = NetSnapshot.take(S)
		var why: String = _still(S)
		if why.begins_with("no:"):
			print("SKIP planet %d at %s s: %s" % [planet, at, why])
		else:
			var still: NetSnapshot = NetSnapshot.take(S)
			for side in _arg("sides", "on,back").split(","):
				for t in _arg("tiers", "2,3,4").split(","):
					for arm in _arg("arms", "game").split(","):
						NetSnapshot.restore(S, still)
						_arm(arm == "try")
						var r: Dictionary = _throw(S, side, int(t))
						_arm(false)
						r.merge({"planet": planet, "at": float(at), "side": side, "tier": int(t), "arm": arm, "how0": why})
						print("L " + JSON.stringify(r))
		NetSnapshot.restore(S, fight)
	SimCore.dispose(S)


func _arm(on: bool) -> void:
	for t in tries:
		t[0].set(t[1], type_convert(t[2], typeof(t[3])) if on else t[3])


## Both computers let go and everything comes to rest; a rival who hangs in the air after 5 seconds is set down where they are.
func _still(S: SimState) -> String:
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
	var D = S.fighters[1]
	for k in range(900):
		_step(S)
		_clear(S)
		var rest: bool = DirBrawl.exOf(S) == null and (S.swing == null or not S.swing.active)
		for f in S.fighters:
			rest = rest and f.state == "free" and f.embedT <= 0 and not f.hidden and f.stunTicks <= 0
		if not rest:
			continue
		if WorldTerrain.seaAt(S, D.x) or WorldWater.surfaceAt(S, D.x) > WorldTerrain.groundY(S, D.x) + 1.0:
			return "no: the rival is over water"
		if _up(S, D) <= 0.05:
			return "came down"
		if k >= 300:
			D.y = WorldTerrain.groundY(S, D.x, D.z)
			return "set down"
	return "no: never at rest (%s, %s)" % [S.fighters[0].state, D.state]


## The crater (or merged bowl) nearest to a planet point among the first n records, in its own radii: [u, its radius bh, its depth bh, u within a lip zone of ANY crater (0.5 to 1.3)].
func _near(S: SimState, n: int, qx: float, qy: float, qz: float) -> Array:
	var best: Array = [99.0, 0.0, 0.0, false]
	for k in range(n):
		var o: int = k * WorldStore.STRIDE
		var kd: int = int(S.store[o])
		if kd != WorldStore.KIND_CRATER and kd != WorldStore.KIND_MERGE:
			continue
		var dx: float = S.store[o + 1] - qx
		var dy: float = S.store[o + 2] - qy
		var dz: float = S.store[o + 3] - qz
		var u: float = 2.0 * asin(minf(1.0, sqrt(dx * dx + dy * dy + dz * dz) * 0.5)) * SimField.R / maxf(1.0, S.store[o + 4])
		if u > 0.5 and u < 1.3:
			best[3] = true
		if u < best[0]:
			best[0] = u
			best[1] = S.store[o + 4] / BH
			best[2] = S.store[o + 5] / BH
	return best


func _throw(S: SimState, side: String, tier: int) -> Dictionary:
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ki = 100.0
		f.hp = 100000.0
	A.tier = tier
	A.power = 50.0
	var on: float = 1.0 if SimWrap.sdx(A.x, D.x) >= 0.0 else -1.0
	var d: float = on if side == "on" else -on
	A.x = SimWrap.wrap(D.x - d * 58.0)
	A.z = D.z
	A.y = WorldTerrain.groundY(S, A.x, A.z)
	A.vx = 0.0
	A.vy = 0.0
	for _k in range(10):
		_step(S)
		_clear(S)
	var r: Dictionary = {"fam": "", "how": "", "v": 0.0, "len": 0.0, "high": 0.0, "lands": 0.0, "u0": 0.0, "cross": false, "bowl": false, "deepest": 0.0, "widest": 0.0, "leaves": [], "ghost": 0, "missed": 0, "ticks": 0, "slope2": 0.0, "slope20": 0.0, "trench": 0.0, "turn": 0.0, "dtier": int(D.tier), "wet": 0}
	var dir: int = SimStrikeRead.RIGHT if d > 0.0 else SimStrikeRead.LEFT
	var held: int = 0
	var top: int = 0
	var gone := false
	for _k in range(420):
		var w = null
		if not gone and (top >= 6 or held >= 300):
			w = _word(dir, false, true, false, int(DirStick._reader().level_at(held)))
			gone = true
		elif not gone:
			w = _word(dir, held == 0, false, true, int(DirStick._reader().level_at(held)))
			held += 1
		A.ki = 100.0
		_step(S, w)
		if not gone and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 and DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT):
			top += 1
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "stick_full_send":
				r.fam = String(e.source)
		_clear(S)
		if D.state == "launched":
			break
	if D.state != "launched":
		r.how = "NOT SENT"
		return r
	for b in [["slope2", 2.0], ["slope20", 20.0]]:
		r[b[0]] = snappedf(rad_to_deg(atan((WorldTerrain.groundY(S, SimWrap.wrap(D.x + d * b[1] * BH)) - WorldTerrain.groundY(S, D.x)) / (b[1] * BH))), 0.1)
	var n0: int = S.storeN
	SimField.pointIn(S.frame, D.x)
	r.u0 = snappedf(_near(S, n0, SimField.ox, SimField.oy, SimField.oz)[0], 0.01)
	var tx: float = NAN
	var ax: Array = _axis(S)
	var last: Array = [99.0, 0.0, 0.0, false]
	for k in range(900):
		var v0: float = D.slide
		var rule: bool = WorldContact._nearRim(S, D.x)
		_step(S)
		var a2: Array = _axis(S)
		r.turn += _turn(ax, a2)
		ax = a2
		for e in S.out.fx:
			if e.get("actor") == null or int(e.actor) != 1:
				continue
			if String(e.type) == "journey_end":
				r.how = String(e.kind)
				r.v = snappedf(v0, 1.0)
			elif String(e.type) == "left_ground":   # why, how far along, how far from the nearest crater, and whether the lip rule held there
				r.leaves.append({"why": String(e.cause), "at": 0.0 if is_nan(tx) else snappedf(absf(SimWrap.sdx(tx, e.x)) / BH, 0.1), "u": snappedf(last[0], 0.01), "lip": last[3], "rule": rule, "slope": snappedf(rad_to_deg(atan(float(e.slope))), 0.1), "high": 0.0})
		_clear(S)
		if D.state != "launched":
			break
		if WorldTerrain.seaAt(S, D.x) or WorldWater.surfaceAt(S, D.x) > WorldTerrain.groundY(S, D.x) + 1.0:
			r.wet += 1
		if D.slide > 0.0:
			if is_nan(tx):
				tx = D.x
				r.lands = snappedf(D.slide, 1.0)
			SimField.pointIn(S.frame, D.x)
			last = _near(S, n0, SimField.ox, SimField.oy, SimField.oz)
			r.ticks += 1
			var rl: bool = WorldContact._nearRim(S, D.x)
			r.ghost += 1 if rl and not last[3] else 0
			r.missed += 1 if last[3] and not rl else 0
			if last[0] < 1.3:
				r.cross = true
				r.bowl = r.bowl or last[0] < 1.0
				if last[2] > r.deepest:
					r.deepest = snappedf(last[2], 0.01)
					r.widest = snappedf(last[1], 0.1)
		else:
			var h: float = snappedf(_up(S, D), 0.01)
			r.high = maxf(r.high, h if not is_nan(tx) else 0.0)
			if not r.leaves.is_empty():
				r.leaves[-1].high = maxf(r.leaves[-1].high, h)
	r.len = 0.0 if is_nan(tx) else snappedf(absf(SimWrap.sdx(tx, D.x)) / BH, 0.1)
	r.turn = snappedf(r.turn, 0.1)
	for k in range(n0, S.storeN):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_TRENCH and S.store[o + 8] > SimConst.COL + 0.5:
			r.trench += Vector3(S.store[o + 1] - S.store[o + 4], S.store[o + 2] - S.store[o + 5], S.store[o + 3] - S.store[o + 6]).length() * SimField.R / BH
	r.trench = snappedf(r.trench, 0.1)
	return r
