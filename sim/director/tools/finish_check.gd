extends SceneTree
## Pile-On's finish goes where it's aimed (Game Design, docs/design/rulings-2026-12-20.md section 2a; sim/director/finish.gd). First that no
## match is ever left waiting for a finished body; then the same finisher on the same body from the same saved moment, five ways with each stick;
## then the rest of section 2a's rules, each on staged moments. The counts in whole matches are finish_count.gd's.
##   godot --headless --path . --script res://sim/director/tools/finish_check.gd [-- --only=waits,ways,...]
## Ends on the verdict line.

const BH: float = 75.0
const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}
const TICKS: Array = [0, 14, 32, 54]   # a hold's live ticks for a tap and levels 1 to 3

var failed: int = 0
var _base: Dictionary = {}   # two seats or one -> [the match, its snapshot]
var _zAt: float = 0.0   # the depth the scene's body hangs at (a roof's row)
var only: Array = []
var _walls: bool = false   # the scenes stand in a match where bodies meet buildings, the front row included


func _init() -> void:
	WorldPin.oldOpening()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	DirFinish.force = 1
	DirHorde.setChargeForce(1)
	DirBeamMove.setStrikeForce(1)
	DirInterrupt.data().target.enabled = true   # the kept target, as Orb plays it
	for r in [["waits", _waits], ["ways", _ways], ["edges", _edges], ["target", _target], ["goes", _goes], ["pick", _pickRow], ["low", _lowRow], ["paid", _paid], ["again", _again], ["holes", _holes], ["break", _breakRow], ["shot", _shotRow], ["twice", _twice], ["leaves", _leaves], ["waited", _waitedRow], ["fresh", _fresh], ["house", _house]]:
		if only.is_empty() or only.has(r[0]):
			print("-- " + r[0])
			(r[1] as Callable).call()
	DirFinish.force = -1
	DirHorde.setChargeForce(-1)
	DirBeamMove.setStrikeForce(-1)
	print("FINISH: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _ok(good: bool, what: String) -> void:
	print(("ok    " if good else "FAIL  ") + what)
	if not good:
		failed += 1


# --------------------------------------------------------------------------------------------------------------------------- staging

## A match with nobody but seat 0 and one broken body `h` body heights over the ground at `x`, `gap` body heights ahead on the side `face`.
func _scene(x: float, h: float, face: float = 1.0, tier: float = 1.0, two: bool = false, seed_: int = 21, gap: float = 1.2) -> SimState:
	var bk: String = "%s %s" % [two, _walls]
	if not _base.has(bk):   # one match for each number of seats, played 40 ticks once; every scene starts from its snapshot
		var B := SimCore.createSim()
		SimCore.newMatch(B, 21, {"p1": false, "p2": not two}, PLAYS.duplicate(true).merged({"meet": true, "walls": true} if _walls else {}, true))
		for _t in range(40):
			SimCore.step(B, [SimIntent.new(), SimIntent.new() if two else null, null, null, null])
		_base[bk] = [B, NetSnapshot.take(B)]
	var S: SimState = _base[bk][0]
	NetSnapshot.restore(S, _base[bk][1])
	S.game.seed = seed_
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 1   # the wave's last body
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 1000000
	var A = S.fighters[0]
	for n in range(SimHorde.places):
		var k: int = SimHorde.seats + n
		if n == 0:
			SimHorde.fresh(S, k, String(SimHorde.packCfg(1).fighter), x, 0.0)
			S.fighters[k].out = false
			SimHorde.clearBody(S.fighters[k].hd)
			S.fighters[k].hd.kind = 1
			S.fighters[k].hd.worth = 1.0
			S.horde.mark[k] = 0
		elif not S.fighters[k].out:
			DirHorde._away(S, k, "check")
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[k].hd.t = S.tick + 1000000   # no place refills
	if not two:
		S.fighters[1].x = SimWrap.wrap(x + 60000.0)
	var M = S.fighters[SimHorde.seats]
	M.x = x
	M.z = _zAt
	M.y = SimJuggle._surface(S, x, 1.0e6, _zAt) + h * BH
	M.hd.phase = 5
	A.x = SimWrap.wrap(x - face * gap * BH)
	A.y = maxf(M.y, SimFighter.floorFor(S, A, A.x, 0.0))
	A.face = face
	A.state = "free"
	A.rush = null
	A.vx = 0.0
	A.vy = 0.0
	A.tier = tier
	A.power = 50.0
	A.ki = 100.0
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	DirHorde._break(S, A, M, 1, 0)
	_drain(S)
	_pin(S, _body(S), x, h)
	return S


func _drain(S: SimState) -> Array:
	var ev: Array = S.out.fx.duplicate()
	S.out.fx.clear()
	S.out.feed.clear()
	return ev


func _body(S: SimState) -> int:
	for k in range(SimHorde.seats, S.fighters.size()):
		if not S.fighters[k].out and (DirHorde.broken(S.fighters[k]) or DirFinish.sent(S.fighters[k])):
			return k
	return -1


## The broken body hangs at its spot, fresh: h over what's under it (0: it lies there, its ground window open).
func _pin(S: SimState, k: int, x: float, h: float) -> void:
	var M = S.fighters[k]
	M.x = x
	M.z = _zAt
	M.y = SimJuggle._surface(S, x, 1.0e6, _zAt) + h * BH
	var rose: int = DirHorde._tg(M, DirHorde.T_JR)
	SimJuggle.send(S, M, 0.0, 1.0)
	M.vx = 0.0
	M.vy = 0.0
	DirHorde._ts(M, DirHorde.T_JS, S.tick + 1)
	DirHorde._ts(M, DirHorde.T_J0, S.tick + 1)
	DirHorde._ts(M, DirHorde.T_JR, rose)
	DirHorde._ts(M, DirHorde.T_JOK, 1)
	if h <= 0.0:
		M.jug.phase = SimJuggle.GROUND
		DirHorde._ts(M, DirHorde.T_JW, 1)
		DirHorde._ts(M, DirHorde.T_JGB, 0)
		DirHorde._ts(M, DirHorde.T_JG, S.tick + 31)


## One finisher by seat 0 at the scene's broken body, which hangs at (x, h) until the blow lands. how: "B" or "S" (the right stick); lvl 0 to 3; (sx,
## sy): the left stick for B, X and Y, held from the press; for the right stick the way it points at the let-go (dir its locked direction, 0: its
## quadrant). Then the match runs on until the body is down, `most` ticks at most.
func _blow(S: SimState, x: float, h: float, how: String, lvl: int, sx: float, sy: float, most: int = 420, dir: int = 0, each: Callable = Callable()) -> Dictionary:
	var A = S.fighters[0]
	var r: Dictionary = {"said": "", "src": "", "way": "", "by": "", "low": false, "vx": 0.0, "vy": 0.0, "blow": -1, "down": -1, "piece": "", "share": -1.0, "state": "", "up0": S.horde.up, "felled0": S.horde.felled, "slam": false, "again": 0, "jug": 0, "land": -1, "x0": 0.0, "x1": 0.0, "g0": 0.0, "k": -1}
	var hold: int = int(TICKS[lvl]) if how in ["B", "S"] else 0
	var sec: int = SimStrikeRead.sector(sx, sy)
	var body = S.fighters[_body(S)] if _body(S) >= 0 else null
	for t in range(hold + 90 + most):
		var i := SimIntent.new()
		if r.blow < 0:
			A.ki = 100.0
			match how:
				"B":
					i.sig = t == 0
					i.sigHeld = t < hold
				"X":
					i.light = t == 0
				"Y":
					i.heavy = t == 0
				"S":
					i.rsStart = t == 0
					i.rsHeld = t < hold
					i.rsRelease = t == hold
					i.rsDir = dir if dir > 0 else SimStrikeRead.quadrant(sx, sy)
					i.rsAim = sec if t <= hold else 0
					i.rsLevel = lvl
			if how != "S":
				i.mx = sx
				i.my = sy
				if t == hold + 1:
					i.mx = 0.0   # let go after the throw: it was read as the blow was thrown
					i.my = 0.0
			if body != null and t <= hold + 60 and DirHorde.broken(body):
				_pin(S, S.fighters.find(body), x, h)
				A.x = SimWrap.wrap(x - A.face * 1.2 * BH) if A.hd.at == 0 else A.x
				A.y = maxf(body.y, SimFighter.floorFor(S, A, A.x, 0.0)) if A.hd.at == 0 else A.y
				A.vx = 0.0
				A.vy = 0.0
		A.hp = A.maxhp
		var at: int = S.tick
		SimCore.step(S, [i, SimIntent.new() if S.fighters[1].ai == null else null, null, null, null])
		if each.is_valid():
			each.call(S, body, r)
		for e in _drain(S):
			if e.type == "launch" and body != null and int(e.actor) == S.fighters.find(body) and r.blow >= 0 and r.way == "":
				pass
			if e.type != "cue":
				continue
			match String(e.kind):
				"horde_blow":
					if String(e.text) == "start" and int(e.actor) == 0 and r.blow < 0:
						r.said = String(e.cause)
						r.src = String(e.source)
						r.piece = DirHorde.pressPiece(S, A)
						r.k = DirHorde._tg(A, DirHorde.T_JB) - 1
				"horde_finish":
					r.way = String(e.text)
					r.by = String(e.source)
					r.low = String(e.cause) == "low"
					r.blow = at
					if body != null:
						r.vx = body.vx
						r.vy = body.vy
						r.x0 = body.x
						r.y0 = body.y
						r.g0 = SimJuggle._surface(S, body.x, body.y, body.z)
				"juggle_slam":
					r.way = "spike"
					r.blow = at
				"horde_juggle", "horde_bounce":
					if String(e.text) != "land":
						r.jug += 1
						if r.blow < 0:
							return r
				"horde_fall":
					if String(e.text) == "down" and r.blow >= 0:
						r.down = at
						r.x1 = float(r.get("lx", 0.0))
		if body != null and not body.out:
			r.lx = body.x
			r.ly = body.y
			r.state = body.state
			if r.blow >= 0 and r.land < 0 and body.y <= SimJuggle._surface(S, body.x, body.y, body.z) + 1.0 and at > r.blow:
				r.land = at
		if r.down >= 0 or (t > hold + 90 and r.blow < 0):
			break
	r.up1 = S.horde.up
	r.felled1 = S.horde.felled
	r.rest = S.horde.rest
	r.over = S.horde.over
	return r


## Level soil: the middle of the flattest dry 40 bh with no building and no water near, off the planet's own ground.
var _soil: float = -1.0
func _soilX(S: SimState) -> float:
	if _soil >= 0.0:
		return _soil
	var best: float = INF
	var x: float = 0.0
	while x < SimConst.W:
		var lo: float = INF
		var hi: float = -INF
		var bad: bool = WorldBiomes.biomeAt(x) == "ocean"
		for j in range(-20, 21):
			var at: float = SimWrap.wrap(x + float(j) * BH)
			var g: float = WorldTerrain.groundY(S, at)
			lo = minf(lo, g)
			hi = maxf(hi, g)
			if WorldWater.surfaceAt(S, at) > g:
				bad = true
				break
		if not bad and hi - lo < best and WorldStructures.near(S, x, 30.0 * BH).is_empty():
			best = hi - lo
			_soil = x
		x += 5.0 * BH
	print("      level soil at %.0f, %s, %.0f units from its lowest to its highest over 40 bh" % [_soil, WorldBiomes.biomeAt(_soil), best])
	return _soil


func _seaX(S: SimState) -> float:
	var x: float = 0.0
	while x < SimConst.W:
		var ok_: bool = true
		for j in range(-8, 9, 4):
			var at: float = SimWrap.wrap(x + float(j) * BH)
			if WorldWater.surfaceAt(S, at) < WorldTerrain.groundY(S, at) + 1.0 * BH:
				ok_ = false
				break
		if ok_:
			return x
		x += 10.0 * BH
	return -1.0


var _roofZ: float = 0.0
func _roofX(S: SimState) -> float:
	var best: float = -1.0
	var top: float = 0.0
	for b in S.buildings:
		if b.alive and b.w > 2.0 * BH and WorldStructures.curH(b) > top and WorldStructures.curH(b) < 40.0 * BH and String(WorldStructures.standingAt(S, b.x, 1.0e6, b.z).kind) != "ground":
			top = WorldStructures.curH(b)
			best = b.x
			_roofZ = b.z
	return best


# ----------------------------------------------------------------------------------------------------------------------------- the rows

## The last body of a wave, finished: counted once, the wave cleared, by downTicks after the blow at the latest, wherever it was and went.
func _waits() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var sea: float = _seaX(S0)
	var roof: float = _roofX(S0)
	var cases: Array = [
		["level 3 up, 3 bh over soil", soil, 3.0, "B", 3, 0.0, 1.0, 4.0], ["level 3 up from 30 bh", soil, 30.0, "B", 3, 0.0, 1.0, 4.0],
		["level 3 up from 280 bh, near the ceiling", soil, 280.0, "B", 3, 0.0, 1.0, 4.0], ["level 3 up and away from 60 bh", soil, 60.0, "B", 3, 1.0, 1.0, 4.0],
		["level 3 across from 90 bh, far off the picture's side", soil, 90.0, "S", 3, 1.0, 0.0, 4.0], ["a tap across from 280 bh", soil, 280.0, "S", 2, 1.0, 0.0, 1.0],
		["level 3 across into the sea", sea, 3.0, "S", 3, 1.0, 0.0, 4.0], ["a tap up over the sea", sea, 2.0, "B", 0, 0.0, 1.0, 1.0], ["down and away into the sea", sea, 5.0, "B", 0, 1.0, -1.0, 1.0], ["the spike into the sea", sea, 5.0, "B", 0, 0.0, -1.0, 1.0],
		["up, coming down on a roof", roof, 3.0, "B", 0, 0.0, 1.0, 1.0], ["down and away on a roof", roof, 3.0, "B", 3, 1.0, -1.0, 2.0], ["the spike on a roof", roof, 6.0, "B", 0, 0.0, -1.0, 1.0], ["toward, lying on a roof", roof, 0.0, "B", 0, 1.0, 0.0, 1.0],
		["toward, lying on soil", soil, 0.0, "B", 3, 1.0, 0.0, 4.0]]
	var most: int = int(DirFinish.cfg().downTicks)
	for c in cases:
		if float(c[1]) < 0.0:
			_ok(false, "no place on this planet for: %s" % c[0])
			continue
		_zAt = _roofZ if String(c[0]).contains("roof") else 0.0
		var S := _scene(float(c[1]), float(c[2]), 1.0, float(c[7]))
		var r: Dictionary = _blow(S, float(c[1]), float(c[2]), String(c[3]), int(c[4]), float(c[5]), float(c[6]))
		var took: int = int(r.down) - int(r.blow)
		_ok(r.blow >= 0 and r.down >= 0 and took <= most + (0 if r.way != "spike" else 200) and int(r.up1) == 0 and int(r.felled1) == int(r.felled0) + 1 and (int(r.rest) > 0 or int(r.over) != 0),
			"%s: %s, down %d ticks after the blow (%s then), counted once (%d), the wave goes on (rest %d)" % [c[0], r.way, took, r.state, int(r.felled1) - int(r.felled0), int(r.rest)])
	_zAt = 0.0
	DirFinish.stuckForTests = true
	var Q := _scene(soil, 280.0, 1.0, 4.0)
	var q: Dictionary = _blow(Q, soil, 280.0, "B", 3, 0.0, 1.0, most + 60)
	DirFinish.stuckForTests = false
	_ok(int(q.blow) >= 0 and int(q.down) < 0 and int(q.up1) == 1, "negative control: without the clock the same send from 280 bh still holds the wave %d ticks after the blow" % (most + 60))


const LEFT5: Array = [["up", 0.0, 1.0], ["upAway", 1.0, 1.0], ["toward", 1.0, 0.0], ["downAway", 1.0, -1.0], ["spike", 0.0, -1.0]]


## The same finisher from the same saved moment, the stick five ways: each goes where it points, on the same body, and the press said so.
func _ways() -> void:
	var tally: Dictionary = {}
	var bad: Array = []
	var lies: int = 0
	var other: int = 0
	var runs: int = 0
	var angles: Dictionary = {}
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	for m in range(20):
		var face: float = 1.0 if m % 2 == 0 else -1.0
		var tier: float = float(1 + m % 4)
		var h: float = [1.5, 2.5, 4.0, 6.5, 9.0][m % 5]
		var x: float = SimWrap.wrap(soil + float(m) * 1700.0) if m % 3 == 2 else soil
		var S := _scene(x, h, face, tier, false, 21 + m)
		var snap := NetSnapshot.take(S)
		for how in [["B", [0, 1, 2, 3][m % 4]], ["S", 2]]:
			for w in LEFT5:
				NetSnapshot.restore(S, snap)
				var r: Dictionary = _blow(S, x, h, String(how[0]), int(how[1]), float(w[1]) * face, float(w[2]), 0)
				runs += 1
				var want: Array = [w[0]]
				if w[0] == "toward":
					want = ["across", "into"] if how[0] == "S" else ["across", "downAway", "into"]
				elif w[0] == "downAway":
					want = ["downAway", "into"]
				var key: String = "%s %s" % ["left" if how[0] == "B" else "right", w[0]]
				if not tally.has(key):
					tally[key] = {}
				tally[key][r.way] = int(tally[key].get(r.way, 0)) + 1
				if not want.has(r.way):
					bad.append("%s at %d: %s" % [key, m, r.way])
				if r.said != r.way:
					lies += 1
				if int(r.k) < 0:
					other += 1
				if r.way != "spike" and r.way != "":
					var a: float = rad_to_deg(atan2(float(r.vy) + 1000.0 / 60.0, float(r.vx) * face / WorldSlide.launchTravel(1.0, 0.0)))
					var kk: String = r.way
					if not angles.has(kk):
						angles[kk] = [999.0, -999.0]
					angles[kk] = [minf(angles[kk][0], a), maxf(angles[kk][1], a)]
				if float(r.vx) * face < 0.0:
					bad.append("%s at %d goes back" % [key, m])
	for key in tally:
		print("      %s: %s" % [key, str(tally[key])])
	print("      each way's line as it leaves, degrees above level (the factor along the ground taken as whole): %s" % str(angles))
	_ok(bad.is_empty() and runs == 200, "%d finishers from 20 saved moments, both sticks five ways each: %d went another way %s" % [runs, bad.size(), str(bad.slice(0, 6))])
	_ok(lies == 0, "the way the press said and the way the body went: %d differ" % lies)
	_ok(other == 0, "on the body being juggled, every time: %d elsewhere" % other)
	# after a rising blow
	var S2 := _scene(soil, 3.0)
	DirHorde._ts(S2.fighters[_body(S2)], DirHorde.T_JR, 1)
	var r2: Dictionary = _blow(S2, soil, 3.0, "B", 0, 0.0, 1.0, 0)
	_ok(r2.way == "upAway", "straight up after a rising blow goes up and away (%s)" % r2.way)
	# with the switch off the same five are one spike
	DirFinish.force = 0
	var ways: Dictionary = {}
	for w in LEFT5:
		var S3 := _scene(soil, 3.0)
		var r3: Dictionary = _blow(S3, soil, 3.0, "B", 0, float(w[1]), float(w[2]), 0)
		ways[r3.way] = int(ways.get(r3.way, 0)) + 1
	DirFinish.force = 1
	_ok(ways.size() == 1 and ways.has("spike"), "negative control: with the switch off the same five sticks give %s" % str(ways))


## Straight at 10 degrees off, a diagonal at 45: both sticks, both sides. And with beamAim off, the right stick's four.
func _edges() -> void:
	var bad: Array = []
	var n: int = 0
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	for face in [1.0, -1.0]:
		var S := _scene(soil, 3.0, face)
		var A = S.fighters[0]
		var M = S.fighters[_body(S)]
		for deg in range(-90, 91, 1):
			var a: float = deg_to_rad(float(deg))
			var want: int = DirFinish.ACROSS if absi(deg) <= 28 else (0 if absi(deg) < 62 else (DirFinish.UP if deg > 0 else DirFinish.SPIKE))
			if want == 0:
				want = DirFinish.UP_AWAY if deg > 0 else DirFinish.DOWN_AWAY
			if absi(absi(deg) - 28) <= 1 or absi(absi(deg) - 62) <= 1:
				continue   # (the edge itself)
			A.heldMx = cos(a) * face
			A.heldMy = sin(a)
			n += 1
			if DirFinish.ask(S, A, M, 0) != want:
				bad.append("left %d" % deg)
		for sec in range(32):
			var th: float = float(sec) * TAU / 32.0
			var x: float = cos(th) * face
			var y: float = sin(th)
			var inp := SimIntent.new()
			inp.rsRelease = true
			inp.rsAim = sec
			A.input = inp
			var d: float = rad_to_deg(atan2(y, x))
			var w2: int
			if x < -1.0e-6:
				w2 = (DirFinish.UP if y > 0.0 else DirFinish.SPIKE) if absf(d) <= 135.01 else DirFinish.ASK_AWAY
			else:
				w2 = DirFinish.ACROSS if absf(d) <= 28.0 else ((DirFinish.UP if d > 0.0 else DirFinish.SPIKE) if absf(d) >= 62.0 else (DirFinish.UP_AWAY if d > 0.0 else DirFinish.DOWN_AWAY))
			n += 1
			if DirFinish.ask(S, A, M, SimStrikeRead.UP + 1) != w2:
				bad.append("right sector %d facing %.0f: %d for %d" % [sec, face, DirFinish.ask(S, A, M, SimStrikeRead.UP + 1), w2])
	_ok(bad.is_empty(), "%d stick angles, both sticks, both sides: straight within 28 degrees of up, down and toward, a diagonal between, 45 each way behind; %d wrong %s" % [n, bad.size(), str(bad.slice(0, 6))])


## A finish aimed anywhere but away keeps the body being juggled, with another enemy where the stick points.
func _target() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var kept: int = 0
	var n: int = 0
	var off: int = 0
	for on_ in [1, 0]:
		for w in LEFT5:
			var S := _scene(soil, 5.0, 1.0, 1.0, false, 21, 2.6)   # (past target.tradeBh, where the left stick picks a new target today)
			var k: int = _body(S)
			var o: int = SimHorde.seats + 1   # another enemy, 3 bh from the seat where the stick points
			SimHorde.fresh(S, o, String(SimHorde.packCfg(1).fighter), soil, 0.0)
			var f = S.fighters[o]
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = 1
			f.hd.worth = 99.0
			f.hd.phase = 5
			f.hd.t = S.tick + 100000
			var l: float = Vector2(float(w[1]), float(w[2])).length()
			f.x = SimWrap.wrap(S.fighters[0].x + float(w[1]) / l * 3.5 * BH)
			f.y = S.fighters[0].y + float(w[2]) / l * 3.5 * BH
			DirFinish.force = on_
			var i := SimIntent.new()
			i.sig = true
			i.sigHeld = false
			i.mx = float(w[1])
			i.my = float(w[2])
			for t in range(4):
				_pin(S, k, soil, 5.0)
				SimCore.step(S, [i, null, null, null, null])
				i = SimIntent.new()
				i.mx = float(w[1])
				i.my = float(w[2])
				if S.fighters[0].hd.at != 0:
					break
			var at: int = DirHorde._tg(S.fighters[0], DirHorde.T_JB) - 1
			if on_ == 1:
				n += 1
				kept += 1 if at == k else 0
			else:
				off += 1 if at == k else 0
	DirFinish.force = 1
	_ok(kept == n, "B aimed five ways with another enemy 3.5 bh off where the stick points: %d of %d at the body being juggled (with the switch off, %d)" % [kept, n, off])


## What doesn't end a juggle: X and Y, the right stick up, toward or away flicked or held to level 1; B on a lying body not aimed toward. What does.
func _goes() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var rows: Array = [["X", 0, 0.0, 1.0, 3.0, false], ["Y", 0, 1.0, 0.0, 3.0, false], ["S", 0, 0.0, 1.0, 3.0, false], ["S", 0, 1.0, 0.0, 3.0, false], ["S", 0, -1.0, 0.0, 3.0, false],
		["S", 1, 0.0, 1.0, 3.0, false], ["S", 1, 1.0, 0.0, 3.0, false], ["S", 1, -1.0, 0.0, 3.0, false], ["B", 0, 0.0, 1.0, 0.0, false], ["B", 0, 0.0, 0.0, 0.0, false], ["B", 0, 1.0, 1.0, 0.0, false],
		["S", 0, 0.0, -1.0, 3.0, true], ["S", 1, 0.0, -1.0, 3.0, true], ["S", 2, 0.0, 1.0, 3.0, true], ["S", 2, -1.0, 0.0, 3.0, true], ["B", 0, 0.0, 0.0, 3.0, true], ["B", 0, 1.0, 0.0, 0.0, true], ["S", 2, 1.0, 0.0, 0.0, true]]
	var bad: Array = []
	for w in rows:
		var S := _scene(soil, float(w[4]))
		var r: Dictionary = _blow(S, soil, float(w[4]), String(w[0]), int(w[1]), float(w[2]), float(w[3]), 0)
		var ended: bool = r.way != ""
		if ended != bool(w[5]) or (not ended and int(r.jug) != 1):
			bad.append("%s: %s, %d carried on" % [str(w), r.way, int(r.jug)])
	_ok(bad.is_empty(), "%d blows on a broken body: 11 that go on and 7 that finish, %d wrong %s" % [rows.size(), bad.size(), str(bad.slice(0, 4))])
	# past the cap anything finishes
	var c: Array = []
	for how in ["X", "Y", "S"]:
		var S2 := _scene(soil, 3.0)
		var M = S2.fighters[_body(S2)]
		DirHorde._ts(M, DirHorde.T_JH, int(DirHorde._jc().capBlows))
		var r2: Dictionary = _blow(S2, soil, 3.0, how, 0, 1.0 if how != "S" else 0.0, 0.0 if how != "S" else 1.0, 0)
		c.append([how, r2.way, SimDetMath.hypot(float(r2.vx), float(r2.vy) + 16.7)])
	_ok(c[0][1] in ["across", "downAway", "into"] and c[1][1] in ["across", "downAway", "into"] and c[2][1] == "up", "past the cap X and Y toward, and a flick up, finish: %s" % str(c))


## Plain B many times over, the stick at rest and toward: how often each way, the same way running, never straight down, never up toward.
func _pickRow() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	for fw in [false, true]:
		var S := _scene(soil, 3.0)
		var A = S.fighters[0]
		var M = S.fighters[_body(S)]
		var n: Dictionary = {}
		var last: int = 0
		var prev: int = 0
		var two_: int = 0
		var three: int = 0
		var N: int = 1500
		for q in range(N):
			S.tick += 97
			M.y = WorldTerrain.groundY(S, M.x) + [0.6, 1.6, 2.4, 3.2, 4.4, 5.0, 7.0][q % 7] * BH
			var p: Array = DirFinish._pick(S, A, M, 1, fw)
			var w: int = int(p[0])
			n[DirFinish.NAMES[w]] = int(n.get(DirFinish.NAMES[w], 0)) + 1
			if w == last:
				two_ += 1
				if w == prev:
					three += 1
			prev = last
			last = w
			DirFinish._remember(A, w)
		var top: float = 0.0
		for q in n:
			top = maxf(top, float(n[q]) / float(N))
		_ok(not n.has("spike") and (not fw or not n.has("up")) and three * 100 < 2 * N and (fw or top <= 0.4), "%d picks in open country, the stick %s: %s; twice running %.1f in 100, three times %.1f" % [N, "toward" if fw else "at rest", str(n), 100.0 * two_ / N, 100.0 * three / N])


## Toward on a low body: along the ground, at the row's speed, with World's share of the trench; and how far it slides.
func _lowRow() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var l: Dictionary = DirFinish.cfg().line.low
	var bad: Array = []
	var slides: Array = []
	for c in [[0.0, 0, 0.0], [0.0, 2, 0.0], [0.0, 3, 0.0], [0.5, 0, 0.0], [0.5, 2, 0.0], [0.5, 3, 0.0], [0.95, 0, 0.0], [0.95, 2, 0.0], [0.95, 3, 0.0], [0.5, 0, -1.0], [0.5, 2, -1.0]]:   # the last two: down and away
		var h: float = c[0]
		var lvl: int = c[1]
		var S := _scene(soil, h, 1.0, 2.0)
		var r: Dictionary = _blow(S, soil, h, "S" if lvl > 0 else "B", lvl, 1.0, float(c[2]))
		var rw: int = 1 if lvl == 0 else lvl
		slides.append(("down and away, " if float(c[2]) < 0.0 else "") + "%s bh L%d: %.1f bh, %d ticks" % [str(h), lvl, absf(SimWrap.sdx(float(r.x0), float(r.lx))) / BH, int(r.down) - int(r.blow)])
		if r.way != "across" or not r.low:
			bad.append("%s L%d: %s" % [str(h), lvl, r.way])
		var ground: Array = (DirRecipe.rec().pools[DirRecipe.poolKey(S.fighters[0])]["brawl.juggle.ground"] as Array).map(func(q): return String(q.id))
		if not ground.has(r.piece):
			bad.append("%s L%d plays %s" % [str(h), lvl, r.piece])
	_ok(bad.is_empty(), "toward on a body lying down or under 1 bh, three charges, and down and away on one 0.5 bh up: all along the ground with a ground strike %s" % str(bad))
	print("      where they stop: %s" % "; ".join(slides))
	var S4 := _scene(soil, 1.6)
	var r4: Dictionary = _blow(S4, soil, 1.6, "S", 2, 1.0, 0.0)
	_ok(r4.way == "across" and not r4.low, "at 1.6 bh the same press is plain across (%s, low %s)" % [r4.way, str(r4.low)])
	var A = null
	var S5 := _scene(soil, 0.5)
	A = S5.fighters[0]
	var M = S5.fighters[_body(S5)]
	var shares: Array = []
	for rw in range(4):
		var p: Dictionary = DirFinish.lowPlan(S5, M, 1.0, rw)
		shares.append([float(p.trenchShare), DirFinish.forceFor(S5, A, M, p, float(l.speed[rw]))])
		p = {}
	_ok(shares.map(func(q): return q[0]) == [0.5, 0.7, 0.85, 1.0], "the plan carries World's trench share by charge: %s" % str(shares))


## The energy: once, at the blow, the 2 extra with it, whichever way; nothing more when it's down. And the targets move on at the blow.
func _paid() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var e: Dictionary = SimHorde.data().energyOnFall
	var was: bool = bool(e.enabled)
	e.enabled = true
	var out: Array = []
	for w in LEFT5:
		var S := _scene(soil, 3.0)
		var got: Array = [0.0, 0.0, 0]
		var last: Array = [-1.0]
		var each := func(S2: SimState, body, r: Dictionary) -> void:
			var A = S2.fighters[0]
			if r.blow >= 0 or DirFinish.sent(body) or (body.jug != null and int(body.jug.phase) == SimJuggle.SLAM):
				if last[0] >= 0.0:
					var d: float = A.ki - float(last[0])
					if d > 0.5:
						got[0] += d
						got[2] += 1
				A.ki = 40.0
			last[0] = A.ki if r.blow >= 0 else -1.0
		var r: Dictionary = _blow(S, soil, 3.0, "B", 0, float(w[1]), float(w[2]), 420, 0, each)
		out.append([w[0], snappedf(float(got[0]), 0.1), int(got[2]), int(r.felled1) - int(r.felled0)])
	e.enabled = was
	print("      paid after the blow's own tick (the spike pays as it lands, the others at the blow): %s" % str(out))
	var direct: Array = []
	e.enabled = true
	for way in [DirFinish.UP, DirFinish.ACROSS, DirFinish.DOWN_AWAY]:
		var S2 := _scene(soil, 3.0)
		S2.fighters[0].ki = 40.0
		var k: int = _body(S2)
		DirFinish.go(S2, S2.fighters[0], S2.fighters[k], way, false, 0, 1, "B")
		var at: float = S2.fighters[0].ki
		var on_: int = DirHorde._tg(S2.fighters[0], DirHorde.T_ON)
		direct.append([DirFinish.NAMES[way], at - 40.0, on_ == 1 and int(S2.horde.mark[0]) == k])
	e.enabled = was
	var want: float = float(e.fodder) + float(e.slamBonus)
	_ok(direct.all(func(q): return absf(float(q[1]) - want) < 0.001 and not q[2]), "at the blow each pays %.0f and the target has moved on: %s" % [want, str(direct)])
	_ok(out.all(func(q): return int(q[3]) == 1 and int(q[2]) == (1 if q[0] == "spike" else 0)), "nothing more is paid later but the spike's, once, as it lands; each counted once")


## Nobody hits it again: a second seat's blow and a shot go by it.
func _again() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var S := _scene(soil, 3.0, 1.0, 1.0, true)
	var k: int = _body(S)
	var M = S.fighters[k]
	DirFinish.go(S, S.fighters[0], M, DirFinish.UP, false, 0, 1, "B")
	_drain(S)
	var hits: int = 0
	var phases: Dictionary = {}
	for t in range(150):
		var P = S.fighters[1]
		P.x = SimWrap.wrap(M.x - 0.8 * BH)
		P.y = M.y
		P.hp = P.maxhp
		S.horde.mark[1] = S.fighters.find(M)
		DirHorde._ts(P, DirHorde.T_ON, 1)
		var i := SimIntent.new()
		i.sig = t % 20 == 0
		i.light = t % 20 == 10
		SimCore.step(S, [SimIntent.new(), i, null, null, null])
		for e in _drain(S):
			if e.type == "damage" and int(e.actor) == S.fighters.find(M):
				hits += 1
			if e.type == "cue" and String(e.kind) in ["horde_juggle", "horde_slam", "horde_finish"]:
				phases[e.kind] = 1
		if M.out:
			break
	_ok(hits == 0 and phases.is_empty() and DirHorde._gone(M), "a finished body with a partner swinging beside it all the way: %d blows met it %s" % [hits, str(phases)])


## An up finish on level soil lands as a launched body and leaves a hole, at every charge and height, before its clock runs out.
func _holes() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var bad: Array = []
	for tier in [1.0, 4.0]:
		for lvl in [0, 2, 3]:
			for h in [2.0, 6.0, 10.0]:
				var S := _scene(soil, h, 1.0, tier)
				var g: PackedFloat64Array = []
				for j in range(-300, 301):
					g.append(WorldTerrain.groundY(S, SimWrap.wrap(soil + float(j) * 15.0)))
				var top: Array = [-1.0e9]
				var each := func(_S2: SimState, body, r: Dictionary) -> void:
					if r.blow >= 0 and not body.out:
						top[0] = maxf(top[0], body.y)
				var r: Dictionary = _blow(S, soil, h, "B", lvl, 0.0, 1.0, 420, 0, each)
				var deep: float = 0.0
				var lo: int = 9999
				var hi: int = -9999
				for j in range(-300, 301):
					var d: float = g[j + 300] - WorldTerrain.groundY(S, SimWrap.wrap(soil + float(j) * 15.0))
					deep = maxf(deep, d)
					if d > 6.0:
						lo = mini(lo, j)
						hi = maxi(hi, j)
				var took: int = int(r.down) - int(r.blow)
				print("      tier %d, %s, from %d bh: %.1f bh higher, down after %d ticks, a hole %.2f bh deep and %.1f across" % [int(tier), ["a tap", "", "level 2", "level 3"][lvl], int(h), (float(top[0]) - float(r.get("y0", 0.0))) / BH, took, deep / BH, maxf(0.0, float(hi - lo) * 15.0 / BH)])
				if deep < 6.0:
					bad.append("tier %d L%d %d bh" % [int(tier), lvl, int(h)])
	_ok(bad.is_empty(), "an up finish on level soil leaves a hole: %d of 18 don't %s" % [bad.size(), str(bad)])


## A heavy break's UPPERCUT in Pile-On goes at the up finish's own speed.
func _breakRow() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var v: Array = []
	for on_ in [1, 0]:
		DirFinish.force = on_
		var best: float = 0.0
		var seen: int = 0
		var chose: Dictionary = {}
		for sd in range(24):
			var S := _scene(soil, 0.3, 1.0, 4.0, false, 40 + sd)
			var A = S.fighters[0]
			var k: int = _body(S)
			var M = S.fighters[k]
			M.hd.phase = 5
			M.state = "free"
			S.horde.felled = sd
			S.dirS.lastLaunch = "SMASH ACROSS"   # (the planner's repeat penalty, so it looks further than its favourite)
			S.dirS.lastLaunch2 = "SMASH ACROSS"
			DirHorde._break(S, A, M, 3, 0, 3)
			for e in _drain(S):
				if e.type == "launch_plan":
					chose[e.chosen] = int(chose.get(e.chosen, 0)) + 1
				if e.type == "launch_plan" and String(e.chosen) == "UPPERCUT":
					seen += 1
					best = maxf(best, SimDetMath.hypot(M.vx, M.vy))
		v.append([seen, best])
		print("      breaks at tier 4, level 3, by the planner's choice: %s" % str(chose))
	DirFinish.force = 1
	_ok(int(v[0][0]) > 0 and float(v[0][1]) <= float(DirFinish.cfg().fullMaxUp) * 1.5 and float(v[1][1]) > float(v[0][1]), "a level 3 break at tier 4 that goes UPPERCUT: %d of 24, at most %.0f a second (with the switch off %d, %.0f)" % [int(v[0][0]), float(v[0][1]), int(v[1][0]), float(v[1][1])])


## A shot past the cap finishes too, by the game's pick; before it, it carries the juggle on.
func _shotRow() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var got: Array = []
	for capped in [false, true]:
		var S := _scene(soil, 3.0)
		var M = S.fighters[_body(S)]
		if capped:
			DirHorde._ts(M, DirHorde.T_JH, int(DirHorde._jc().capBlows))
		DirHorde._jugHit(S, S.fighters[0], M, 1, 0)
		var ev: Array = _drain(S).filter(func(e): return e.type == "cue" and String(e.kind) in ["horde_finish", "horde_juggle"])
		got.append("%s %s" % [String(ev[0].kind), String(ev[0].text)] if not ev.is_empty() else "")
	_ok(String(got[0]).begins_with("horde_juggle") and String(got[1]).begins_with("horde_finish") and not String(got[1]).ends_with("spike"), "a shot before the cap and past it: %s" % str(got))


## The same moment twice, and once from a snapshot taken in mid-flight: one hash.
func _twice() -> void:
	var h: Array = []
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	for run in range(2):
		var S := _scene(soil, 3.0, 1.0, 2.0)
		_blow(S, soil, 3.0, "B", 2, 1.0, 0.0, 200)
		h.append(str(SimHash.stateHash(S)))
	var S2 := _scene(soil, 3.0, 1.0, 2.0)
	var k: int = _body(S2)
	DirFinish.go(S2, S2.fighters[0], S2.fighters[k], DirFinish.UP, false, 0, 3, "B")
	for t in range(20):
		SimCore.step(S2, [SimIntent.new(), null, null, null, null])
	_drain(S2)
	var snap := NetSnapshot.take(S2)
	for t in range(200):
		SimCore.step(S2, [SimIntent.new(), null, null, null, null])
	var a: String = str(SimHash.stateHash(S2))
	var up: int = S2.horde.up
	NetSnapshot.restore(S2, snap)
	for t in range(200):
		SimCore.step(S2, [SimIntent.new(), null, null, null, null])
	_ok(h[0] == h[1] and a == str(SimHash.stateHash(S2)) and up == 0, "the same moment twice, and a finish played on from a snapshot in mid-flight: the same hash each")


## A right-stick strike made while the seat is stunned goes when it can act, the way the stick pointed as it was let go: let go in the stun it's a
## flick, which finishes past the cap; still held when the stun ends and let go at level 2, it finishes any body. With the aim not kept the same
## flicks go wrong. And from a snapshot taken in the stun, after the let-go, the same.
func _waitedRow() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var got: Dictionary = {}
	var bad: Array = []
	var differ: int = 0
	for how in ["let go in the stun", "held to level 2", "the aim not kept"]:
		got[how] = []
		for face in [1.0, -1.0]:
			for w in LEFT5:
				var sec: int = SimStrikeRead.sector(float(w[1]) * face, float(w[2]))
				var way: Array = []
				for again in ([false, true] if how == "let go in the stun" else [false]):
					var S := _scene(soil, 3.0, face)
					var A = S.fighters[0]
					var body = S.fighters[_body(S)]
					var last: int = 45 if how == "held to level 2" else 3   # the tick the stick is let go
					if last == 3:
						DirHorde._ts(body, DirHorde.T_JH, int(DirHorde._jc().capBlows))
					A.stunTicks = 10
					var said: String = ""
					for t in range(150):
						var i := SimIntent.new()
						i.rsStart = t == 1
						i.rsHeld = t >= 1 and t < last
						i.rsRelease = t == last
						if t >= 1 and t <= last:
							i.rsDir = SimStrikeRead.quadrant(float(w[1]) * face, float(w[2]))
							i.rsAim = sec
							i.rsLevel = 2 if t - 1 >= 32 else (1 if t - 1 >= 14 else 0)
						if DirHorde.broken(body):
							_pin(S, S.fighters.find(body), soil, 3.0)
							if A.hd.at == 0:
								A.x = SimWrap.wrap(soil - A.face * 1.2 * BH)
								A.y = body.y
							A.vx = 0.0
							A.vy = 0.0
						A.ki = 100.0
						if how == "the aim not kept" and t > last:
							DirHorde._ts(A, DirFinish.F_SAIM, 0)
						SimCore.step(S, [i, null, null, null, null])
						if again and t == last + 2:
							NetSnapshot.restore(S, NetSnapshot.take(S))
						for e in _drain(S):
							if e.type == "cue" and String(e.kind) == "horde_finish" and said == "":
								said = String(e.text)
							elif e.type == "cue" and String(e.kind) == "juggle_slam" and said == "":
								said = "spike"
						if said != "":
							break
					way.append(said)
				if way.size() == 2 and way[0] != way[1]:
					differ += 1
				(got[how] as Array).append(way[0])
				var want: Array = [w[0]] if w[0] != "toward" else ["across", "into"]
				if w[0] == "downAway":
					want.append("into")
				if not want.has(way[0]):
					bad.append([how, w[0], way[0]])
	for how in got:
		print("      up, up and away, across, down and away, down; both ways round; %s: %s" % [how, str(got[how])])
	var broke: int = bad.filter(func(q): return q[0] == "the aim not kept").size()
	bad = bad.filter(func(q): return q[0] != "the aim not kept")
	_ok(bad.is_empty() and differ == 0, "20 right-stick strikes made in a stun go where the stick pointed at the let-go; %d don't %s; from a snapshot in the stun %d of 10 differ" % [bad.size(), str(bad.slice(0, 5)), differ])
	_ok(broke > 0, "negative control: with the aim not kept %d of the 10 flicks go another way" % broke)


## One B with the stick at rest, 20 to 40 ticks after the break that launched the body, nothing having hit it since (the q-th of a row of them).
## `mem`: the player's last ways, read and written. The way it finished, "spike", or "" when the body was up again before the blow came.
func _freshOne(q: int, soil: float, mem: Array) -> Array:
	var face: float = 1.0 if q % 2 == 0 else -1.0
	var S := _scene(soil, 1.5 + 0.5 * float(q % 7), face, float(1 + q % 3), false, 300 + q)
	var A = S.fighters[0]
	var M = S.fighters[_body(S)]
	M.hd.phase = 5   # up again and broken here, by a blow of its own, with nothing pinned
	M.state = "free"
	DirHorde._break(S, A, M, 1 + q % 3, 0)
	DirHorde._ts(A, DirFinish.F_L1, mem[0])
	DirHorde._ts(A, DirFinish.F_L2, mem[1])
	_drain(S)
	var hitFirst: int = 0
	var wait: int = 20 + q % 21
	for t in range(wait + 80):
		var i := SimIntent.new()
		i.sig = t == wait
		i.sigHeld = t >= wait and t < wait + 2
		A.ki = 100.0
		if A.hd.at == 0:   # its striker keeps up with it, as the player does
			A.x = SimWrap.wrap(M.x - face * 1.2 * BH)
			A.y = maxf(M.y, SimFighter.floorFor(S, A, A.x, 0.0))
		SimCore.step(S, [i, null, null, null, null])
		for e in _drain(S):
			if e.type != "cue":
				continue
			if String(e.kind) == "horde_finish" or String(e.kind) == "juggle_slam":
				mem[0] = DirHorde._tg(A, DirFinish.F_L1)
				mem[1] = DirHorde._tg(A, DirFinish.F_L2)
				return [String(e.text) if String(e.kind) == "horde_finish" else "spike", hitFirst]
			hitFirst += 1 if String(e.kind) == "horde_juggle" else 0
	return ["", hitFirst]


## B with the stick at rest on a body its break has only just launched, half a second later, as people play it. The pick serves it like any other,
## never the spike, and one player's finishes don't run on one way. A body that's up again before the blow comes isn't finished: with the finish
## off, the slam misses the same ones.
func _fresh() -> void:
	var soil: float = _soilX(_scene(0.0, 3.0))
	var n: Dictionary = {}
	var none: Array = []
	var hitFirst: int = 0
	var mem: Array = [0, 0]
	var run: int = 0
	var most: int = 0
	var prev: String = ""
	for q in range(120):
		var r: Array = _freshOne(q, soil, mem)
		hitFirst += int(r[1])
		if r[0] == "":
			none.append(q)
			continue
		n[r[0]] = int(n.get(r[0], 0)) + 1
		run = run + 1 if r[0] == prev else 1
		prev = r[0]
		most = maxi(most, run)
	var was: int = DirFinish.force
	DirFinish.force = 0
	var slams: int = 0   # the slam as it is without the finish, on the bodies the finish missed
	for q in none:
		slams += 1 if _freshOne(q, soil, [0, 0])[0] != "" else 0
	var control: String = _freshOne(0, soil, [0, 0])[0]
	DirFinish.force = was
	_ok(none.size() <= 12 and slams == 0 and control == "spike" and hitFirst == 0 and not n.has("spike") and n.size() >= 3 and most <= 3, "120 Bs with the stick at rest, 20 to 40 ticks after the break and nothing hit in between: %s; the longest run of one way %d; %d bodies were up again first, and with the finish off the slam gets %d of those (and the first of the 120: %s)" % [str(n), most, none.size(), slams, control])


## A finish that meets a house (the walls on, and World's reach: brunt.json reachBH) is counted once, when the body stops, and the wave goes on:
## through a house of the front row, which a hard send breaks and a lighter one passes, and off a taller building stood on the line, which throws it back.
func _house() -> void:
	var was: float = float(WorldBrunt.cfg().reachBH)
	WorldBrunt.cfg()["reachBH"] = 3.0
	_walls = true
	var S0 := _scene(0.0, 3.0)
	for big in [false, true]:   # a front-row house where it stands, then a taller building stood on the line
		var at: float = -1.0
		var bi: int = _alongside(S0, big)
		if bi >= 0:
			at = SimWrap.wrap(WorldBrunt.nearEdge(S0.buildings[bi], 1.0, 0.0) - 1.8 * BH)
		else:
			_ok(false, "no %s with a clear run on this planet" % ("taller building" if big else "front-row house"))
			continue
		var bad: Array = []
		var met: int = 0
		var ended: int = 0
		for c in [["toward, lying, a tap", 0.0, "B", 0, 1.0, 0.0, 1.0], ["toward, lying, level 3", 0.0, "S", 3, 1.0, 0.0, 2.0], ["across from 2 bh, level 2", 2.0, "S", 2, 1.0, 0.0, 1.0], ["down and away from 2 bh, a tap", 2.0, "B", 0, 1.0, -1.0, 1.0], ["up and away from 1.5 bh, a tap", 1.5, "B", 0, 1.0, 1.0, 1.0]]:
			var S := _scene(at, float(c[1]), 1.0, float(c[6]))
			var z: float = S.buildings[bi].z
			if big:
				S.buildings[bi].z = 0.0
			var hits: Array = []
			var each := func(S2: SimState, _body2, r: Dictionary) -> void:
				for e in S2.out.fx:
					if e.type == "building_hit" and r.blow >= 0:
						hits.append([String(e.text), S2.tick - 1 - int(r.blow)])
			var r: Dictionary = _blow(S, at, float(c[1]), String(c[2]), int(c[3]), float(c[4]), float(c[5]), 420, 0, each)
			S.buildings[bi].z = z
			var took: int = int(r.down) - int(r.blow)
			print("      %s, %s: %s, %s, down after %d" % ["a taller building on the line" if big else "a front-row house", c[0], r.way, ", ".join(PackedStringArray(hits.map(func(h): return "%s at %d" % h))) if not hits.is_empty() else "met nothing", took])
			met += 1 if not hits.is_empty() else 0
			ended += 1 if not hits.is_empty() and String(hits[-1][0]) != "through" and took - int(hits[-1][1]) <= 2 else 0
			if r.blow < 0 or r.down < 0 or took > int(DirFinish.cfg().downTicks) or int(r.felled1) != int(r.felled0) + 1 or int(r.up1) != 0 or not (int(r.rest) > 0 or int(r.over) != 0):
				bad.append(c[0])
		_ok(bad.is_empty() and met >= 2, "five finishes sent at %s: %d met one, %d ended there; each was counted once, when it stopped, and the wave went on %s" % ["a taller building stood on the line" if big else "a front-row house", met, ended, str(bad)])
	WorldBrunt.cfg()["reachBH"] = was
	_walls = false


## The first building of its kind (a house whose front is within 3 bh behind the line, or a taller one anywhere) with 2.8 bh of clear, level ground before it.
func _alongside(S0: SimState, big: bool) -> int:
	for bi in range(S0.buildings.size()):
		var b = S0.buildings[bi]
		var back: float = -b.z - SimBox.halfZ(b)
		if not b.alive or (WorldBrunt.sizeClass(b) != 0) != big or WorldSettle.noTarget(b.landmark):
			continue
		if not big and (back <= float(WorldLanes.body()[2]) or back > 3.0 * BH):
			continue
		var edge: float = WorldBrunt.nearEdge(b, 1.0, 0.0)
		var x: float = SimWrap.wrap(edge - 2.8 * BH)
		if WorldTerrain.seaAt(S0, x) or absf(WorldTerrain.groundY(S0, x) - WorldTerrain.groundY(S0, edge)) > 0.6 * BH:
			continue
		if WorldStructures.along(S0, x, SimWrap.wrap(edge - 1.0), float(WorldLanes.body()[0])).any(func(j): return j != bi and absf(S0.buildings[j].z) - SimBox.halfZ(S0.buildings[j]) <= 3.0 * BH):
			continue
		return bi
	return -1


## The finisher leaves the match, or goes down, while the body flies: it's still counted.
func _leaves() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var res: Array = []
	for how in ["down", "gone"]:
		var S := _scene(soil, 3.0, 1.0, 1.0, true)
		var k: int = _body(S)
		var up0: int = S.horde.up
		DirFinish.go(S, S.fighters[0], S.fighters[k], DirFinish.UP, false, 0, 3, "B")
		if how == "down":
			S.fighters[0].hd.phase = 7
		else:
			S.fighters[0].out = true
		for t in range(240):
			SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
			_drain(S)
			if S.horde.up < up0:
				break
		res.append([how, up0 - S.horde.up])
	_ok(res.all(func(q): return int(q[1]) >= 1), "its striker down, or gone from the match, in mid-flight: still counted %s" % str(res))
