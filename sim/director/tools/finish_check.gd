extends SceneTree
## Pile-On's finish goes where it's aimed (Game Design, docs/design/rulings-2026-12-20.md section 2a; sim/director/finish.gd). First that no
## match is ever left waiting for a finished body; then the same finisher on the same body from the same saved moment, five ways with each stick;
## then the rest of section 2a's rules, each on staged moments. The counts in whole matches are finish_count.gd's.
##   godot --headless --path . --script res://sim/director/tools/finish_check.gd [-- --only=waits,ways,...]
## Ends on the verdict line.

const BH: float = 75.0
const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}
const TICKS: Array = [0, 14, 32, 54]   # a hold's live ticks for a tap and levels 1 to 3
const GROUND: Array = [7, 4, 5, 9]   # the big planets a slide's level row looks for its ground on, in this order
const LEVEL: float = 35.0   # units from lowest to highest: what that row's lengths were first held to

var failed: int = 0
var _base: Dictionary = {}   # the planet, two seats or one, and walls or none -> [the match, its snapshot]
var _planet: int = 0   # the scenes' planet: 0 is PLAYS' own, any other a big one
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
	# open soil for the rows: dry, no building within 30 bh, and level (or the levellest such ground). Without it every row would run at x = 0, so the check stops here.
	var flat: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(_scene(0.0, 3.0), 0.0)
	_ok(flat.ok, flat.why)
	if not flat.ok:
		print("FINISH: %d check(s) failed" % failed)
		quit(1)
		return
	_soil = float(flat.x)
	for r in [["waits", _waits], ["ways", _ways], ["away", _awayRow], ["up", _upRow], ["edges", _edges], ["target", _target], ["goes", _goes], ["pick", _pickRow], ["rest", _restRow], ["low", _lowRow], ["past", _pastRow], ["point", _pointRow], ["stick", _stickRow], ["even", _evenRow], ["lands", _landsRow], ["upagain", _upAgainRow], ["own", _ownRow], ["slide", _slideRow], ["paid", _paid], ["again", _again], ["holes", _holes], ["break", _breakRow], ["shot", _shotRow], ["twice", _twice], ["leaves", _leaves], ["quick", _quick], ["hold", _holdRow], ["kept", _keptRow], ["cut", _cutRow], ["nobody", _nobody], ["rewind", _rewind], ["high", _high], ["piece", _pieceRow], ["waited", _waitedRow], ["fresh", _fresh], ["house", _house], ["into", _intoRow]]:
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
	var bk: String = "%d %s %s" % [_planet, two, _walls]
	if not _base.has(bk):   # one match for each number of seats, played 40 ticks once; every scene starts from its snapshot
		var B := SimCore.createSim()
		SimCore.newMatch(B, 21, {"p1": false, "p2": not two}, PLAYS.duplicate(true).merged({"meet": true, "walls": true} if _walls else {}, true).merged({"planet": _planet, "planetSize": "big"} if _planet > 0 else {}, true))
		for _t in range(40):
			SimCore.step(B, [SimIntent.new(), SimIntent.new() if two else null, null, null, null])
		_base[bk] = [B, NetSnapshot.take(B)]
	var S: SimState = _base[bk][0]
	NetSnapshot.restore(S, _base[bk][1])
	_bind(S)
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


## This match's own statics (its size, its arena's length, its biomes), as its first tick takes them: a scene reads the ground before that, and the last one may have stood on another planet.
func _bind(S: SimState) -> void:
	SimConst.setPlanet(S.planetNC)
	SimConst.setArena(S.arenaCols)
	WorldBiomes.planetCols = S.planetCols
	WorldBiomes.fineCols = S.fineCols
	WorldClimate.curGen = S.planetGen
	WorldBiomes.worldId = S.worldId
	SimField.bindStep(S)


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
	var r: Dictionary = {"said": "", "src": "", "way": "", "by": "", "low": false, "vx": 0.0, "vy": 0.0, "blow": -1, "down": -1, "piece": "", "share": -1.0, "state": "", "up0": S.horde.up, "felled0": S.horde.felled, "slam": false, "again": 0, "jug": 0, "land": -1, "x0": 0.0, "x1": 0.0, "g0": 0.0, "k": -1, "stop": 0}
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
			if body != null and t <= hold + 60 and DirHorde.broken(body) and not DirFinish.held(body):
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
			if e.type == "launch" and body != null and int(e.actor) == S.fighters.find(body):   # it leaves: at the blow, or as the blow's hold ends
				r.vx = body.vx
				r.vy = body.vy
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
					r.side = float(e.face)
					r.blow = at
					r.stop = int(e.n)
					if body != null:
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
func _soilX(_S: SimState) -> float:
	return _soil   # found once, before the rows (_init)


## Where the rows stand whose bodies must fly and slide as they do in open country: level soil by find_ground's own rule, not in the mountains and with none ahead (to the right) within a
## mountainside's reach, because a finish sent at one is another finish. That is the other rows' own place when it is such soil, else the first on the big planets of GROUND, in their order.
## Leaves the scenes on that planet; _homeAgain takes them back. Where no planet has one: a FAIL that says so, and the rows stand where the others do.
var _open: Array = []   # [planet, x], looked for once
func _openX() -> float:
	if _open.is_empty():
		var F = load("res://sim/world/tools/find_ground.gd")
		var S := _scene(0.0, 3.0)
		if F.soilFits(S, _soil) == "" and WorldBiomes.biomeAt(_soil) != "mountains":
			_open = [0, _soil]
		for p in (GROUND if _open.is_empty() else []):
			_planet = p
			_base.clear()
			S = _scene(0.0, 3.0)
			for x in F._round(0.0, 5.0 * BH):
				if _noMountain(x) and F.soilFits(S, x) == "":
					_open = [p, x]
					break
			if not _open.is_empty():
				break
		_ok(not _open.is_empty(), "open country for the rows that need it, no mountains near: %s" % ("none on the big planets %s, so they stand where the others do" % str(GROUND) if _open.is_empty() else
			"planet %s, x %.0f (%s)" % ["as the others" if int(_open[0]) == 0 else str(_open[0]), _open[1], WorldBiomes.biomeAt(_open[1])]))
		if _open.is_empty():
			_open = [0, _soil]
	if _planet != int(_open[0]):
		_planet = int(_open[0])
		_base.clear()
	return float(_open[1])


func _noMountain(x: float) -> bool:
	var d: float = -30.0 * BH
	while d <= DirLaunch.MOUNTAIN_REACH * SimPower.distScale():
		if WorldBiomes.biomeAt(SimWrap.wrap(x + d)) == "mountains":
			return false
		d += 300.0
	return true


func _homeAgain() -> void:
	if _planet != 0:
		_planet = 0
		_base.clear()


## Where a body stands for the slide's level row: the first dry stretch on the big planets of GROUND, in their order, that rises no more than LEVEL from 2 bh behind it to `ahead` bh in front, going
## right, with no building within 3 bh of it. Leaves the scenes on that planet; _planet = 0 takes them back. INF, and a FAIL with each planet's levellest, where none of them has one.
func _levelX(ahead: float) -> float:
	var half: float = 0.5 * (ahead + 2.0) * BH
	var none: Array = []
	for p in GROUND:
		_planet = p
		var S := _scene(0.0, 3.0)
		var at: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(S, 0.0, half + 3.0 * BH, half, LEVEL)
		if S.planetNC > SimConst.PLANET_NC_MEDIUM and at.ok and float(at.span) <= LEVEL:
			var x: float = SimWrap.wrap(float(at.x) - half + 2.0 * BH)
			_ok(true, "%.0f bh of level ground ahead, %.0f units from lowest to highest (%.0f at most): planet %d, %d columns round, x %.0f" % [ahead, at.span, LEVEL, p, S.planetNC, x])
			return x
		none.append("planet %d, %d columns: %s" % [p, S.planetNC, at.why])
		_base.clear()   # (a big planet each: only the one in use is kept)
	_planet = 0
	_ok(false, "no %.0f bh of ground that rises %.0f units at most on any of the big planets %s, so the slide's level row isn't judged: %s" % [ahead, LEVEL, str(GROUND), "; ".join(none)])
	return INF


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
		_ok(r.blow >= 0 and r.down >= 0 and took <= most + r.stop + (0 if r.way != "spike" else 200) and int(r.up1) == 0 and int(r.felled1) == int(r.felled0) + 1 and (int(r.rest) > 0 or int(r.over) != 0),
			"%s: %s, down %d ticks after the blow, %d of them held (%s then), counted once (%d), the wave goes on (rest %d)" % [c[0], r.way, took, int(r.stop), r.state, int(r.felled1) - int(r.felled0), int(r.rest)])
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
					want = ["across", "into"] if how[0] == "S" or String(DirFinish.cfg().toward) == "across" else ["across", "downAway", "into"]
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
	var again: String = "up" if DirFinish.upAgain(S2, S2.fighters[0]) else "upAway"
	_ok(r2.way == again, "straight up after a rising blow goes %s (%s)" % ["straight up, with finish.upAgain" if again == "up" else "up and away", r2.way])
	# with the switch off the same five are one spike
	DirFinish.force = 0
	var ways: Dictionary = {}
	for w in LEFT5:
		var S3 := _scene(soil, 3.0)
		var r3: Dictionary = _blow(S3, soil, 3.0, "B", 0, float(w[1]), float(w[2]), 0)
		ways[r3.way] = int(ways.get(r3.way, 0)) + 1
	DirFinish.force = 1
	_ok(ways.size() == 1 and ways.has("spike"), "negative control: with the switch off the same five sticks give %s" % str(ways))


## Up and away is SEEN to leave at 45 degrees, which is what section 2a rules. The data asks for more: every launch stretches the way along the ground (WorldSlide.launchTravel), and the fall takes a little more.
## Which number that is was settled before any run (Game Design, 28 December): of 52, 53 and 54, those that keep every throw within 3 degrees of 45, then the one whose middle is nearest 45, the lower if two tie.
func _awayRow() -> void:
	var asks: Array = [float(DirFinish.cfg().riseDeg.upAway)]   # what the data asks for, then the numbers it was picked from; 45 is the control
	for a in [45.0, 52.0, 53.0, 54.0]:
		if not asks.has(a):
			asks.append(a)
	var tab: Array = _seenThrows("upAway", asks, [33.75, 45.0, 56.25])
	var mine: Dictionary = tab[0]
	var old: Dictionary = tab[asks.find(45.0)]
	if int(mine.baked) < AWAY.size():
		_ok(false, "up and away: nothing is judged, only %d of %d planets start from the place the game bakes. The others were refused: data/biomes/starts-baked.json is older than the ground's data (World's). As read from other places: %.1f to %.1f" % [mine.baked, AWAY.size(), mine.lo, mine.hi])
		return
	_ok(mine.fair and mine.bad.is_empty() and mine.lo >= 42.0 and mine.hi <= 48.0,
		"up and away is seen to leave at 45 degrees, within 3: %d of %d throws read, %d met something first, %.1f to %.1f; gone another way or not read: %s" % [mine.seen.size(), mine.n, mine.met, mine.lo, mine.hi, str(mine.bad.slice(0, 4))])
	_ok(old.fair and old.hi < 42.0, "negative control: asked for 45, not one of %d is seen within 3 degrees of it (the nearest %.1f)" % [old.seen.size(), old.hi])


## Straight up is SEEN to leave near straight up (section 2a: 78 to 84 since 28 December; 70 to 80 looked like 67 to 79, so a stick held straight up read as a miss): never under 75, never over 84.
func _upRow() -> void:
	var asks: Array = [DirFinish.cfg().riseDeg.up, [70.0, 80.0]]   # what the data asks for; what it was, for the control
	var tab: Array = _seenThrows("up", asks, [90.0, 80.0, 70.0])
	var mine: Dictionary = tab[0]
	var old: Dictionary = tab[1]
	if int(mine.baked) < AWAY.size():
		_ok(false, "straight up: nothing is judged, only %d of %d planets start from the place the game bakes. The others were refused: data/biomes/starts-baked.json is older than the ground's data (World's). As read from other places: %.1f to %.1f" % [mine.baked, AWAY.size(), mine.lo, mine.hi])
		return
	_ok(mine.fair and mine.bad.is_empty() and mine.lo >= 75.0 and mine.hi <= 84.5,
		"straight up is seen to leave at 75 to 84 degrees, always a little away: %d of %d throws read, %d met something first, %.1f to %.1f; gone another way or not read: %s" % [mine.seen.size(), mine.n, mine.met, mine.lo, mine.hi, str(mine.bad.slice(0, 4))])
	_ok(old.fair and old.lo < 72.0, "negative control: asked for 70 to 80, the furthest over is seen at %.1f" % old.lo)


const AWAY: Array = [2, 3, 6, 11]   # the planets of these two rows, which no number was picked on
const SEEN: int = 10   # ticks of flight they read a line over: a sixth of a second

## One way's finishes as they're SEEN to leave, for each number of `asks` in the data's place (riseDeg[way]): the line from where the body leaves to where it is SEEN ticks of flight later. The same 48 throws
## each time: AWAY's planets, from where a fight starts there, with seeds of their own; X past the cap, B at every charge and the right stick at levels 2 and 3, both sides, three heights, the sticks held at `sticks` degrees.
## The launch's curve (flight) is on for half the planets: it only paces the body along its path. For each ask: seen (sorted), lo, hi, n (how many there should be), met (stopped by something first), bad (another way, or not read) and fair (enough of them, the weakest and the strongest too, from the starts players get).
func _seenThrows(way: String, asks: Array, sticks: Array) -> Array:
	var rise: Dictionary = DirFinish.cfg().riseDeg
	var was = rise[way]
	var stood = WorldStarts.data().get("enabled", false)
	var kept: Dictionary = _base
	_base = {}
	_scene(0.0, 3.0)
	var at: String = _base.keys()[0]   # where the scenes' own match stands: each planet's match takes its place in turn
	WorldStarts.data()["enabled"] = true   # (the start the game has baked for each planet, whatever the data says)
	var presses: Array = [["X", 0], ["S", 2], ["B", 0], ["S", 3], ["B", 2], ["B", 3]]   # (X past the cap: the weakest finish there is, thrown here with an empty power bar at tier 1)
	var baked: int = 0
	var tab: Array = []
	for a in asks:
		tab.append({"seen": [], "off": [], "speed": [], "bad": [], "met": 0, "weak": 0, "strong": 0, "fair": false, "baked": 0, "n": 12 * AWAY.size(), "lo": INF, "hi": -INF})
	for q in range(AWAY.size()):
		var su: Dictionary = {"planet": int(AWAY[q]), "planetGen": 3, "planetSize": "medium"}
		var st: Dictionary = WorldStarts.baked(su)
		su["flight"] = q % 2 == 1
		if not st.is_empty():   # (no start for this planet, or the baked file is older than the ground: the planet's own first place then)
			baked += 1
			su["arena"] = st.arena
		var B := SimCore.createSim()   # as _scene makes its own, on this planet
		SimCore.newMatch(B, 21, {"p1": false, "p2": true}, PLAYS.duplicate(true).merged(su, true))
		for _t in range(40):
			SimCore.step(B, [SimIntent.new(), null, null, null, null])
		_base[at] = [B, NetSnapshot.take(B)]
		var x0: float = B.fighters[0].x   # where its fight starts
		for m in range(12):
			var how: Array = presses[m % presses.size()]
			var face: float = 1.0 if (m + int(m >= 6)) % 2 == 0 else -1.0
			var tier: float = float(1 + (m + q) % 4)
			if int(how[1]) == 3:
				tier = maxf(tier, 2.0)   # (level 3 isn't there at tier 1: DirBeamMove.stageCount)
			elif how[0] == "X":
				tier = 1.0
			var h: float = [2.0, 4.5, 8.0][(m + q) % 3]
			var x: float = SimWrap.wrap(x0 + float(m - 6) * 1300.0)
			var stick: float = deg_to_rad(float(sticks[(m + q) % sticks.size()]))
			for i in range(asks.size()):
				rise[way] = asks[i]
				var S: SimState = _scene(x, h, face, tier, false, 700 + 31 * q + m)
				if how[0] == "X":
					S.fighters[0].power = 0.0
					DirHorde._ts(S.fighters[_body(S)], DirHorde.T_JH, int(DirHorde._jc().capBlows))
				var r: Dictionary = _blow(S, x, h, String(how[0]), int(how[1]), cos(stick) * face, sin(stick), 0, 0, _seenOff)
				if r.has("met") and String(r.way) == way:
					tab[i].met += 1   # (the ground or a wall before the line was read: nothing about the angle)
					continue
				if String(r.way) != way or not r.has("seen") or float(r.vx) * face <= 0.0:
					tab[i].bad.append([int(AWAY[q]), m, how, r.way, r.has("seen")])
					continue
				tab[i].weak += int(how[0] == "X")   # the slowest throw there is, and the fastest: the spread comes from the speed
				tab[i].strong += int(int(how[1]) == 3)
				var a: float = float(r["seen"])
				tab[i].seen.append(a)
				tab[i].off.append(absf(a - rad_to_deg(stick)))
				tab[i].speed.append(SimDetMath.hypot(float(r.vx), float(r.vy)))
				tab[i].lo = minf(float(tab[i].lo), a)
				tab[i].hi = maxf(float(tab[i].hi), a)
	rise[way] = was
	WorldStarts.data()["enabled"] = stood
	_base = kept
	for k in _base:   # the other rows' planet again: a match's first tick sets its size and its ground, and a scene reads the ground before that
		SimCore.step(_base[k][0], [SimIntent.new(), SimIntent.new() if _base[k][0].fighters[1].ai == null else null, null, null, null])
	print("      %s on planets %s, %d of them from the start the game bakes" % [way, str(AWAY), baked])
	for i in range(asks.size()):
		var t: Dictionary = tab[i]
		t.baked = baked
		t.fair = baked == AWAY.size() and t.seen.size() >= t.n - 8 and t.weak > 0 and t.strong > 0   # every planet from the start the game bakes, five of six throws read, the weakest and the strongest among them
		if t.seen.is_empty():
			continue
		t.seen.sort()
		t.off.sort()
		var near: int = 0
		for v in t.off:
			near += int(float(v) <= 15.0)
		print("      asked for %s: seen at %.1f to %.1f, the middle %.1f; %d of the weakest and %d of the strongest, %.0f to %.0f a second; off the stick, the middle %.1f, %d of %d within 15%s" % [str(asks[i]), t.lo, t.hi, t.seen[t.seen.size() / 2], t.weak, t.strong, t.speed.min(), t.speed.max(),
			t.off[t.off.size() / 2], near, t.off.size(), " (the data's)" if i == 0 else ""])
	return tab


## For _blow's `each`: SEEN ticks of flight after the body leaves, the angle of the line it has flown, over level on the side it went; then the blow's run ends.
func _seenOff(S: SimState, b, q: Dictionary) -> void:
	if b == null or q.has("seen"):
		return
	var last: Array = q.get("s_last", [b.x, b.y])
	if not q.has("s_from"):
		for e in S.out.fx:
			if e.type == "launch" and int(e.actor) == S.fighters.find(b):
				q["s_from"] = last   # where it stood the tick before: this tick may have moved it already
				q["s_n"] = 0
	if q.has("s_from") and (b.state != "launched" or float(b.bounces) > 0.0):
		q["met"] = true
		q["down"] = S.tick
	elif q.has("s_from") and (b.x != last[0] or b.y != last[1]):
		q["s_n"] += 1   # (a tick the fight stands still doesn't count)
		if int(q["s_n"]) == SEEN:
			var from: Array = q["s_from"]
			q["seen"] = rad_to_deg(atan2(b.y - float(from[1]), absf(SimWrap.sdx(float(from[0]), b.x))))
			q["down"] = S.tick
	q["s_last"] = [b.x, b.y]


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
	var level: Array = ["across", "into"] if String(DirFinish.cfg().toward) == "across" else ["across", "downAway", "into"]
	_ok(c[0][1] in level and c[1][1] in level and c[2][1] == "up", "past the cap X and Y toward, and a flick up, finish: %s" % str(c))


## The stick at rest with the long slide on (line.slide.atRest): across comes more often where the body would slide, nothing comes three times running, and every other press picks as it did.
func _restRow() -> void:
	var sl: Dictionary = SimHorde.data().juggle.finish.line.slide
	var was: Array = [sl.enabled, sl.atRest]
	var soil: float = _soilX(_scene(0.0, 3.0))
	var got: Dictionary = {}
	for arm in [["off", false, 12.0, true], ["none", true, 0.0, true], ["on", true, 12.0, true], ["aimed", true, 12.0, false], ["aimed none", true, 0.0, false]]:
		sl.enabled = arm[1]
		sl.atRest = arm[2]
		var S := _scene(soil, 3.0)
		var A = S.fighters[0]
		var M = S.fighters[_body(S)]
		var ways: Array = []
		var could: int = 0
		var across: int = 0
		var three: int = 0
		for q in range(900):
			S.tick += 97
			M.y = WorldTerrain.groundY(S, M.x) + [0.6, 1.6, 2.4, 3.2, 4.4, 5.0, 7.0][q % 7] * BH
			var w: int = int(DirFinish._pick(S, A, M, 1, false, arm[3])[0])
			if DirFinish._slides(S, A, M, 1):
				could += 1
				across += 1 if w == DirFinish.ACROSS else 0
			three += 1 if q > 1 and ways[q - 1] == w and ways[q - 2] == w else 0
			ways.append(w)
			DirFinish._remember(A, w)
		got[arm[0]] = {"ways": ways, "share": 100.0 * across / maxf(1.0, could), "could": could, "three": three}
	# twice up already and the body low: where up suits it and only across is open beside it, so today's pick does bring it a third time now and then
	var third: Array = []
	for n_ in [12.0, 0.0]:
		sl.enabled = true
		sl.atRest = n_
		var S := _scene(soil, 0.6)
		var A = S.fighters[0]
		var M = S.fighters[_body(S)]
		M.y = WorldTerrain.groundY(S, M.x) + 0.6 * BH
		var ups: int = 0
		for q in range(900):
			S.tick += 97
			DirHorde._ts(A, DirHorde.T_ROOF, S.tick + 1)   # (no building and no mountainside this once: either outdoes a third time up)
			DirFinish._remember(A, DirFinish.UP)
			DirFinish._remember(A, DirFinish.UP)
			ups += 1 if int(DirFinish._pick(S, A, M, 1, false, true)[0]) == DirFinish.UP else 0
		third.append(ups)
	sl.enabled = was[0]
	sl.atRest = was[1]
	_ok(got.on.could > 100 and got.on.share >= 60.0 and got.none.share < 50.0, "at rest with the long slide on, across is picked in %.0f in 100 of the %d cases where the body would slide; control, atRest 0: %.0f" % [got.on.share, got.on.could, got.none.share])
	_ok(got.on.three == 0 and third[0] == 0 and third[1] > 0, "  ... and no way three times running (%d of 900; %d of 900 picks with up twice already on a low body; control, atRest 0: %d of them)" % [got.on.three, third[0], third[1]])
	_ok(got.off.ways == got.none.ways and got.aimed.ways == got["aimed none"].ways and got.on.ways != got.none.ways, "  ... with the slide off, or for a press that isn't at rest, every pick is as it was")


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


## The strikes a finish may be drawn with, by DirHorde.PIECE_POOLS' numbers: `last` with finish.ownLast on (Combat's pools for a last hit), `plain` without it.
func _strikes(S: SimState, plain: int, last: int) -> Array:
	return (DirRecipe.rec().pools[DirRecipe.poolKey(S.fighters[0])][DirHorde.PIECE_POOLS[last if DirFinish.ownLast(S) else plain]] as Array).map(func(q): return String(q.id))


## Toward on a low body: along the ground, at the row's speed, with World's share of the trench; and how far it slides.
func _lowRow() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _openX()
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
		if not _strikes(S, 1, 8).has(r.piece):
			bad.append("%s L%d plays %s" % [str(h), lvl, r.piece])
	_ok(bad.is_empty(), "toward on a body lying down or under 1 bh, three charges, and down and away on one 0.5 bh up: all along the ground, with a strike of their own pool %s" % str(bad))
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
	# low over a roof or the water: the line is level ground's, whatever the ground does beneath
	var S6 := _scene(soil, 0.5)
	var M6 = S6.fighters[_body(S6)]
	var spots: Array = []
	for b in S6.buildings:
		if b.alive:
			spots.append([b.x, b.z])
	for q in range(600):
		spots.append([SimConst.W * float(q) / 600.0, 0.0])
	var over: Array = [0, 0]   # roofs, and places over the water
	var tilted: int = 0
	var wrong: Array = []
	for q in spots:
		var g: float = WorldTerrain.groundY(S6, float(q[0]), float(q[1]))
		M6.x = float(q[0])
		M6.z = float(q[1])
		M6.y = SimJuggle._surface(S6, M6.x, 1.0e6, M6.z) + 0.3 * BH
		if M6.y - g < 1.3 * BH:
			continue   # (on the ground itself, or barely over it)
		over[1 if WorldWater.surfaceAt(S6, M6.x) > g + BH else 0] += 1
		for hx in [1.0, -1.0]:
			var p: Dictionary = DirFinish.lowPlan(S6, M6, hx, 1)
			var deg: float = rad_to_deg(atan2(float(p.uy), float(p.ux) * hx))
			tilted += 1 if absf(WorldTerrain.groundY(S6, SimWrap.wrap(M6.x + hx * BH), M6.z) - g) > 0.1 * BH else 0
			if absf(deg + float(l.groundDeg)) > 0.1:
				wrong.append([snappedf(M6.x, 1.0), hx, snappedf(deg, 0.1)])
	_ok(wrong.is_empty() and tilted >= 5, "low over %d roofs and %d places on the water, both ways: %.0f degrees down every time, though the ground beneath tilts more than 5 degrees in %d; %d not %s" % [over[0], over[1], float(l.groundDeg), tilted, wrong.size(), str(wrong.slice(0, 4))])
	_homeAgain()


## finish.sendBack: aimed at the side the enemy isn't on, a finish goes that way, past the striker (Combat, docs/combat/pending/pull-through); every other finish stays as it is.
func _pastRow() -> void:
	var c: Dictionary = DirFinish.cfg()
	var was = c.get("sendBack", false)
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	# off: the game picks, and nothing goes back
	c["sendBack"] = false
	var back0: int = 0
	var off: Dictionary = {}
	for seed_ in range(8):
		var S := _scene(soil, 3.0, 1.0, 1.0, false, 100 + seed_)
		var r: Dictionary = _blow(S, soil, 3.0, "B", 0, -1.0, 0.0, 0)
		back0 += 1 if float(r.vx) < 0.0 else 0
		off[r.way] = int(off.get(r.way, 0)) + 1
	_ok(back0 == 0 and off.size() >= 2, "negative control: with it off, B aimed away 8 times goes %s, never back (%d)" % [str(off), back0])
	c["sendBack"] = true
	var bad: Array = []
	var n: int = 0
	var turned: Array = _strikes(S0, 6, 10)
	for face in [1.0, -1.0]:
		for q in [["B", 0, 1], ["B", 2, 2], ["B", 3, 3], ["S", 2, 2], ["S", 3, 3]]:
			for sy in [0.0, 0.6]:   # level, and 31 degrees over it: both count as away
				var S := _scene(soil, 3.0, face, 2.0)   # (tier 2: level 3 isn't there at tier 1)
				var seen: Dictionary = {"back": false, "x": 0.0}
				var each := func(S2: SimState, _b, _r: Dictionary) -> void:
					if S2.fighters[0].hd.at != 0 and DirFinish.pressWay(S2, S2.fighters[0]) == "past":
						seen.back = true
					if _r.blow < 0:
						seen.x = S2.fighters[0].x
				var r: Dictionary = _blow(S, soil, 3.0, String(q[0]), int(q[1]), -face, float(sy), 420, SimStrikeRead.LEFT if q[0] == "S" and face > 0.0 else (SimStrikeRead.RIGHT if q[0] == "S" else 0), each)
				n += 1
				var past: float = SimWrap.sdx(float(seen.x), float(r.x1)) * -face / BH
				var top: float = float(c.share[DirFinish.ROWS[int(q[2])]][0]) * minf(SimPower.fullSpeed(S.fighters[0]), float(c.fullMax))
				if r.way != "past" or r.low or r.said != "past" or not seen.back or not turned.has(r.piece) or float(r.get("side", 0.0)) != -face or float(r.vx) * face >= 0.0 or past < 2.0 or r.down < 0 or absf(Vector2(float(r.vx) / WorldSlide.launchTravel(1.0, 0.0), float(r.vy)).length() - top) > 0.25 * top:
					bad.append([face, q, sy, r.way, r.said, seen.back, snappedf(float(r.vx), 1.0), snappedf(past, 0.1), snappedf(top, 1.0)])
	_ok(bad.is_empty(), "aimed away, B and the right stick, three charges, both sides: %d of %d go past the striker, at across's own speed, with a turned strike, said from the press on, the side they go to said at the blow, and come down at least 2 bh behind %s" % [n - bad.size(), n, str(bad.slice(0, 4))])
	# the other ways are the same to the bit with it on
	var other: Array = []
	for w in LEFT5 + [["rest", 0.0, 0.0], ["up and back", -0.7, 0.8], ["down and back", -0.7, -0.8]]:
		var two: Array = []
		for on in [false, true]:
			c["sendBack"] = on
			var S := _scene(soil, 3.0)
			var r: Dictionary = _blow(S, soil, 3.0, "B", 0, float(w[1]), float(w[2]), 0)
			two.append([r.way, r.vx, r.vy, r.blow])
		if two[0] != two[1]:
			other.append([w[0], two])
	_ok(other.is_empty(), "the other five ways, the stick at rest, and up or down on that side: the same to the bit with it on %s" % str(other))
	c["sendBack"] = true
	# a low body: at the slide's own speed, and first down at least line.past.lowClearBh from where it was, so no furrow opens under the striker
	var clear: float = float(c.line.past.lowClearBh)
	var low: Array = []
	for q in [["B", 0, 1], ["S", 2, 2], ["S", 3, 3]]:
		for h in [0.2, 0.5, 0.95]:
			var S := _scene(soil, float(h), 1.0, 2.0)
			var at := {}
			var r: Dictionary = _blow(S, soil, float(h), String(q[0]), int(q[1]), -1.0, 0.0, 420, SimStrikeRead.LEFT if q[0] == "S" else 0, func(S2: SimState, body, rr: Dictionary) -> void:
				if rr.blow >= 0 and not at.has("x") and S2.tick - 1 > int(rr.blow) + int(rr.stop) + 1 and body.y <= SimJuggle._surface(S2, body.x, body.y, body.z) + 1.0:
					at.x = body.x)
			var gone: float = -SimWrap.sdx(float(r.x0), float(at.get("x", r.x0))) / BH
			var sp: float = Vector2(float(r.vx) / WorldSlide.launchTravel(1.0, 0.0), float(r.vy)).length()
			if r.way != "past" or r.low or float(r.vx) >= 0.0 or gone < clear - 0.5 or absf(sp - float(c.line.low.speed[int(q[2])])) > 0.25 * float(c.line.low.speed[int(q[2])]):
				low.append([q, h, r.way, r.low, snappedf(gone, 0.1), snappedf(sp, 1.0)])
	_ok(low.is_empty(), "a body under 1 bh up, three heights and three charges: never along the ground, at the slide's own speed, first down %.0f bh away or more %s" % [clear, str(low.slice(0, 4))])
	# one lying down isn't finished by it, as today
	var S4 := _scene(soil, 0.0)
	var r4: Dictionary = _blow(S4, soil, 0.0, "B", 0, -1.0, 0.0, 0)
	_ok(r4.way == "", "a body lying on the ground, B aimed away: no finish, as today (%s)" % r4.way)
	# somebody stands on that side: the right stick's strike goes at them, and B's does from further off than target.tradeBh. Nearer than that the left stick
	# never changes the target, so B keeps the body in hand and sends it past the striker.
	var trade: float = float(DirHorde._tc().tradeBh)
	var there: Array = []
	for q in [["S", 1.2], ["B", trade + 0.5], ["B", 1.2]]:
		var S5 := _scene(soil, 3.0)
		var k5: int = _body(S5)
		var o: int = _other(S5, -1.2)
		var worth: float = S5.fighters[o].hd.worth
		var ox: float = SimWrap.wrap(soil - (float(q[1]) + 1.2) * BH)
		var oy: float = S5.fighters[k5].y
		var stand := func(S2: SimState) -> void:
			if S2.fighters[o].hd.worth == worth:
				S2.fighters[o].x = ox
				S2.fighters[o].y = oy
				S2.fighters[o].vx = 0.0
				S2.fighters[o].vy = 0.0
		var tap := func(i, t: int, since: int) -> void:
			i.sig = t == 0
			i.mx = -1.0 if since < 0 else 0.0
		var before := func(S2: SimState, _r: Dictionary, _t: int) -> void:
			stand.call(S2)
		var after := func(S2: SimState, _b, _q: Dictionary) -> void:
			stand.call(S2)
		stand.call(S5)
		var r5: Dictionary = {}
		if float(q[1]) > trade:
			r5 = _feel(S5, soil, 3.0, float(q[1]), tap, 90, true, before)
		else:
			r5 = _blow(S5, soil, 3.0, String(q[0]), 2 if q[0] == "S" else 0, -1.0, 0.0, 0, SimStrikeRead.LEFT if q[0] == "S" else 0, after)
		there.append([r5.way, S5.fighters[o].hd.worth < worth, DirFinish.sent(S5.fighters[k5])])
	_ok(there[0] == ["", true, false] and there[1] == ["", true, false] and there[2][0] == "past", "an enemy on the side you point to: the right stick hits them (%s), and so does B from %.1f bh off the body in hand (%s); B nearer than that sends the body past you (%s)" % [str(there[0]), trade + 0.5, str(there[1]), str(there[2])])
	# the side is the stick's, whoever has moved past whom by the blow
	var sides: Array = []
	for on in [false, true]:
		c["sendBack"] = on
		var S := _scene(soil, 3.0)
		var r: Dictionary = _blow(S, soil, 3.0, "S", 2, 1.0, 0.0, 0, SimStrikeRead.RIGHT, func(S2: SimState, b, q: Dictionary) -> void:
			var A2 = S2.fighters[0]
			if q.blow < 0 and A2.hd.at != 0 and A2.hd.at - S2.tick <= 3:
				A2.rush = null   # (the step in, which would bring them back to the side they came from)
				A2.hd.t = 0
				A2.x = SimWrap.wrap(b.x + 0.6 * BH)
				A2.y = b.y
				A2.vx = 0.0
				A2.vy = 0.0)
		sides.append([r.way, signf(float(r.vx))])
	_ok(sides[1] == ["across", 1.0] and sides[0] == ["across", -1.0], "pointed right, the striker carried past the body before the blow: it goes right (%s); with it off, left (%s)" % [str(sides[1]), str(sides[0])])
	c["sendBack"] = true
	# a set piece that can't be reached by the blow: the plain way the stick asked for, not across
	var S6 := _scene(soil, 3.0)
	var A6 = S6.fighters[0]
	var M6 = S6.fighters[_body(S6)]
	var gone: int = S6.buildings.size()   # the last building's number plus 1, stood down
	S6.buildings[gone - 1].alive = false
	var falls: Array = []
	for w in [DirFinish.PAST, DirFinish.DOWN_AWAY, 0]:
		var p: Dictionary = DirFinish._plan(S6, A6, M6, DirFinish.INTO, false, gone, 1, S6.tick, -1.0 if w == DirFinish.PAST else 1.0, w)
		falls.append([int(p.way), signf(float(p.plan.ux)), float(p.plan.uy) < -0.6])
	_ok(falls == [[DirFinish.PAST, -1.0, false], [DirFinish.DOWN_AWAY, 1.0, true], [DirFinish.ACROSS, 1.0, false]], "a building gone by the blow: past stays past, down and away stays down and away, and no kept way is across %s" % str(falls))
	c["sendBack"] = was


## A whole body, one blow from breaking, `h` over the ground at x and 1.2 body heights ahead of seat 0, which charges a blow at it: "B" or "S" (the right
## stick), let go at level lvl, the stick at (sx, sy) from the press on. The broken one of the scene is gone. Until it breaks, `after` ticks more.
func _charged(x: float, h: float, face: float, tier: float, seed_: int, how: String, lvl: int, sx: float, sy: float, after: int = 2, rewind: bool = false) -> Dictionary:
	var S := _scene(x, h, face, tier, false, seed_)
	DirHorde._away(S, _body(S), "check")
	S.horde.up = 99
	S.horde.over = 0
	var A = S.fighters[0]
	var o: int = _other(S, 1.2 * face)
	var M = S.fighters[o]
	M.hd.worth = 1.0
	M.x = x
	M.y = SimJuggle._surface(S, x, 1.0e6, 0.0) + h * BH
	S.horde.mark[0] = o
	DirHorde._ts(A, DirHorde.T_ON, 1)
	_drain(S)
	var r: Dictionary = {"at": -1, "vx": 0.0, "vy": 0.0, "plan": "", "slam": false, "down": false, "ok": 0, "bonus": 0.0, "deg": 0.0, "lvl": -1, "rose": 0}
	var hold: int = int(TICKS[lvl])
	var y: float = M.y
	for t in range(hold + 90 + after):
		var i := SimIntent.new()
		if r.at < 0:
			A.ki = 100.0
			if how == "B":
				i.sig = t == 0
				i.sigHeld = t < hold
				i.mx = sx if t <= hold else 0.0
				i.my = sy if t <= hold else 0.0
			else:
				i.rsStart = t == 0
				i.rsHeld = t < hold
				i.rsRelease = t == hold
				i.rsDir = SimStrikeRead.quadrant(sx, sy)
				i.rsAim = SimStrikeRead.sector(sx, sy) if t <= hold else 0
				i.rsLevel = lvl
			M.x = x
			M.y = y
			M.vx = 0.0
			M.vy = 0.0
			if A.hd.at == 0:
				A.x = SimWrap.wrap(x - face * 1.2 * BH)
				A.y = maxf(y, SimFighter.floorFor(S, A, A.x, 0.0))
				A.vx = 0.0
				A.vy = 0.0
		A.hp = A.maxhp
		if rewind and r.at < 0 and A.hd.at != 0:
			NetSnapshot.restore(S, NetSnapshot.take(S))
			A = S.fighters[0]
			M = S.fighters[o]
		SimCore.step(S, [i, null, null, null, null])
		for e in _drain(S):
			if e.type == "launch_plan" and r.at < 0:
				r.plan = String(e.chosen)
			if e.type != "cue":
				continue
			match String(e.kind):
				"horde_break":
					r.at = t
					r.lvl = int(e.stage)
				"juggle_slam":
					r.slam = true
				"horde_fall":
					r.down = r.down or String(e.text) == "down"
		var k: int = _body(S)
		if r.at == t and k >= 0:
			var B = S.fighters[k]
			r.vx = B.vx
			r.vy = B.vy
			r.rose = DirHorde._tg(B, DirHorde.T_JR)
			r.deg = rad_to_deg(atan2(float(r.vy) + 1000.0 / 60.0, float(r.vx) / WorldSlide.launchTravel(1.0, 0.0)))
		if r.at >= 0 and k >= 0 and DirHorde.jugOk(S.fighters[k]):
			r.ok += 1
		if r.at >= 0 and t >= int(r.at) + after:
			break
	return r


## Section 2a, "Where you point, they go" (27 December; finish.breakAim): a charged blow that breaks a body sends it where the stick points, from level 1 up, and
## the body can be caught as after any break; straight down is the spike. At rest, and for a tap of B, nothing changes.
func _pointRow() -> void:
	var c: Dictionary = DirFinish.cfg()
	var was: Array = [c.get("breakAim", false), c.get("sendBack", false)]
	c["sendBack"] = false
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var bad: Array = []
	var n: int = 0
	var off: int = 0
	# the spike left out, with the aim and without it: the breaks that went into no building, how many of those can be caught, and the ones that can't, by the way the stick pointed
	var loose: Array = [0, 0]
	var caught: Array = [0, 0]
	var lost: Array = [{}, {}]
	var stray: Array = []   # can't be caught, and went into nothing
	for m in range(20):
		var face: float = 1.0 if m % 2 == 0 else -1.0
		var lvl: int = 1 + m % 3
		var tier: float = maxf(float(1 + m % 4), 2.0 if lvl == 3 else 1.0)   # (level 3 isn't there at tier 1: DirBeamMove.stageCount)
		var h: float = [1.5, 2.5, 4.0, 6.5, 9.0][m % 5]
		var x: float = SimWrap.wrap(soil + float(m) * 1700.0) if m % 3 == 2 else soil
		for how in ["B", "S"]:
			for w in LEFT5:
				for on_ in [true, false]:
					c["breakAim"] = on_
					var r: Dictionary = _charged(x, h, face, tier, 21 + m, how, lvl, float(w[1]) * face, float(w[2]), 20 if w[0] == "spike" else 2)   # (the spike holds them both first)
					var a: float = wrapf(float(r.deg) - rad_to_deg(atan2(float(w[2]), float(w[1]) * face)), -180.0, 180.0)
					var good: bool = r.at >= 0 and r.lvl == lvl and (r.slam if w[0] == "spike" else (absf(a) <= 30.0 or r.plan in DirFinish.PIECES) and not r.slam)
					if w[0] != "spike":
						var arm: int = 0 if on_ else 1
						var into: bool = r.plan in DirFinish.PIECES
						loose[arm] += 0 if into else 1
						caught[arm] += 1 if r.ok > 0 and not into else 0
						if r.ok <= 0:
							lost[arm][w[0]] = int(lost[arm].get(w[0], 0)) + 1
							if not into:
								stray.append([m, how, w[0], "with the aim" if on_ else "without", r.at, r.plan])
					if not on_:
						off += 1 if good else 0
						continue
					n += 1
					if not good or (w[0] in ["up", "upAway"]) != (r.rose == 1):
						bad.append([m, how, w[0], lvl, r.at, r.lvl, r.plan, snappedf(float(r.deg), 1.0), r.slam, r.rose])
	_ok(bad.is_empty() and n == 200, "%d charged breaks from 20 moments, three levels, both sticks five ways: within 30 degrees of the stick, or into something on that side; straight down is slammed; %d not %s" % [n, bad.size(), str(bad.slice(0, 5))])
	_ok(off < n / 2, "negative control: with it off %d of %d go where the stick points" % [off, n])
	# (two rows; how many go into a building when you point at one isn't theirs: rulings-2026-12-22.md section 13)
	_ok(loose[0] > 0 and loose[1] > 0 and caught[0] * loose[1] * 100 >= caught[1] * loose[0] * 100 - 5 * loose[0] * loose[1], "breaks that go into no building, the spike left out: %d of %d can be caught in the first two ticks after the break, without the aim %d of %d; a share at most 5 in 100 lower (more is no fault)" % [caught[0], loose[0], caught[1], loose[1]])
	_ok(stray.is_empty(), "every break that can't be caught in those two ticks was sent into a building or a mountain's side; by the way the stick pointed, with the aim %s, without it %s; into nothing %s" % [str(lost[0]), str(lost[1]), str(stray.slice(0, 5))])
	# the stick at rest, a tap of B, and away from the enemy while nothing sends them past you: the planner's, the same to the bit
	var same: Array = []
	for q in [["at rest", 2, 0.0, 0.0], ["a tap, up", 0, 0.0, 1.0], ["a tap, toward", 0, 1.0, 0.0], ["away", 3, -1.0, 0.0]]:
		for m in range(4):
			var two: Array = []
			for on_ in [true, false]:
				c["breakAim"] = on_
				var r: Dictionary = _charged(soil, 3.0, 1.0, 2.0, 60 + m, "B", int(q[1]), float(q[2]), float(q[3]))
				two.append([r.at, r.vx, r.vy, r.plan, r.slam])
			if two[0] != two[1] or int(two[0][0]) < 0:
				same.append([q[0], two])
	_ok(same.is_empty(), "at rest, a tap of B, and pointed away with sendBack off: the planner's own, the same to the bit %s" % str(same.slice(0, 3)))
	# away with the send back past you on; and from a snapshot taken between the throw and the blow
	c["breakAim"] = true
	c["sendBack"] = true
	var past: Array = []
	for m in range(6):
		var face: float = 1.0 if m % 2 == 0 else -1.0
		var r: Dictionary = _charged(soil, 3.0, face, 2.0, 80 + m, "B" if m < 3 else "S", 1 + m % 3, -face, 0.0)
		if r.at < 0 or float(r.vx) * face >= 0.0 or r.slam:
			past.append([m, r.at, r.vx, r.plan])
	_ok(past.is_empty(), "pointed away with sendBack on: 6 of 6 go past the striker %s" % str(past))
	var differ: Array = []
	for w in LEFT5:
		var a2: Dictionary = _charged(soil, 3.0, 1.0, 2.0, 90, "B", 2, float(w[1]), float(w[2]), 20)
		var b2: Dictionary = _charged(soil, 3.0, 1.0, 2.0, 90, "B", 2, float(w[1]), float(w[2]), 20, true)
		if a2 != b2 or int(a2.at) < 0:
			differ.append(w[0])
	_ok(differ.is_empty(), "from a snapshot between the throw and the blow, the same five ways %s" % str(differ))
	# an enemy who isn't broken yet is low by height alone: from 1.5 bh up a break has the way's own line and speed, and under 1 bh the ground's
	var slow: Array = DirFinish.cfg().line.low.speed
	var asLow: Array = []
	for lvl in [1, 2, 3]:
		for h in [0.5, 1.5, 4.0, 9.0]:
			for w in [["toward", 1.0, 0.0], ["past", -1.0, 0.0], ["downAway", 1.0, -1.0]]:
				var r: Dictionary = _charged(soil, float(h), 1.0, 2.0, 100 + lvl, "B", lvl, float(w[1]), float(w[2]))
				var fast: bool = absf(float(r.vx)) > 1.25 * float(slow[lvl]) * WorldSlide.launchTravel(1.0, 0.0)   # (a low body's speed along the ground is about half of across's)
				var steep: float = rad_to_deg(atan2(-float(r.vy) - 1000.0 / 60.0, absf(float(r.vx))))   # as it flies: 34 to 44 for down and away, 15 for the low line
				if r.at < 0 or not (r.plan in DirFinish.PIECES) and (fast if h < 1.0 else (steep < 28.0 if w[0] == "downAway" else not fast)):
					asLow.append([w[0], lvl, h, r.at, snappedf(float(r.vx), 1.0), snappedf(steep, 1.0)])
	_ok(asLow.is_empty(), "36 charged breaks of an enemy who isn't broken yet, three levels, four heights, toward, past and down and away: only under 1 bh up do they go as a low one, at the ground's speed %s" % str(asLow.slice(0, 5)))
	# the spike of a break is final, as any slam is
	var end: Dictionary = _charged(soil, 3.0, 1.0, 2.0, 95, "B", 2, 0.0, -1.0, 200)
	_ok(end.slam and end.down, "a break slammed straight down is down for good (slammed %s, down %s)" % [str(end.slam), str(end.down)])
	c["breakAim"] = was[0]
	c["sendBack"] = was[1]


## The angle over level of the line a body was launched on, on the side it goes to, from the speeds it leaves with: its first tick's fall put back, and the
## sideways factor every launch has (WorldSlide.launchTravel) taken out.
func _lineDeg(vx: float, vy: float) -> float:
	var up: float = vy + 1000.0 / 60.0
	var q: float = absf(up) / maxf(absf(vx), 1.0e-6)
	return signf(up) * rad_to_deg(atan(0.5 * (q - 1.0 + sqrt((1.0 - q) * (1.0 - q) + 4.0 * WorldSlide.launchTravel(1.0, 0.0) * q))))


## Low enough, a body sent across comes down in the picture; too high for that, it goes where the stick points (line.stick; Game Design,
## docs/design/the-throw-in-pile-on.md section 0, rows TP-3; TP-3b is counted in whole matches).
func _stickRow() -> void:
	var c: Dictionary = DirFinish.cfg()
	var k: Dictionary = c.line.stick
	var was: Array = [k.enabled, c.get("sendBack", false), c.get("breakAim", false)]
	c["sendBack"] = true
	c["breakAim"] = true
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var held := func(at: float) -> float:   # where the stick's own angle is held to
		return clampf(at, -float(k.downDeg), float(k.upDeg))
	# what an enemy too high to come down in view leaves on: all of the way to the stick's own angle, or with blendBh between the steepest line and that
	var blend: float = float(k.get("blendBh", 0.0)) * BH
	var flies := func(deg: float, at: float, whole: bool, slack: float) -> bool:
		return deg <= float(held.call(at)) + slack and deg >= float(held.call(at if whole else at - float(k.offDeg))) - slack
	# the right stick's 32 aims, read as whole steps whichever side they point to
	k.enabled = true
	var A0 = S0.fighters[0]
	var read: Array = []
	for a in range(32):
		DirHorde._ts(A0, DirFinish.F_KAIM, a + 1)
		var want: int = (a if a <= 8 else (16 - a if a <= 24 else a - 32)) * 45
		if DirFinish.tilt(A0, 1) != DirFinish.LEVEL + want:
			read.append([a, DirFinish.tilt(A0, 1) - DirFinish.LEVEL, want])
	DirHorde._ts(A0, DirFinish.F_KAIM, 0)
	_ok(read.is_empty(), "the right stick's 32 aims read exactly, a quarter of a degree a step %s" % str(read))
	# the plans: six heights, three charges, toward and past, the stick's steps
	var S := _scene(soil, 3.0, 1.0, 2.0)
	var A = S.fighters[0]
	var M = S.fighters[_body(S)]
	var bad: Array = []
	var n: int = 0
	var off: int = 0
	var high: int = 0
	for h in [1.2, 2.0, 3.0, 4.5, 6.0, 9.0]:
		M.y = SimJuggle._surface(S, soil, 1.0e6, 0.0) + float(h) * BH
		for way in [DirFinish.ACROSS, DirFinish.PAST]:
			var hx: float = 1.0 if way == DirFinish.ACROSS else -1.0
			for rw in range(1, 4):
				for q in (range(-2, 3) if way == DirFinish.ACROSS else range(-3, 4)):
					var at: float = 11.25 * float(q)
					var p: Dictionary = DirFinish._plan(S, A, M, way, false, 0, rw, S.tick, hx, 0, DirFinish.LEVEL + 45 * q)
					var p0: Dictionary = DirFinish._plan(S, A, M, way, false, 0, rw, S.tick, hx)
					var deg: float = rad_to_deg(atan2(float(p.plan.uy), absf(float(p.plan.ux))))
					var far: float = DirFinish._touch(S, M, p.plan, float(p.v), float(k.viewBh) * BH)
					var whole: bool = blend <= 0.0 or DirFinish._clears(S, M, DirFinish._line(float(held.call(at - float(k.offDeg))), hx), float(p.v), float(k.viewBh) * BH) >= blend
					n += 1
					high += 1 if p.high else 0
					off += 1 if absf(rad_to_deg(atan2(float(p0.plan.uy), absf(float(p0.plan.ux)))) - at) > float(k.offDeg) + 0.01 else 0
					if float(p.plan.ux) * hx <= 0.0 or (not p.slide and p.v != DirFinish._levelSpeed(S, A, rw, true)) or (p0.high and not DirFinish.slideOn()) or absf(deg - at) > float(k.offDeg) + 0.01 or deg > float(k.upDeg) + 0.01 or deg < -float(k.downDeg) - 0.01 or (not flies.call(deg, at, whole, 0.01) if p.high else far < 0.0):
						bad.append([h, DirFinish.NAMES[way], rw, at, snappedf(deg, 0.1), p.high, snappedf(far / BH, 0.1)])
	_ok(bad.is_empty() and high * 5 > n and high * 5 < 4 * n, "%d sends toward and past, 6 heights, 3 charges: each within %.0f degrees of the stick, %.0f up at most; %d come down within %.0f bh, and the %d too high for that go at the stick's own angle%s; %d not %s" % [n, float(k.offDeg), float(k.upDeg), n - high, float(k.viewBh), high, ", or on the way to it until the steepest line leaves the picture %.1f bh up" % (blend / BH) if blend > 0.0 else "", bad.size(), str(bad.slice(0, 4))])
	_ok(off * 10 >= n, "negative control: across's own line is further off the stick than that in %d of %d" % [off, n])
	# pressed: both sticks, toward and past, and the height kept until the body leaves (the right stick is back in the middle by then). From 9 bh up even the slowest
	# of these blows, B, on the steepest line there is, leaves the picture past blendBh: the stick's own angle, nothing between
	M.y = SimJuggle._surface(S, soil, 1.0e6, 0.0) + 9.0 * BH
	var nine: bool = blend <= 0.0
	if not nine:
		var slow: float = float(c.share[DirFinish.ROWS[1]][0]) * minf(SimPower.fullSpeed(A), float(c.fullMax))
		nine = [1.0, -1.0].all(func(hx: float) -> bool: return DirFinish._clears(S, M, DirFinish._line(-float(k.downDeg), hx), slow, float(k.viewBh) * BH) >= blend)
	bad = []
	n = 0
	off = 0
	for on_ in [true, false]:
		k.enabled = on_
		for q in [["B", 0], ["B", 2], ["S", 2], ["S", 3]]:
			for h in [1.5, 3.0, 9.0]:
				for side in [1.0, -1.0]:
					for at in [-22.5, 0.0, 11.25, 22.5]:
						if not on_ and (at != 22.5 or h == 3.0):
							continue
						var face: float = 1.0 if n % 2 == 0 else -1.0
						var S1 := _scene(soil, float(h), face, 2.0)
						DirHorde._ts(S1.fighters[0], DirHorde.T_ROOF, S1.tick + 1)   # (no building this once: from high up a far one can be in reach)
						var r: Dictionary = _blow(S1, soil, float(h), String(q[0]), int(q[1]), cos(deg_to_rad(float(at))) * face * side, sin(deg_to_rad(float(at))), 0)
						var deg: float = _lineDeg(float(r.vx), float(r.vy))
						var good: bool = r.way == ("across" if side > 0.0 else "past") and float(r.vx) * face * side > 0.0 and absf(deg - at) <= float(k.offDeg) + 1.5 and deg <= float(k.upDeg) + 1.5 and (h < 9.0 or flies.call(deg, at, nine, 1.5))
						if not on_:
							off += 0 if good else 1
							continue
						n += 1
						if not good:
							bad.append([q, h, side, at, r.way, snappedf(deg, 0.1)])
	_ok(bad.is_empty(), "%d finishes pressed, B and the right stick, toward and past, 3 heights: the same, and from 9 bh up at the stick's own angle; %d not %s" % [n, bad.size(), str(bad.slice(0, 4))])
	_ok(off >= 12, "negative control: with it off, a stick 22.5 degrees up isn't followed in %d of 16" % off)
	# a charged blow that breaks
	bad = []
	off = 0
	n = 0
	for on_ in [true, false]:
		k.enabled = on_
		for how in ["B", "S"]:
			for lvl in [1, 2, 3]:
				for side in [1.0, -1.0]:
					for at in [-22.5, 11.25, 22.5]:
						for h in [2.0, 9.0]:
							if not on_ and at != 22.5:
								continue
							var r: Dictionary = _charged(soil, float(h), 1.0, 2.0, 120 + n, how, lvl, cos(deg_to_rad(float(at))) * side, sin(deg_to_rad(float(at))))
							var deg: float = _lineDeg(float(r.vx), float(r.vy))
							var good: bool = r.at >= 0 and float(r.vx) * side > 0.0 and r.plan in DirFinish.PIECES or r.at >= 0 and float(r.vx) * side > 0.0 and absf(deg - at) <= float(k.offDeg) + 1.5 and deg <= float(k.upDeg) + 1.5 and (h < 9.0 or flies.call(deg, at, nine, 1.5))
							if not on_:
								off += 0 if good else 1
								continue
							n += 1
							if not good:
								bad.append([how, lvl, side, at, h, r.at, snappedf(deg, 0.1)])
	_ok(bad.is_empty() and n == 72, "%d charged breaks, both sticks, three levels, toward and past: the same; %d not %s" % [n, bad.size(), str(bad.slice(0, 4))])
	_ok(off >= 14, "negative control: with it off, a stick 22.5 degrees up isn't followed in %d of 24" % off)
	# a low body goes along the ground wherever the stick is; at rest, and every other way, nothing changes; and off, nothing is kept
	var differ: Array = []
	var kept: Array = [0, 0]
	for q in [["low, up a little", 0.5, "B", 0, 0.924, 0.383], ["low, level 3", 0.95, "S", 3, 0.981, 0.195], ["lying, up a little", 0.0, "S", 2, 0.924, 0.383], ["at rest", 3.0, "B", 0, 0.0, 0.0], ["at rest, high", 9.0, "B", 0, 0.0, 0.0], ["up", 3.0, "B", 0, 0.0, 1.0], ["up and away", 3.0, "S", 2, 0.707, 0.707], ["down and away", 3.0, "B", 2, 0.707, -0.707], ["down", 3.0, "B", 0, 0.0, -1.0]]:
		var two: Array = []
		for on_ in [true, false]:
			k.enabled = on_
			var S2 := _scene(soil, float(q[1]), 1.0, 2.0)
			var r: Dictionary = _blow(S2, soil, float(q[1]), String(q[2]), int(q[3]), float(q[4]), float(q[5]), 0)
			two.append([r.way, r.low, r.vx, r.vy, r.blow])
			kept[0 if on_ else 1] += 1 if DirHorde._tg(S2.fighters[0], DirFinish.F_TILT) != 0 else 0
		if two[0] != two[1] or int(two[0][4]) < 0:
			differ.append([q[0], two])
	_ok(differ.is_empty() and kept[0] > 0 and kept[1] == 0, "a low or lying body with the stick held up a little, the stick at rest, and the other four ways: the same to the bit with it on; the height is kept only then (%s) %s" % [str(kept), str(differ.slice(0, 2))])
	# the body its finish holds keeps its own, whatever the striker throws meanwhile; and from a snapshot between the throw and the blow
	k.enabled = true
	var own: Array = []
	for swap in [false, true]:
		var S3 := _scene(soil, 9.0, 1.0, 2.0)
		DirHorde._ts(S3.fighters[0], DirHorde.T_ROOF, S3.tick + 1)
		var r: Dictionary = _blow(S3, soil, 9.0, "S", 3, 0.981, 0.195, 0, 0, func(S2: SimState, body, _q: Dictionary) -> void:
			if swap and body != null and DirFinish.held(body):
				DirHorde._ts(S2.fighters[0], DirFinish.F_TILT, DirFinish.LEVEL - 80))
		own.append([r.vx, r.vy, r.stop, DirHorde._tg(S3.fighters[_body(S3)], DirFinish.F_TILT) if _body(S3) >= 0 else 0])
	var r0: Dictionary = _charged(soil, 9.0, 1.0, 2.0, 90, "S", 2, 0.981, 0.195)
	var r1: Dictionary = _charged(soil, 9.0, 1.0, 2.0, 90, "S", 2, 0.981, 0.195, 2, true)
	_ok(own[0] == own[1] and absf(_lineDeg(float(own[0][0]), float(own[0][1])) - 11.25) <= 1.5 and int(own[0][2]) > 0 and int(own[0][3]) == 0 and r0 == r1 and int(r0.at) >= 0, "a body held at the blow leaves by its own stick, whatever its striker throws meanwhile, and a rewind changes nothing: %s" % str(own))
	k.enabled = was[0]
	c["sendBack"] = was[1]
	c["breakAim"] = was[2]


## The same press at an enemy a little higher up sends them on nearly the same line (line.stick.blendBh; Game Design, docs/design/rulings-2026-12-22.md section 16,
## part 3, rule 4): from 1 to 14 bh up, a quarter of one at a time, on level ground, the plans alone. Tier 1's X past the cap is the one the slide loses at a
## height it would still come down in view from, so both tiers. With the data's own blendBh, or 2.
func _evenRow() -> void:
	var c: Dictionary = DirFinish.cfg()
	var k: Dictionary = c.line.stick
	var sl: Dictionary = c.line.slide
	var was: Array = [k.enabled, k.get("blendBh", 0.0), sl.enabled, sl.set]
	var by: float = float(was[1]) if float(was[1]) > 0.0 else 2.0
	k.enabled = true
	sl.set = "near"
	var soil: float = _openX()
	var view: float = float(k.viewBh) * BH
	var n: int = 0
	var most: Array = [0.0, 0.0]     # the most the line turns from one height to the next, one of the two too high to come down in view: with blendBh, and with it 0
	var jumps: Array = []
	var today: Array = [0.0, 0.0]    # where both come down in view: the most, and the last height it turns at
	var differ: Array = []           # what blendBh may never change: a line that comes down in view, any speed, what slides
	var seen: Array = [0, 0]         # on a line between the steepest and the stick's own; in view at its own speed and not at the slide's
	for tier in [1.0, 2.0]:
		var S := _scene(soil, 3.0, 1.0, float(tier))
		var A = S.fighters[0]
		var M = S.fighters[_body(S)]
		var floor_: float = SimJuggle._surface(S, soil, 1.0e6, 0.0) + 0.01   # (a hair over: under 1 bh a body is low, and goes along the ground)
		for slides in [false, true]:
			sl.enabled = slides
			for way in [DirFinish.ACROSS, DirFinish.PAST]:
				var hx: float = 1.0 if way == DirFinish.ACROSS else -1.0
				for rw in range(4):
					for q in range(-1, 3):
						var t: int = DirFinish.LEVEL + 45 * q
						var last: Array = []
						for j in range(53):
							var h: float = 1.0 + 0.25 * float(j)
							M.y = floor_ + h * BH
							var two: Array = []
							for b in [by, 0.0]:
								k["blendBh"] = b
								var p: Dictionary = DirFinish._plan(S, A, M, way, false, 0, rw, S.tick, hx, 0, t)
								two.append([rad_to_deg(atan2(float(p.plan.uy), absf(float(p.plan.ux)))), p.high, p.v, p.slide, p.plan.ux, p.plan.uy])
							var now: Array = two[0]
							n += 1
							if now.slice(1, 4) != two[1].slice(1, 4) or (not now[1] and now != two[1]):
								differ.append([tier, slides, DirFinish.NAMES[way], rw, q, h, now, two[1]])
							if now[1]:
								var steep: float = DirFinish._tiltRange(t)[0]
								seen[0] += 1 if float(now[0]) > steep + 0.01 and float(now[0]) < DirFinish._stickDeg(t) - 0.01 else 0
								seen[1] += 1 if slides and DirFinish._touch(S, M, DirFinish._line(steep, hx), float(now[2]), view) >= 0.0 else 0
							for e in range(2 if not last.is_empty() else 0):
								var turn: float = absf(float(two[e][0]) - float(last[e][0]))
								if two[e][1] or last[e][1]:
									most[e] = maxf(most[e], turn)
									if e == 0 and turn > 5.0:
										jumps.append([tier, slides, DirFinish.NAMES[way], rw, q, h, snappedf(float(last[0][0]), 0.1), snappedf(float(now[0]), 0.1)])
								elif e == 0 and turn > 0.01:
									today = [maxf(today[0], turn), maxf(today[1], h)]
							last = two
	k.enabled = was[0]
	k["blendBh"] = was[1]
	sl.enabled = was[2]
	sl.set = was[3]
	print("      where both lines come down in view, blendBh or not, the line turns %.1f degrees at most from one height to the next, and none over %.2f bh up" % today)
	_ok(jumps.is_empty() and seen[0] > 0 and seen[1] > 0, "%d plans, two tiers, four blows, toward and past, the stick from a step down to two up, with the slide and without, blendBh %.1f: once too high to come down in view the line turns %.1f degrees at most from one height to the next, 5 the bar (%d between the steepest and the stick's own, %d in view and not at the slide's speed); %d turn more %s" % [n, by, most[0], seen[0], seen[1], jumps.size(), str(jumps.slice(0, 3))])
	_ok(float(most[1]) > 12.0, "negative control: with blendBh 0 it turns %.1f degrees at one height (more than 12)" % most[1])
	_ok(differ.is_empty(), "blendBh turns only that line: a line that comes down in view is the same to the bit, and so is every speed and what slides %s" % str(differ.slice(0, 2)))
	_homeAgain()


## Low as the blow lands is always enough for the ground line; low at the press alone counts up to line.low.pressBh as it lands (Game Design, docs/design/
## rulings-2026-12-20.md section 2a, "Low at the press, up as the blow lands"). The enemy hangs under 1 bh up until the press is thrown, and then rises evenly to
## its height for the blow. With the data's own pressBh, or 1.5.
func _landsRow() -> void:
	var c: Dictionary = DirFinish.cfg()
	var l: Dictionary = c.line.low
	var k: Dictionary = c.line.stick
	var was: Array = [l.get("pressBh", 0.0), c.get("sendBack", false), k.enabled, c.line.slide.enabled]
	var top: float = float(was[0]) if float(was[0]) > 0.0 else 1.5
	c["sendBack"] = true
	k.enabled = true
	c.line.slide.enabled = false   # (a slide has a speed of its own, and the speed is what tells the two apart here)
	var soil: float = _soilX(_scene(0.0, 3.0))
	var rows: Array = []   # with the limit, and without: [blows that landed that high, along the ground, off the stick, blows no higher than the limit, not along the ground]
	var said: Array = []
	for on_ in [true, false]:
		l["pressBh"] = top if on_ else 0.0
		var got: Array = [0, 0, 0, 0, 0]
		for q in [["B", 0], ["S", 2]]:
			for at in [0.0, 22.5, -22.5, -45.0, 180.0]:   # the stick, degrees over level on the enemy's side; the last one the other way, level
				for face in [1.0, -1.0]:
					for up in [[0.5, top + 0.3], [0.9, top + 0.8], [0.5, top - 0.2]]:
						var back: bool = at > 90.0
						var S := _scene(soil, float(up[0]), face, 2.0)
						var A = S.fighters[0]
						var M = S.fighters[_body(S)]
						DirHorde._ts(A, DirHorde.T_ROOF, S.tick + 1)   # (no building this once)
						var sx: float = cos(deg_to_rad(float(at))) * face
						var sy: float = sin(deg_to_rad(float(at))) if not back else 0.0
						var hold: int = int(TICKS[int(q[1])])
						var now: Dictionary = {"h": float(up[0]), "low": false, "at": -1.0, "moved": false}
						var play := func(i, t: int, since: int) -> void:
							if q[0] == "B":
								i.sig = t == 0
								i.sigHeld = t < hold
								i.mx = sx if since < 0 else 0.0
								i.my = sy if since < 0 else 0.0
							else:
								i.rsStart = t == 0
								i.rsHeld = t < hold
								i.rsRelease = t == hold
								i.rsDir = SimStrikeRead.quadrant(sx, sy)
								i.rsAim = SimStrikeRead.sector(sx, sy) if t <= hold else 0
								i.rsLevel = int(q[1])
						var each := func(S2: SimState, r: Dictionary, _t: int) -> void:
							if int(r.hit) < 0 and DirHorde.broken(M):
								if A.hd.at != 0:
									now.low = DirHorde._tg(A, DirFinish.F_PLAN) & 8 != 0
									now.h = float(now.h) + (float(up[1]) - float(now.h)) / float(maxi(1, int(A.hd.at) - S2.tick))
								_pin(S2, S2.fighters.find(M), soil, float(now.h))
								now.at = DirFinish.height(S2, M) / BH
								if A.hd.at == 0:
									A.x = SimWrap.wrap(soil - A.face * 1.2 * BH)
									A.y = maxf(M.y, SimFighter.floorFor(S2, A, A.x, 0.0))
									A.vx = 0.0
									A.vy = 0.0
							elif DirFinish.held(M) and not now.moved and float(up[1]) < top:
								now.moved = true
								M.y += 0.6 * BH   # over the limit by the time it leaves
						var r: Dictionary = _feel(S, soil, float(up[0]), 1.2, play, hold + 90, false, each)
						var want: String = "past" if back else "across"
						if r.way != want or r.left < 0 or not now.low or absf(float(now.at) - float(up[1])) > 0.15:
							said.append([q[0], at, face, up, r.way, r.left, now.low, snappedf(float(now.at), 0.01)])
							continue
						var side: float = -face if back else face
						var line: float = _lineDeg(float(r.vx), float(r.vy))
						var seen: float = rad_to_deg(atan2(float(r.vy) + 1000.0 / 60.0, absf(float(r.vx))))
						var rw: int = DirFinish.row(3, 0 if q[0] == "B" else SimStrikeRead.quadrant(sx, sy) + 1, int(q[1]))
						var sp: float = absf(float(r.vx)) / maxf(0.01, cos(deg_to_rad(line)) * WorldSlide.launchTravel(cos(deg_to_rad(line)), sin(deg_to_rad(line))))
						var air: float = float(c.share[DirFinish.ROWS[rw]][0]) * minf(SimPower.fullSpeed(A), float(c.fullMax))
						var ground: bool = bool(r.get("low", false)) or absf(sp - float(l.speed[rw])) < absf(sp - air)   # (one sent back past the striker isn't called low: its speed says)
						if float(up[1]) < top:
							got[3] += 1
							got[4] += 0 if ground else 1
							continue
						got[0] += 1
						got[1] += 1 if ground else 0
						var level: float = 0.0 if back else float(at)
						var good: bool = float(r.vx) * side > 0.0 and (absf(seen - level) <= 30.0 or (level < -float(k.downDeg) and absf(line + float(k.downDeg)) <= 1.5))
						got[2] += 0 if good else 1
						if on_ and (ground or not good):
							said.append([q[0], at, face, up, "ground" if ground else "air", snappedf(line, 0.1), snappedf(seen, 0.1)])
		rows.append(got)
	l["pressBh"] = was[0]
	c["sendBack"] = was[1]
	k.enabled = was[2]
	c.line.slide.enabled = was[3]
	_ok(rows[0][0] >= 20 and rows[0][1] == 0 and rows[0][2] == 0, "low at the press and over %.1f bh as the blow lands, B and the right stick, four ways toward and one back: %d blows, %d along the ground, %d further than 30 degrees from the stick as seen and not on across's steepest line; not counted or not right: %s" % [top, rows[0][0], rows[0][1], rows[0][2], str(said.slice(0, 5))])
	_ok(rows[0][3] >= 10 and rows[0][4] == 0, "low at the press and no higher than that as it lands: %d blows, all along the ground, though the body is lifted over the limit before it leaves: what the blow read stands (%d don't)" % [rows[0][3], rows[0][4]])
	_ok(rows[1][0] >= 20 and rows[1][1] == rows[1][0], "negative control: with no limit %d of those %d go along the ground from there" % [rows[1][1], rows[1][0]])


## Straight up after a rising blow (finish.upAgain; Game Design, section 2a): straight up again, at up's own angles, and never with a second rising strike. Without the
## strikes for it in the fighter's data it stays up and away. Until Combat's are there the switch does nothing in the game, and the row says so instead of passing; the rule is still tried on two of
## across's, lent, and a fault in it fails.
func _upAgainRow() -> void:
	var c: Dictionary = DirFinish.cfg()
	var was: Array = [c.get("ownLast", false), c.get("upAgain", false)]
	c["ownLast"] = true
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var pools: Dictionary = DirRecipe.rec().pools[DirRecipe.poolKey(S0.fighters[0])]
	var own: String = DirHorde.PIECE_POOLS[DirFinish.LAST_UP_AFTER]
	var had = pools.get(own)
	var ids := func(list) -> Array:
		return (list as Array).map(func(q): return String(q.id)) if list is Array else []
	var rising: Array = ids.call(pools.get("brawl.last.up")) + ids.call(pools.get("brawl.finish.up"))
	var lent: Array = (pools.get("brawl.last.across", []) as Array).filter(func(q): return not rising.has(String(q.id))).slice(0, 2)
	var mine: Array = had if had is Array and not (had as Array).is_empty() else lent
	var span: Array = c.riseDeg.up
	var rows: Array = []
	for how in ["on", "no strikes", "off"]:
		c["upAgain"] = how != "off"
		if how == "no strikes":
			pools.erase(own)
		else:
			pools[own] = mine
		var up: int = 0
		var away: int = 0
		var rose: int = 0
		var bad: Array = []
		var least: float = 999.0
		var most: float = -999.0
		for m in range(20):
			var face: float = 1.0 if m % 2 == 0 else -1.0
			var h: float = [1.5, 2.5, 4.0, 6.5, 9.0][m % 5]
			var S := _scene(soil, h, face, 2.0, false, 300 + m)
			DirHorde._ts(S.fighters[_body(S)], DirHorde.T_JR, 1)
			var r: Dictionary = _blow(S, soil, h, "B" if m % 4 < 2 else "S", [0, 2, 2, 3][m % 4], 0.0, 1.0, 0)
			var deg: float = _lineDeg(float(r.vx), float(r.vy))
			up += 1 if r.way == "up" else 0
			away += 1 if r.way == "upAway" else 0
			rose += 1 if rising.has(r.piece) or r.piece == "" else 0
			if r.way == "up":
				least = minf(least, deg)
				most = maxf(most, deg)
				if deg < float(span[0]) - 1.5 or deg > float(span[1]) + 1.5 or not ids.call(mine).has(r.piece):
					bad.append([m, r.piece, snappedf(deg, 0.1)])
		rows.append([up, away, rose, bad, least, most])
	c["upAgain"] = true
	pools[own] = mine
	var S1 := _scene(soil, 3.0)
	DirHorde._ts(S1.fighters[_body(S1)], DirHorde.T_JR, 1)
	var r1: Dictionary = _blow(S1, soil, 3.0, "B", 0, 1.0, 1.0, 0)
	if had == null:
		pools.erase(own)
	else:
		pools[own] = had
	c["ownLast"] = was[0]
	c["upAgain"] = was[1]
	var pool: bool = had is Array and not (had as Array).is_empty()
	var good: bool = not mine.is_empty() and rows[0][0] == 20 and rows[0][2] == 0 and (rows[0][3] as Array).is_empty()
	var told: String = "straight up after a rising blow, pointed: %d of 20 go straight up, %.0f to %.0f degrees over level (the data says %.0f to %.0f), %d with a rising strike or none, %s %s" % [rows[0][0], rows[0][4], rows[0][5], float(span[0]), float(span[1]), rows[0][2], "thrown with Combat's strikes for it" if pool else "thrown with two of across's, lent", str((rows[0][3] as Array).slice(0, 4))]
	if good and not pool:
		print("no pool yet  finish.upAgain does nothing in the game: this fighter's data has no strikes for it (%s). Not counted as passed. The rule itself, on two lent strikes: %s" % [own, told])
	else:
		_ok(good, told)
	_ok(rows[1][1] == 20 and rows[1][2] == 0, "with no such strikes in the fighter's data: %d of 20 up and away, %d with a rising strike" % [rows[1][1], rows[1][2]])
	_ok(rows[2][0] == 0 and rows[2][1] == 20, "negative control: with it off %d of 20 go straight up, %d up and away" % [rows[2][0], rows[2][1]])
	_ok(r1.way == "upAway" and ids.call(pools.get("brawl.last.across")).has(r1.piece), "up and away after a rising blow stays that, with one of across's strikes (%s, %s)" % [r1.way, r1.piece])


## One finish toward at a body h over the soil (row: 0 an X past the cap, 1 B, 2 and 3 the right stick), and the slide it makes, in body heights: how far off it
## touches, how long it runs, where it stops from the striker, its ticks rolled, its bounces, the times it left the ground again, the angle it leaves at,
## and how deep its trench is half way along. up: how far over level the stick points.
func _slid(x: float, h: float, row: int, face: float = 1.0, tier: float = 2.0, stage: Callable = Callable(), also: Callable = Callable(), up: float = 0.0) -> Dictionary:
	var S := _scene(x, h, face, tier)
	if row == 0:
		DirHorde._ts(S.fighters[_body(S)], DirHorde.T_JH, int(DirHorde._jc().capBlows))
	if stage.is_valid():
		stage.call(S)
	var g: Dictionary = {"roll": 0, "bounce": 0, "lips": 0, "t": -1, "end": -1, "told": [0.0, 0, 0.0]}
	var before: Array = range(120).map(func(j): return WorldTerrain.groundY(S, SimWrap.wrap(x + face * float(j) * 0.25 * BH)))
	var r: Dictionary = _blow(S, x, h, ["X", "B", "S", "S"][row], row if row >= 2 else 0, cos(deg_to_rad(up)) * face, sin(deg_to_rad(up)), 420, 0, func(S2: SimState, body, q: Dictionary) -> void:
		if also.is_valid():
			also.call(S2, body)
		for e in S2.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_finish":
				g.told = [float(e.face), int(e.n), float(e.amount)]   # what the picture knows at the blow: the side, the ticks held, the length
		if int(q.blow) < 0:
			g.from = S2.fighters[0].x
			g.x0 = body.x
		elif body.jContacts > 0 and not body.out and body.state == "launched":
			if g.t < 0:
				g.t = S2.tick
			g.touch = body.slideX0
			g.roll += 1 if body.tumbleT >= 0 else 0
			g.bounce = maxi(g.bounce, int(body.bounces))
			g.lips = maxi(g.lips, body.jLips)
			g.end = S2.tick)
	r.merge(g, true)
	r.deg = _lineDeg(float(r.vx), float(r.vy))
	if not r.has("touch"):
		return r
	r.near = SimWrap.sdx(float(r.x0), float(r.touch)) * face / BH
	r.far = SimWrap.sdx(float(r.touch), float(r.lx)) * face / BH
	r.stood = SimWrap.sdx(float(r.from), float(r.lx)) * face / BH
	r.secs = float(r.end - r.t) / 60.0
	var j: int = clampi(roundi((float(r.near) + 0.5 * float(r.far)) * 4.0 + SimWrap.sdx(x, float(r.x0)) * face / BH * 4.0), 0, 119)
	r.deep = (float(before[j]) - WorldTerrain.groundY(S, SimWrap.wrap(x + face * float(j) * 0.25 * BH))) / BH
	return r


## How far a slide goes that starts `from` units ahead of M at speed u along the ground, in units: World's own braking, a column at a time (WorldContact.stepContact).
func _runs(S: SimState, M, hx: float, from: float, u: float, tv: float) -> float:
	var far: float = 0.0
	while u > WorldContact.K_STOP and far < 60.0 * BH:
		var at: float = SimWrap.wrap(M.x + hx * (from + far))
		var sl: float = (WorldTerrain.groundY(S, SimWrap.wrap(at + hx * SimConst.COL), M.z) - WorldTerrain.groundY(S, at, M.z)) / SimConst.COL
		if absf(sl) > WorldContact.K_WALL:
			sl = 0.0
		u = sqrt(maxf(0.0, u * u - 2.0 * (WorldSlide.MU * WorldContact._brake(S, at) + WorldSlide.KV * u + WorldSlide.GRAV * sl) * SimConst.COL / tv))
		far += SimConst.COL
	return far


## The slide's speed is settled, and too high is too high (Combat's third count, 28 December): from any height, whatever the ground, a finish that slides first
## touches in the picture and stops inside withinBh of the striker; one that can't leaves as a finish too high does, with the stick at rest too.
func _settledRow(soil: float, places: Array, noHouse: Callable) -> void:
	var c: Dictionary = DirFinish.cfg().line.slide
	var view: float = float(DirFinish.cfg().line.stick.viewBh)
	c.enabled = true
	c.set = "near"
	var grounds: Array = [[soil, 1.0], [soil, -1.0]] + places.map(func(q): return [q[1], q[2]])
	var counts: Array = []
	var ways: Array = []
	var slowest: Array = []
	for old in [false, true]:
		DirFinish.unsettledForTests = old
		var n: int = 0
		var slid: int = 0
		var late: int = 0     # first touch out of the picture
		var past: int = 0     # stops past the limit
		var most: float = 0.0
		var odd: Array = []   # doesn't slide, and isn't the finish it would be without the slide
		var usec: int = 0
		for g in grounds:
			var hx: float = float(g[1])
			var S := _scene(float(g[0]), 3.0, hx, 2.0)
			var A = S.fighters[0]
			var M = S.fighters[_body(S)]
			var gap: float = SimWrap.sdx(A.x, M.x) * hx
			for q in range(2, 29):
				M.y = SimJuggle._surface(S, M.x, 1.0e6, 0.0) + 0.5 * float(q) * BH
				for row in range(4):
					for t in [0, DirFinish.LEVEL]:
						var t0: int = Time.get_ticks_usec()
						var p: Dictionary = DirFinish._plan(S, A, M, DirFinish.ACROSS, false, 0, row, S.tick, hx, 0, t)
						usec = maxi(usec, Time.get_ticks_usec() - t0)
						n += 1
						if not p.slide:
							c.enabled = false
							var p0: Dictionary = DirFinish._plan(S, A, M, DirFinish.ACROSS, false, 0, row, S.tick, hx, 0, t)
							c.enabled = true
							var flies: Array = [p.plan.ux, p.plan.uy, p.v]
							var level: float = 0.0   # with the stick level: level. With blendBh the line it has without the slide, or the steepest where that one comes down in view
							if t != 0 and float(DirFinish.cfg().line.stick.get("blendBh", 0.0)) > 0.0:
								level = float(p0.plan.uy) if p0.high else SimDetMath.sin(DirFinish._tiltRange(t)[0] * SimMathx.PI / 180.0)
							if not p.high or p.v != p0.v or (t == 0 and flies != [p0.plan.ux, p0.plan.uy, p0.v]) or (t != 0 and absf(float(p.plan.uy) - level) > 0.001):
								odd.append([g, 0.5 * float(q), row, t, flies, [p0.plan.ux, p0.plan.uy, p0.v]])
							continue
						slid += 1
						var m: PackedFloat64Array = DirFinish._meets(S, M, p.plan, float(p.v))
						var stop: float = (gap + m[0] + _runs(S, M, hx, m[0], m[1], WorldSlide.launchTravel(float(p.plan.ux), float(p.plan.uy)))) / BH
						late += 1 if m[1] <= 0.0 or m[0] > (view + 0.2) * BH else 0
						past += 1 if stop > float(c.sets.near.withinBh) + 1.0 else 0   # (the plan settles to a body height: 2 of 1,314 stop at 15.7, accepted 1 January 2027)
						most = maxf(most, stop)
		counts.append([n, slid, late, past, snappedf(most, 0.1)])
		ways.append(odd)
		slowest.append(usec)
	DirFinish.unsettledForTests = false
	print("      finishes toward from 1 to 14 bh up at %d places, at rest and level: planned, sliding, first touch out of the picture, past %.0f bh from the striker, the furthest: %s; with four rounds and no limit at rest: %s; the slowest plan %.1f ms, before %.1f" % [grounds.size(), float(c.sets.near.withinBh), str(counts[0]), str(counts[1]), slowest[0] / 1000.0, slowest[1] / 1000.0])
	_ok(int(counts[0][1]) * 4 >= int(counts[0][0]) and int(counts[0][2]) == 0 and int(counts[0][3]) == 0 and ways[0].is_empty(), "each that slides touches within %.0f bh and stops within %.0f; each that doesn't leaves as a finish too high does, at rest on across's own line %s" % [view, float(c.sets.near.withinBh) + 1.0, str(ways[0].slice(0, 3))])
	_ok(int(counts[1][2]) * 20 >= int(counts[1][0]) and int(counts[1][3]) * 20 >= int(counts[1][0]), "negative control: with the four rounds and no limit at rest, %d touch out of the picture and %d stop past it" % [counts[1][2], counts[1][3]])
	# played: on up and down ground from 3.5 and 5 bh up; and a stick at rest under a high enemy, whom the game sends across
	var said: Array = []
	var far: Array = []
	for k in range(mini(places.size(), 8)):
		for h in [3.5, 5.0]:
			var r: Dictionary = _slid(float(places[k][1]), float(h), 1 + k % 3, float(places[k][2]), 2.0, noHouse)
			if float(r.told[2]) <= 0.0 or not r.has("touch"):
				said.append("%d from %.1f flew" % [places[k][0], h])
				continue
			said.append("%d from %.1f: %.1f + %.1f" % [places[k][0], h, r.near, r.far])
			if float(r.stood) > float(c.sets.near.withinBh) + 0.8 or float(r.near) > view + 1.0:
				far.append([places[k][0], h, snappedf(r.near, 0.1), snappedf(r.stood, 0.1)])
	print("      played on up and down ground, the place, to the touch + the slide: %s" % "; ".join(said))
	_ok(far.is_empty() and said.filter(func(l): return not l.ends_with("flew")).size() >= 6, "played from 3.5 and 5 bh up on ground that rises and falls: those that slide stop within %.0f bh of the striker %s" % [float(c.sets.near.withinBh), str(far)])
	var rest: Array = []
	var differ: Array = []
	for sd in range(40):
		if rest.size() >= 6:
			break
		var two: Array = []
		var told: float = 0.0
		for on_ in [true, false]:
			c.enabled = on_
			var S1 := _scene(soil, 9.0, 1.0, 2.0, false, 300 + sd)
			DirHorde._ts(S1.fighters[0], DirHorde.T_ROOF, S1.tick + 1)   # (no building this once)
			var cue: Array = [0.0]
			var r1: Dictionary = _blow(S1, soil, 9.0, "B", 0, 0.0, 0.0, 0, 0, func(S2: SimState, _body2, _q2: Dictionary) -> void:
				for e in S2.out.fx:
					if e.type == "cue" and String(e.kind) == "horde_finish":
						cue[0] = float(e.amount))
			two.append([r1.way, r1.vx, r1.vy])
			told = cue[0] if on_ else told
		if two[0][0] != "across":
			continue
		rest.append(sd)
		if two[0] != two[1] or told != 0.0:
			differ.append([sd, two, told])
	c.enabled = true
	_ok(rest.size() >= 3 and differ.is_empty(), "B with the stick at rest under an enemy 9 bh up: of the %d the game sent across, each leaves as it does without the slide, and the cue says no length %s" % [rest.size(), str(differ)])


## A finish toward comes down close and slides flat to its own length, from any height (line.slide; Game Design, docs/design/the-throw-in-pile-on.md section 0).
## A slide that comes down in an old crater goes as far as it was meant to (28 December): World lands a throw by the ground round a hole it goes through, so the plan
## reads that ground too. With the hole's own side in its place they came down over 1.3 times as fast along the ground as planned, on 24 of 41 such played throws.
func _holeRow(soil: float) -> void:
	var c: Dictionary = DirFinish.cfg().line.slide
	var got: Dictionary = {true: [0, 0.0, []], false: [0, 0.0, []]}   # landed in such a hole, the furthest past its length, and those more than 1.5 bh past
	for own in [true, false]:
		DirFinish.ownSideForTests = own
		for face in [1.0, -1.0]:
			for q in range(12):
				var at: float = SimWrap.wrap(soil + face * (2.5 + 0.5 * float(q % 6)) * BH)   # the crater's middle
				var row: int = 1 + q / 6
				var dig := func(S: SimState) -> void:
					WorldCrater.dig(S, at, WorldCrater.impactEnergy(1100.0, 1.0, S), S.fighters[0], "impact", 0.0, 1.0)
				var r: Dictionary = _slid(soil, 1.5, row, face, 2.0, dig)
				if not r.has("touch") or r.way != "across":
					continue
				var S := _scene(soil, 1.5, face, 2.0)   # the same ground, to read where it came down
				dig.call(S)
				var x: float = float(r.touch)
				var e: float = 4.0 * SimConst.COL
				var round_: float = (WorldContact.aroundY(S, SimWrap.wrap(x + e)) - WorldContact.aroundY(S, SimWrap.wrap(x - e))) / (2.0 * e)
				if WorldContact._holeAt(S, x) <= 0.0 or (WorldContact._gslope(S, x, 0.0) - round_) * face < 0.15:
					continue   # (only a side that rises against it can make the plan ask for too much)
				var past: float = float(r.far) - minf(float(c.sets.near.bh[row]), float(c.sets.near.withinBh) - (float(r.stood) - float(r.far)))
				got[own][0] += 1
				got[own][1] = maxf(float(got[own][1]), past)
				if past > 1.5:
					got[own][2].append([q, face, snappedf(float(r.near), 0.1), snappedf(float(r.far), 0.1), snappedf(past, 0.1)])
	DirFinish.ownSideForTests = false
	_ok(int(got[false][0]) >= 4 and (got[false][2] as Array).is_empty() and not (got[true][2] as Array).is_empty(), "a slide that comes down on the far side of an old crater stops where it was meant to: %d such, the furthest %.1f bh past its length (1.5 at most) %s; planned by the crater's own side, %d of %d go further, up to %.1f" % [
		got[false][0], got[false][1], str((got[false][2] as Array).slice(0, 4)), (got[true][2] as Array).size(), got[true][0], got[true][1]])


func _slideRow() -> void:
	var c: Dictionary = DirFinish.cfg().line.slide
	var was: Array = [c.enabled, c.set, WorldTrench.on(), bool(WorldTrench.data().sized.enabled), WorldContact.PLOW]
	WorldTrench.setOn(true)
	WorldTrench.setSized(true)
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var noHouse := func(S: SimState) -> void:
		DirHorde._ts(S.fighters[0], DirHorde.T_ROOF, S.tick + 1)   # (no building this once: the finish is across, whatever stands further on)
	var levelAt: float = _levelX(33.0)   # (near's slide stops 15 bh ahead, film's longest 32)
	var got: Dictionary = {}
	for set_ in (["near", "film", ""] if levelAt < INF else []):   # "": off
		c.enabled = set_ != ""
		c.set = set_ if set_ != "" else "near"
		var st: Dictionary = c.sets[c.set]
		var bad: Array = []
		var rolls: int = 0
		var long: Array = [0, 0]   # TP-1: of B's and the holds' finishes from under 3 bh up, those 7 bh or longer that stop in view, and all
		var said: Array = []
		for row in range(4):
			for h in ([1.5, 2.5] if row == 0 else [0.0, 0.5, 0.95, 1.5, 2.0, 2.5, 3.0]):   # (a body lying down: X past the cap goes on as it does)
				var r: Dictionary = _slid(levelAt, float(h), row, 1.0, 2.0, noHouse)
				got["%s %d %s" % [set_, row, str(h)]] = [r.vx, r.vy, r.lx]
				if not r.has("touch"):
					bad.append([row, h, "no slide", r.way])
					continue
				rolls += 1 if r.roll > 0 or r.bounce > 0 else 0
				said.append("%d from %s: %.1f + %.1f, %.2f s, %.2f deep" % [row, str(h), r.near, r.far, r.secs, r.deep])
				if row > 0 and float(h) < 3.0:
					long[1] += 1
					long[0] += int(r.way == "across" and float(r.far) >= 7.0 and float(r.stood) <= 15.7 and r.roll == 0 and r.bounce == 0)
				# TP-1b, the first touch: 4, 5.5, 7 and 8 bh at most from up to 1.5, 2, 2.5 and 3 bh up, and half a bh for the tick it's read on (they fly about that far in one). The film's set has no row
				var most: float = [4.0, 5.5, 7.0, 8.0][clampi(ceili((float(h) - 1.5) * 2.0), 0, 3)] + 0.5 if set_ == "near" else 9.0
				var want: float = float(st.bh[row])
				if float(st.withinBh) > 0.0:
					want = minf(want, float(st.withinBh) - (float(r.stood) - float(r.far)))
				if r.way != "across" or absf(float(r.far) - want) > maxf(0.7, 0.08 * want) or r.roll > 0 or r.bounce > 0 or r.told[0] != 1.0 or r.told[1] < 8 or r.told[2] != float(st.bh[row]) or (float(r.near) > 4.4 and float(r.deg) > float(c.toDeg) + 1.5) or float(r.near) > most or (float(r.deg) < float(c.toDeg) - 1.5 and float(h) >= 1.0) or (float(st.withinBh) > 0.0 and float(r.stood) > float(st.withinBh) + 0.7):
					bad.append([row, h, r.way, snappedf(r.near, 0.1), snappedf(r.far, 0.1), "want", snappedf(want, 0.1), snappedf(r.stood, 0.1), r.roll, r.bounce, snappedf(r.deg, 1.0)])
		print("      %s, the blow and the height, to the touch + the slide, the trench half way: %s" % [set_ if set_ != "" else "off", "; ".join(said)])
		if set_ == "":
			_ok(bad.size() >= 12 and rolls > 0, "negative control: with it off %d of 23 miss, %d roll or bounce" % [bad.size(), rolls])
		else:
			_ok(bad.is_empty(), "%s: 23 finishes toward, 7 heights: first down where the page says (TP-1b) and on a line planned %.0f degrees down at most, slid flat to their length, no roll, and the cue says the side, the length and 8 ticks or more at the blow: %d wrong %s" % [set_, -float(c.toDeg), bad.size(), str(bad.slice(0, 5))])
			if set_ == "near":
				_ok(long[0] * 10 >= long[1] * 8, "TP-1: %d of %d finishes with B or a hold, from under 3 bh up, slide 7 bh or more and stop within 15 of you" % long)
	var differ: Array = got.keys().filter(func(k): return k.begins_with("film ") and not k.begins_with("film 3") and (k.ends_with(" 0.0") or k.ends_with(" 0.5")) and got[k] != got[k.replace("film ", "near ")])
	_ok(differ.is_empty() and not got.is_empty(), "film's other blows are near's to the bit at an enemy lying or half a body height up, where near's limit from the striker cuts nothing %s" % str(differ))
	# up and down slopes, both ways, at places round the planet: the length holds where nothing stops the slide. One that breaks a house beside its way (World's reach, brunt.json
	# reachBH: 3 bh in Orb's state, 0 here) pays for it, so there the same finish is held to its length with no reach. Half the places at most, each house named; one that stands, a tower, or anything on the line or past the reach excuses nothing
	c.enabled = true
	c.set = "near"
	var n: int = 0
	var flew: int = 0
	var miss: Array = []
	var said: Array = []
	_planet = 0
	_base.clear()   # (the level row's planet goes)
	soil = _openX()
	S0 = _scene(0.0, 3.0)   # (the planet as the scenes have it: a finish may have turned it since)
	var places: Array = []
	var gone: Dictionary = {"water": 0, "a hill that stops a slide": 0, "falls away": 0, "a building": 0}
	for q in range(60):
		var x: float = SimWrap.wrap(soil + float(q + 1) * 1310.0)
		var face: float = 1.0 if q % 2 == 0 else -1.0
		var why: String = ""
		for k in range(-8, 80):   # every quarter of a bh, from 2 bh behind to 20 ahead
			var xa: float = SimWrap.wrap(x + face * float(k) * 0.25 * BH)
			var g0: float = WorldTerrain.groundY(S0, xa)
			var rise: float = (WorldTerrain.groundY(S0, SimWrap.wrap(xa + face * SimConst.COL)) - g0) / SimConst.COL
			if WorldTerrain.seaAt(S0, xa) or WorldWater.surfaceAt(S0, xa) >= g0:
				why = "water"
			elif rise > WorldContact.K_WALL and why == "":
				why = "a hill that stops a slide"   # World's own rule (contact's leave.wall): a body sliding into ground this steep stops there
			elif rise < -0.466 and why == "":
				why = "falls away"   # steeper down than the steepest line there is, 25 degrees: they may fly over it
		for b in S0.buildings:   # and no building on it, or close beside it
			var d: float = SimWrap.sdx(x, b.x) * face
			if b.alive and d > -2.0 * BH - b.w and d < 20.0 * BH + b.w and absf(b.z) < 0.5 * b.d + 2.0 * BH:
				why = "a building"
		if why != "":
			gone[why] += 1
		elif places.size() < 14:
			places.append([q, x, face])
	var reach: float = float(WorldBrunt.cfg().reachBH)
	var paid: Array = []
	for at in places:
		var q: int = at[0]
		var seen: Dictionary = {"was": [], "houses": {}, "other": false}
		var r: Dictionary = _slid(float(at[1]), 1.5, 1 + q % 3, float(at[2]), 2.0, noHouse, func(S: SimState, _body) -> void:
			var now: Array = S.buildings.map(func(b): return [b.alive, b.fmask])
			if not (seen.was as Array).is_empty() and seen.was != now:
				for k in range(now.size()):
					if now[k] != seen.was[k]:
						var b = S.buildings[k]
						var back: float = (-b.z - SimBox.halfZ(b)) / BH   # how far behind the line its near face stands, as WorldBrunt.reachHit asks it
						if WorldBrunt.isHouse(b) and back > 0.0 and back <= reach:
							seen.houses[k] = "house %d, %.1f ahead and %.1f beside" % [k, SimWrap.sdx(float(at[1]), b.x) * float(at[2]) / BH, back]
						else:
							seen.other = true
			seen.was = now)
		var with: float = float(r.get("far", 0.0))
		var pays: bool = not (seen.houses as Dictionary).is_empty() and not seen.other
		if pays:
			WorldBrunt.cfg()["reachBH"] = 0.0
			r = _slid(float(at[1]), 1.5, 1 + q % 3, float(at[2]), 2.0, noHouse)
			WorldBrunt.cfg()["reachBH"] = reach
		if not r.has("touch") or r.lips > 0:
			flew += 1
			continue   # (over a crest it flies a little: the length isn't the rule's there)
		n += 1
		if pays:
			paid.append("%d %.1f, not %.1f (%s)" % [q, with, r.far, "; ".join(PackedStringArray((seen.houses as Dictionary).values()))])
		var want: float = minf(float(c.sets.near.bh[1 + q % 3]), float(c.sets.near.withinBh) - (float(r.stood) - float(r.far)))
		said.append("%d %s %.1f + %.1f of %.1f" % [q, r.way, r.near, r.far, want])
		if r.way != "across" or absf(float(r.far) - want) > maxf(1.0, 0.15 * want):
			miss.append([q, r.way, snappedf(r.far, 0.1), snappedf(want, 0.1)])
	print("      up and down slopes, the place, to the touch + the slide, of the length meant: %s" % "; ".join(said))
	print("      left out by a rule, of 60 places: %s; %d more flew over a crest" % [str(gone), flew])
	print("      broke a house beside the way and slid shorter for it, the place, the slide and the house: %s" % ("none" if paid.is_empty() else "; ".join(paid)))
	_ok(n >= 5 and miss.size() * 10 <= n and paid.size() * 2 <= n, "on ground that rises and falls, %d places both ways: the length within 15 in 100, %d not %s; %d of them, half at most, held to it without the house they broke" % [n, miss.size(), str(miss.slice(0, 4)), paid.size()])
	# a crater in the way
	var hole := func(S: SimState) -> void:
		WorldCrater.dig(S, SimWrap.wrap(soil + 6.0 * BH), WorldCrater.impactEnergy(1100.0, 1.0, S), S.fighters[0], "impact", 0.0, 1.0)
	var lip: Array = []
	for plow in [true, false]:
		WorldContact.PLOW = plow
		var r: Dictionary = _slid(soil, 1.5, 2, 1.0, 2.0, hole)
		lip.append([r.get("lips", -1), snappedf(float(r.get("far", -1.0)), 0.1)])
	var deep: Array = []   # what the throw's mark does to the trench on level ground, blow by blow (printed: World's to judge)
	for row in range(4):
		var two: Array = []
		for plow in [true, false]:
			WorldContact.PLOW = plow
			two.append(snappedf(float(_slid(soil, 1.5, row).get("deep", -1.0)), 0.01))
		deep.append(two)
	WorldContact.PLOW = was[4]
	print("      the trench half way, in body heights, with the throw's mark and without, X, B, level 2, level 3: %s" % str(deep))
	_ok(int(lip[0][0]) == 0 and int(lip[1][0]) > 0, "an old crater in the way: it ploughs through the side, off the ground %d times (slid %.1f bh); without the throw's mark %d times (%.1f)" % [lip[0][0], lip[0][1], lip[1][0], lip[1][1]])
	_holeRow(soil)
	# the planet's turn waits for it
	var ticks: int = int(c.turnTicks)
	var w3: Array = []
	DirSwing.setForce(1)
	DirSwing.setTipForce(1)
	for q in [[true, ticks], [true, 10], [false, ticks]]:
		c.enabled = q[0]
		c.turnTicks = q[1]
		var g: Dictionary = {"asked": -1, "word": -1, "went": -1, "stopped": -1, "said": 0}
		_slid(soil, 1.5, 2, 1.0, 2.0, Callable(), func(S2: SimState, body) -> void:
			var K = DirHorde._keeper(S2)
			if g.asked >= 0 and g.went < 0 and DirHorde._tg(K, DirFinish.F_TURN) == 0:
				g.went = S2.tick
				g.said = S2.out.feed.filter(func(l): return l.tag == "SWING tip").size() + int(S2.swing.active)
			if g.asked >= 0 and g.stopped < 0 and (body.out or body.state != "launched"):
				g.stopped = S2.tick
			if g.asked < 0 and body.jContacts > 0 and body.state == "launched" and DirFinish.sent(body):
				g.asked = S2.tick
				DirSwing._tipGo(S2, S2.fighters[0], -1)
				g.word = DirHorde._tg(K, DirFinish.F_TURN))
		w3.append(g)
	DirSwing.setForce(-1)
	DirSwing.setTipForce(-1)
	c.turnTicks = ticks
	var a3: Dictionary = w3[0]
	var b3: Dictionary = w3[1]
	_ok(a3.word > 0 and a3.stopped > a3.asked and a3.went >= a3.stopped and a3.went <= a3.stopped + 2 and a3.said > 0 and b3.went - b3.asked >= 10 and b3.went - b3.asked <= 12 and b3.stopped > b3.went and w3[2].word == 0,
		"a tip asked for under the slide waits until it has stopped, turnTicks at most (10 here), and is then asked again; with it off it doesn't wait: %s" % str(w3))
	# over a roof or the water: across as it is
	S0 = _scene(0.0, 3.0)   # (the tips above turned the planet: its roofs aren't where the scenes have them)
	var roof: float = _roofX(S0)
	var above: Array = []
	for q in [["roof", roof, _roofZ], ["water", _seaX(S0), 0.0]]:
		for h in [0.5, 3.0]:
			_zAt = float(q[2])
			var S := _scene(float(q[1]), float(h))
			_zAt = 0.0
			var two: Array = []
			for on_ in [true, false]:
				c.enabled = on_
				var p: Dictionary = DirFinish._plan(S, S.fighters[0], S.fighters[_body(S)], DirFinish.ACROSS, false, 0, 2, S.tick, 1.0)
				two.append([p.plan.ux, p.plan.uy, p.v, p.slide])
			if two[0] != two[1] or DirFinish.overGround(S, S.fighters[_body(S)]):
				above.append([q[0], h, two])
	_ok(above.is_empty(), "over a roof and over the water, two heights each: across's own line and speed, the same with it on %s" % str(above))
	# with the stick's height: level is the same to the bit; a little up, a flatter line that still slides; too high, it flies where the stick points
	var st0: bool = bool(DirFinish.cfg().line.stick.enabled)
	var flat: Array = []
	var tilts: Array = []
	c.enabled = true
	for row in [1, 2, 3]:
		var two: Array = []
		for on_ in [true, false]:
			DirFinish.cfg().line.stick.enabled = on_
			var r: Dictionary = _slid(soil, 2.0, row)
			two.append([r.vx, r.vy, r.lx, r.told])
		if two[0] != two[1]:
			flat.append([row, two])
		DirFinish.cfg().line.stick.enabled = true
		var bare := func(S: SimState) -> void:
			DirHorde._ts(S.fighters[0], DirHorde.T_ROOF, S.tick + 1)   # (no building this once: from high up a far one can be in reach)
		var r1: Dictionary = _slid(soil, 1.5, row, 1.0, 2.0, bare, Callable(), 11.25)
		var r2: Dictionary = _slid(soil, 9.0, row, 1.0, 2.0, bare, Callable(), 11.25)
		print("      the stick 11 degrees up, blow %d: from 1.5 bh %.0f degrees, %.1f + %.1f bh; from 9 bh %.0f degrees" % [row, r1.deg, r1.get("near", -1.0), r1.get("far", -1.0), r2.deg])
		if float(r1.deg) < 11.25 - 26.5 or float(r1.told[2]) != float(c.sets[c.set].bh[row]) or r1.roll > 0 or float(r1.get("far", 0.0)) < 5.0 or absf(float(r2.deg) - 11.25) > 1.5 or float(r2.told[2]) != 0.0 or r2.roll > 0 or r2.way != "across":
			tilts.append([row, snappedf(r1.deg, 0.1), r1.told, r1.roll, snappedf(r2.deg, 0.1), r2.told, r2.roll, r2.way])
	DirFinish.cfg().line.stick.enabled = st0
	_ok(flat.is_empty() and tilts.is_empty(), "a level stick slides as one at rest does, to the bit; 11 degrees up, from 1.5 bh it leaves flatter and slides, and from 9 bh it flies where the stick points, the cue saying length 0, and doesn't roll where it lands %s %s" % [str(flat.slice(0, 1)), str(tilts.slice(0, 3))])
	_settledRow(soil, places, noHouse)
	# every other way, and a charged break, the same to the bit
	var other: Array = []
	var back = DirFinish.cfg().get("sendBack", false)
	DirFinish.cfg()["sendBack"] = true
	for w in LEFT5 + [["past", -1.0, 0.0]]:
		if w[0] == "toward":
			continue
		var two: Array = []
		for on_ in [true, false]:
			c.enabled = on_
			var S := _scene(soil, 3.0)
			var r: Dictionary = _blow(S, soil, 3.0, "B", 0, float(w[1]), float(w[2]), 0)
			two.append([r.way, r.vx, r.vy])
		if two[0] != two[1]:
			other.append([w[0], two])
	DirFinish.cfg()["sendBack"] = back
	var aim = DirFinish.cfg().get("breakAim", false)
	DirFinish.cfg()["breakAim"] = true
	var br: Array = []
	for on_ in [true, false]:
		c.enabled = on_
		var r: Dictionary = _charged(soil, 2.5, 1.0, 2.0, 71, "B", 2, 1.0, 0.0)
		br.append([r.at, r.vx, r.vy])
	DirFinish.cfg()["breakAim"] = aim
	_ok(other.is_empty() and br[0] == br[1] and int(br[0][0]) >= 0, "the other five ways and a charged break toward: the same to the bit with it on %s %s" % [str(other), str(br)])
	c.enabled = was[0]
	c.set = was[1]
	WorldTrench.setOn(was[2])
	WorldTrench.setSized(was[3])
	_homeAgain()


## A player's finish never uses the strike of their own last one, whoever it was on (finish.ownLast; Combat's rule and pools, docs/combat/pending/last-strike,
## whose patch goes in first: with no brawl.last pools in recipes.json this fails).
func _ownRow() -> void:
	var c: Dictionary = DirFinish.cfg()
	var was: Array = [c.get("ownLast", false), c.get("sendBack", false)]
	c["sendBack"] = true
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var sticks: Array = LEFT5 + [["past", -1.0, 0.0]]
	var got: Array = []
	for on_ in [true, false]:
		c["ownLast"] = on_
		var again: int = 0
		var none: int = 0
		var strikes: Dictionary = {}
		var last: String = ""
		var mem: int = 0
		var pastTwice: int = 0
		var prev: String = ""
		for q in range(40):   # forty enemies in a row, each finished once, toward the most often
			var w: Array = sticks[[2, 2, 0, 2, 3, 1, 5, 4, 2, 3][q % 10]]
			var S := _scene(soil, 3.0, 1.0, 1.0, false, 200 + q)
			if mem != 0:
				DirHorde._ts(S.fighters[0], DirFinish.F_OWN, mem)
			var r: Dictionary = _blow(S, soil, 3.0, "B", 0, float(w[1]), float(w[2]), 0)
			mem = DirHorde._tg(S.fighters[0], DirFinish.F_OWN)
			if String(r.piece) == last:
				if r.way == "past" and prev == "past":
					pastTwice += 1
				else:
					again += 1
			none += 1 if String(r.piece) == "" or r.way == "" else 0
			if on_ and mem != (String(r.piece).hash() & 0x7fffffff) + 1:
				none += 1   # (it didn't come from the way's pool, or the memory didn't take it)
			last = String(r.piece)
			prev = r.way
			strikes[last] = int(strikes.get(last, 0)) + 1
		got.append([again, none, strikes, pastTwice])
	_ok(got[0][0] == 0 and got[0][1] == 0, "40 enemies finished one after another: the strike of the one before %d times (past you twice running left out: %d), none or not remembered %d: %s" % [got[0][0], got[0][3], got[0][1], str(got[0][2])])
	_ok(got[1][0] > 0, "negative control: with it off, the same strike again %d times: %s" % [got[1][0], str(got[1][2])])
	c["ownLast"] = true
	# the draw alone, two hundred in a row by every fighter with the pools
	var rows: Array = []
	var pools: Dictionary = DirRecipe.rec().pools
	for on_ in [true, false]:
		var twice: int = 0
		var n: int = 0
		var S := _scene(soil, 3.0)
		var A = S.fighters[0]
		var id0 = A.id
		for who in DirRecipe.cfg().get("recipes", {}).get("fighters", {}):
			A.id = who
			var last: String = ""
			DirHorde._ts(A, DirFinish.F_OWN, 0)
			if not (pools.get(DirRecipe.poolKey(A)) is Dictionary):
				continue
			for q in range(200):
				S.tick += 61
				var id: String = DirFinish.lastStrike(S, A, DirHorde.PIECE_POOLS[[8, 9, 8, 7, 8][q % 5]])
				n += 1
				twice += 1 if id == last or id == "" else 0
				last = id
				if on_:
					DirFinish.struck(S, A, id)
		A.id = id0
		rows.append([n, twice])
	_ok(rows[0][0] >= 400 and rows[0][1] == 0, "%d draws, 200 a fighter: the strike of the one before, or none, %d times" % rows[0])
	_ok(rows[1][1] > 0, "negative control: with nothing remembered %d of %d" % [rows[1][1], rows[1][0]])
	# after a blow that sent the body up, up goes up and away, or with finish.upAgain straight up, and its strike isn't a rising one
	var S2 := _scene(soil, 3.0)
	DirHorde._ts(S2.fighters[_body(S2)], DirHorde.T_JR, 1)
	var r2: Dictionary = _blow(S2, soil, 3.0, "B", 0, 0.0, 1.0, 0)
	var key: String = DirRecipe.poolKey(S2.fighters[0])
	var again: bool = DirFinish.upAgain(S2, S2.fighters[0])
	var across: Array = (pools[key].get("brawl.last.up.after" if again else "brawl.last.across", []) as Array).map(func(q): return String(q.id))
	_ok(r2.way == ("up" if again else "upAway") and across.has(r2.piece), "up after a rising blow: %s, thrown with %s, one of %s" % [r2.way, r2.piece, str(across)])
	# a finish that never lands leaves the memory as it was
	var S3 := _scene(soil, 3.0)
	var A3 = S3.fighters[0]
	DirHorde._ts(A3, DirFinish.F_OWN, 77)
	var M3 = S3.fighters[_body(S3)]
	var drew: String = ""
	var done: bool = false
	for t in range(40):
		var i := SimIntent.new()
		i.sig = t == 0
		if drew != "":
			M3.x = SimWrap.wrap(A3.x + 60.0 * BH)   # gone before the blow comes
		SimCore.step(S3, [i, null, null, null, null])
		if drew == "":
			drew = DirHorde.pressPiece(S3, A3)
		for e in _drain(S3):
			done = done or (e.type == "cue" and String(e.kind) in ["horde_finish", "juggle_slam"])
	_ok(drew != "" and not done and DirHorde._tg(A3, DirFinish.F_OWN) == 77, "a finish pressed with %s at a body that's gone when the blow comes: nothing is finished (%s) and the memory stays (%d)" % [drew, str(done), DirHorde._tg(A3, DirFinish.F_OWN)])
	c["ownLast"] = was[0]
	c["sendBack"] = was[1]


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
	var at: Array = []   # dry places round the planet with nothing built on them: what the planner likes hangs on where each send would come down, so no one place does on every planet
	for q in range(240):
		var x: float = SimWrap.wrap(soil + float(q) * 12347.0)
		if at.size() < 24 and not WorldTerrain.seaAt(S0, x) and WorldWater.surfaceAt(S0, x) < WorldTerrain.groundY(S0, x) and not S0.buildings.any(func(b): return absf(SimWrap.sdx(x, b.x)) < 0.5 * (b.w + b.d) + 2.0 * BH and absf(b.z) < 0.5 * (b.w + b.d) + BH):
			at.append(x)
	for on_ in [1, 0]:
		DirFinish.force = on_
		var best: float = 0.0
		var seen: int = 0
		var chose: Dictionary = {}
		for sd in range(24):
			var S := _scene(float(at[sd % at.size()]), 0.3, 1.0, 4.0, false, 40 + sd)
			var A = S.fighters[0]
			var k: int = _body(S)
			var M = S.fighters[k]
			M.hd.phase = 5
			M.state = "free"
			S.horde.felled = sd
			S.dirS.lastLaunch = ["SMASH ACROSS", "DRIVE DOWN"][sd % 2]   # (the planner's repeat penalty, so it looks further than its favourites)
			S.dirS.lastLaunch2 = ["DRIVE DOWN", "SMASH ACROSS"][sd % 2]
			for b in S.buildings:
				b.alive = false   # (none for the planner to aim at, on any planet: it looks 11,900 units round for one, and there may be no spot that clear. The next scene has them back)
			for t in S.trees:
				t.alive = false   # (and no TREE LINE, which it takes wherever trees stand)
			DirHorde._break(S, A, M, 3, 0, 3)
			for e in _drain(S):
				if e.type == "launch_plan":
					chose[e.chosen] = int(chose.get(e.chosen, 0)) + 1
				if e.type == "launch_plan" and String(e.chosen) == "UPPERCUT":
					seen += 1
					best = maxf(best, SimDetMath.hypot(M.vx, M.vy))
		v.append([seen, best])
		print("      breaks at tier 4, level 3, by the planner's choice, at %d places: %s" % [at.size(), str(chose)])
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
		var tried: int = 1
		while big and bi >= 0 and tried <= 80 and not _aimable(S0, bi):
			bi = _alongside(S0, big, bi + 1)
			tried += 1
		if big:
			print("      the taller building is number %d, the %d. tried" % [bi, tried])
		if bi >= 0:
			at = SimWrap.wrap(WorldBrunt.nearEdge(S0.buildings[bi], 1.0, 0.0) - 1.8 * BH)
		else:
			_ok(false, "no %s with a clear run on this planet" % ("taller building" if big else "front-row house"))
			continue
		var pb = S0.buildings[bi]
		var e0: float = WorldBrunt.nearEdge(pb, 1.0, 0.0)
		print("      picked: building %d, %.0f high, %.0f wide, at z %.0f, its base %.0f; ground %.0f at the run's start, %.0f at its near edge, %.0f under its middle, %.0f past it" % [bi, WorldStructures.curH(pb), pb.w, pb.z, WorldStructures.baseY(S0, pb), WorldTerrain.groundY(S0, at), WorldTerrain.groundY(S0, e0), WorldTerrain.groundY(S0, pb.x), WorldTerrain.groundY(S0, SimWrap.wrap(pb.x + pb.w))])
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


## A finish thrown into something draws its strike from the way its line goes (finish.ownLast; Combat's into-by-its-line, docs/combat/pending/last-strike): over
## 20 degrees up, over 20 down, or across. A tap and a full charge: level at towers stood on the line, and down and toward from over the houses. Only a roof takes a
## throw from above (WorldBrunt.aimDown; every aim at a wall rises, AIM_UY), and only with World's roofs on (roof.json: off here, on in Orb's state), so they're on for
## this row in both. The line is the one the blow of that level flies; within a degree of a border either strike is right.
func _intoRow() -> void:
	var c: Dictionary = DirFinish.cfg()
	var had: Array = [c.get("ownLast", false), _walls, WorldBrunt.roofOn()]
	c["ownLast"] = true
	_walls = true
	WorldBrunt.setRoof(true)
	var pools: Dictionary = DirRecipe.rec().pools
	var S0 := _scene(0.0, 3.0, 1.0, 2.0)   # (the tier the blows are thrown at)
	var throws: Array = []   # [what, x, h, face, level, the building to stand on the line or -1]
	var towers: int = 0
	var bi: int = -1
	while towers < 6:
		bi = _alongside(S0, true, bi + 1)
		if bi < 0:
			break
		towers += 1
		for gap in [1.8, 2.6]:
			for h in [2.0, 3.5]:
				for lvl in [0, 3]:
					throws.append(["level", SimWrap.wrap(WorldBrunt.nearEdge(S0.buildings[bi], 1.0, 0.0) - gap * BH), h, 1.0, lvl, bi])
	# from 4 bh over a roof and 4 bh to a side of it, both ways: those the finish can be aimed at from there, one a house for each level
	var A0 = S0.fighters[0]
	var M0 = S0.fighters[_body(S0)]
	var houses: Array = [0, 0]
	for b in S0.buildings:
		if not b.alive or not WorldBrunt.roofTarget(b):
			continue
		for lvl in [0, 3]:
			if houses[lvl / 3] >= 8:
				continue
			for hx in [1.0, -1.0]:
				M0.x = SimWrap.wrap(b.x - hx * 4.0 * BH)
				M0.y = WorldStructures.baseY(S0, b) + WorldStructures.curH(b) + 4.0 * BH
				A0.x = SimWrap.wrap(M0.x - hx * 1.2 * BH)
				A0.y = M0.y
				if WorldTerrain.seaAt(S0, M0.x) or not DirFinish._setPiece(S0, A0, M0, DirFinish.row(3, 0, lvl), -90.0 + float(c.straightDeg.upDown), -float(c.straightDeg.toward), hx).get("roof", false):
					continue
				throws.append(["down", M0.x, (M0.y - SimJuggle._surface(S0, M0.x, 1.0e6, 0.0)) / BH, hx, lvl, -1])
				houses[lvl / 3] += 1
				break
	var into: Dictionary = {"tap down": 0, "tap level": 0, "full down": 0, "full level": 0}
	var bad: Array = []
	var close: int = 0
	var acrossWrong: int = 0   # ... that a strike always from across's pool would get wrong
	var slowWrong: int = 0     # ... that a line planned without the charge would
	for t in throws:
		var lvl: int = t[4]
		var S := _scene(float(t[1]), float(t[2]), float(t[3]), 2.0)
		var z: float = 0.0
		if int(t[5]) >= 0:
			z = S.buildings[t[5]].z
			S.buildings[t[5]].z = 0.0
		var line: Array = []
		var each := func(S2: SimState, body, _r: Dictionary) -> void:
			var A = S2.fighters[0]
			if not line.is_empty() or body == null or A.hd.at == 0 or DirHorde._tg(A, DirFinish.F_PLAN) & 7 != DirFinish.INTO:
				return
			for of_ in [DirFinish.row(int(A.hd.w), DirHorde._tg(A, DirHorde.T_KDIR), lvl), DirFinish.row(int(A.hd.w), DirHorde._tg(A, DirHorde.T_KDIR), -1)]:
				var p: Dictionary = DirFinish._plan(S2, A, body, DirFinish.INTO, false, DirHorde._tg(A, DirFinish.F_B), of_, S2.tick, DirFinish._hx(A, body))
				line.append(rad_to_deg(atan2(float(p.plan.uy), absf(float(p.plan.ux)))) if int(p.way) == DirFinish.INTO else 0.0)
		var side: float = float(t[3]) * (0.7071 if t[0] == "down" else 1.0)
		var r: Dictionary = _blow(S, S.fighters[_body(S)].x, float(t[2]), "S" if lvl > 0 else "B", lvl, side, -0.7071 if t[0] == "down" else 0.0, -80, 0, each)
		if int(t[5]) >= 0:
			S.buildings[t[5]].z = z
		if String(r.said) != "into" or line.is_empty():
			continue
		var key: String = "%s %s" % ["full" if lvl > 0 else "tap", t[0]]
		into[key] += 1
		if absf(absf(float(line[0])) - 20.0) < 1.0:
			close += 1
			continue
		var from := func(deg: float) -> String: return "brawl.last.up" if deg > 20.0 else ("brawl.last.down" if deg < -20.0 else "brawl.last.across")
		var pool: String = from.call(float(line[0]))
		if not (pools[DirRecipe.poolKey(S.fighters[0])][pool] as Array).any(func(q): return String(q.id) == String(r.piece)):
			bad.append("%s, line %.0f: %s" % [key, line[0], r.piece])
		acrossWrong += 1 if pool != "brawl.last.across" else 0
		slowWrong += 1 if pool != from.call(float(line[1])) else 0
	_ok(bad.is_empty() and int(into["tap down"]) > 0 and int(into["full down"]) > 0 and int(into["tap level"]) + int(into["full level"]) > 0, "thrown into something, level at %d towers and down at %d and %d houses (a tap, a full charge), %s went in: %d with another way's strike than their line's %s (%d within a degree of a border)" % [towers, houses[0], houses[1], str(into), bad.size(), str(bad.slice(0, 6)), close])
	_ok(acrossWrong > 0, "negative control: a strike always from across's pool would be wrong for %d of them; a line planned without the charge for %d" % [acrossWrong, slowWrong])
	WorldBrunt.setRoof(had[2])
	c["ownLast"] = had[0]
	_walls = had[1]


## The first building of its kind (a house whose front is within 3 bh behind the line, or a taller one anywhere) with 2.8 bh of clear, level ground before it.
func _alongside(S0: SimState, big: bool, from: int = 0) -> int:
	for bi in range(from, S0.buildings.size()):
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


## Can a finish toward be aimed at this building, stood on the line, from 1.8 bh before it: at level 3 on a body lying down, and at level 2 on one 2 bh up? One along the ground
## needn't get as far as the wall, so it's the aimed ones that meet it.
func _aimable(S0: SimState, bi: int) -> bool:
	var at: float = SimWrap.wrap(WorldBrunt.nearEdge(S0.buildings[bi], 1.0, 0.0) - 1.8 * BH)
	var deg: float = float(DirFinish.cfg().straightDeg.toward)
	for c in [[0.0, 3, 2.0], [2.0, 2, 1.0]]:
		var S := _scene(at, float(c[0]), 1.0, float(c[2]))
		var z: float = S.buildings[bi].z
		S.buildings[bi].z = 0.0
		var p: Dictionary = DirFinish._setPiece(S, S.fighters[0], S.fighters[_body(S)], int(c[1]), -deg, deg, 1.0)
		S.buildings[bi].z = z
		if p.is_empty() or int(p.id) <= 0:   # (-1: a mountainside)
			return false
	return true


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


# ------------------------------------------------------------------------------------------------------------------------- the feel

## Another enemy, standing `dx` body heights along from the seat and `dy` over it; it does nothing.
func _other(S: SimState, dx: float, dy: float = 0.0) -> int:
	var o: int = SimHorde.seats + 1
	var A = S.fighters[0]
	SimHorde.fresh(S, o, String(SimHorde.packCfg(1).fighter), A.x, 0.0)
	var f = S.fighters[o]
	f.out = false
	SimHorde.clearBody(f.hd)
	f.hd.kind = 1
	f.hd.worth = 99.0
	f.hd.phase = 5
	f.hd.t = S.tick + 100000
	f.x = SimWrap.wrap(A.x + dx * BH)
	f.y = A.y + dy * BH
	S.horde.mark[o] = 0
	return o


## One finisher, tick by tick. play(i, t, since): the intent, by the ticks since the start and since the blow (-1 before it). The body hangs at (x, h) and the
## striker stands `gap` body heights off until the press is thrown (pin false: neither is touched). hit: the blow's tick; n and nf: the hold's ticks as the blow's
## cue and horde_finish say them; left: the tick the body leaves; starts: the seat's blows thrown after the finish, [tick, weight]; moved: the furthest either
## stood from where it was at the blow, until the body left; ran: the match clock's ticks between the two.
func _feel(S: SimState, x: float, h: float, gap: float, play: Callable, most: int = 90, pin: bool = true, each: Callable = Callable()) -> Dictionary:
	var A = S.fighters[0]
	var M = S.fighters[_body(S)]
	var r: Dictionary = {"hit": -1, "n": -1, "nf": -1, "left": -1, "way": "", "starts": [], "moved": 0.0, "ran": 0.0, "vx": 0.0, "vy": 0.0, "shots": [], "free": -1, "faced": true}
	var at: Array = []
	var clock: float = 0.0
	for t in range(most):
		var i := SimIntent.new()
		play.call(i, t, t - int(r.hit) if r.hit >= 0 else -1)
		if pin and r.hit < 0 and DirHorde.broken(M):
			_pin(S, S.fighters.find(M), x, h)
			if A.hd.at == 0:
				A.x = SimWrap.wrap(x - gap * BH)
				A.y = maxf(M.y, SimFighter.floorFor(S, A, A.x, 0.0))
				A.vx = 0.0
				A.vy = 0.0
		A.ki = 100.0
		A.hp = A.maxhp
		if each.is_valid():
			each.call(S, r, t)
		SimCore.step(S, [i, SimIntent.new() if S.fighters[1].ai == null else null, null, null, null])
		for e in _drain(S):
			if e.type == "launch" and int(e.actor) == S.fighters.find(M) and r.hit >= 0 and r.left < 0:
				r.left = t
				r.vx = M.vx
				r.vy = M.vy
			if e.type != "cue":
				continue
			match String(e.kind):
				"horde_blow":
					if int(e.actor) != 0:
						continue
					if String(e.text) == "land" and r.hit < 0:
						r.hit = t
						r.n = int(e.n)
						at = [A.x, A.y, M.x, M.y]
						clock = S.T
					elif String(e.text) == "start" and r.hit >= 0:
						r.starts.append([t, A.hd.w])
				"horde_finish":
					r.nf = int(e.n)
					r.way = String(e.text)
					r["low"] = String(e.cause) == "low"
				"juggle_slam":
					r.left = t
					r.way = "spike"
				"blast_windup", "blast_charge":
					r.shots.append(t)
		if r.hit >= 0 and (r.left < 0 or r.left == t):
			for q in [[A.x, at[0], A.y, at[1]], [M.x, at[2], M.y, at[3]]]:
				r.moved = maxf(float(r.moved), maxf(absf(SimWrap.sdx(float(q[0]), float(q[1]))), absf(float(q[2]) - float(q[3]))))
			r.ran = (S.T - clock) * 60.0
			r.faced = r.faced and (r.left == t or A.face * SimWrap.sdx(A.x, M.x) > 0.0)
		if r.left >= 0 and r.free < 0 and t > r.left and absf(SimWrap.sdx(A.x, float(at[0]))) > 0.01:
			r.free = t
	return r


## The house a finish was sent at when it was pressed is the one it's sent at when the blow lands, a few ticks later, though a nearer one stands
## outside the press's cone: from over every house of the planet's towns, both ways.
func _pieceRow() -> void:
	var wasRoof: bool = WorldBrunt.roofOn()
	WorldBrunt.setRoof(true)
	_walls = true
	var S := _scene(0.0, 3.0)
	var A = S.fighters[0]
	var M = S.fighters[_body(S)]
	var n: int = 0
	var lost: Array = [0, 0]
	var houses: Dictionary = {}
	for b in S.buildings:
		if not b.alive or not WorldBrunt.roofTarget(b):
			continue
		for up in [4.0, 7.0]:
			for hx in [1.0, -1.0]:
				M.x = SimWrap.wrap(b.x - hx * 4.0 * BH)
				M.y = WorldStructures.baseY(S, b) + WorldStructures.curH(b) + up * BH
				A.x = SimWrap.wrap(M.x - hx * 0.8 * BH)
				A.y = M.y
				var p: Dictionary = DirFinish._setPiece(S, A, M, 1, -90.0, 90.0, hx)
				if p.is_empty() or not p.get("roof", false):
					continue
				n += 1
				houses[int(p.id)] = true
				for q in range(2):   # from the same place, then from 0.1 bh lower, where the odd house is truly out of reach: that finish goes across
					M.y -= 0.1 * BH * q
					if int(DirFinish._setPiece(S, A, M, 1, -90.0, 90.0, hx, int(p.id)).get("id", 0)) != int(p.id):
						lost[q] += 1
	WorldBrunt.setRoof(wasRoof)
	_walls = false
	_ok(n >= 100 and lost[0] == 0 and lost[1] * 100 <= n, "%d sends down onto a house, %d houses, each planned again: from the same place %d lost the house they were pressed at, from 0.1 bh lower %d (at most 1 in 100)" % [n, houses.size(), lost[0], lost[1]])


## High up, the fight comes back down (finish.high): the pack's circle sinks under a player, a juggle's sends stop rising, and in whole matches two
## pads that only mash X and Y, whom today's slam used to bring down, stay near the ground. Off with the finish.
func _high() -> void:
	var c: Dictionary = DirFinish.cfg().high
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var at: Array = []
	var bad: Array = []
	for h in [float(c.fromBh) - 1.0, (float(c.fromBh) + float(c.fullBh)) * 0.5, float(c.fullBh), float(c.fullBh) + 12.0]:
		for on_ in [1, 0]:
			DirFinish.force = on_
			var S := _scene(soil, 5.0)
			var A = S.fighters[0]
			A.y = A.y - DirFinish.over(S, A) + h * BH
			var ys: Array = range(24).map(func(j): return (DirHorde._circleY(S, A, false, 2.0 * SimMathx.PI * float(j) / 24.0) - A.y) / BH)
			var sunk: float = float(c.sinkBh) * clampf((h - float(c.fromBh)) / (float(c.fullBh) - float(c.fromBh)), 0.0, 1.0) if on_ == 1 else 0.0
			var r: float = DirHorde._crowdY() / BH
			if absf(ys.max() - (r - sunk)) > 0.01 or absf(ys.min() + r + sunk) > 0.01:
				bad.append([h, on_, ys.min(), ys.max()])
			if on_ == 1:
				at.append("%.0f bh up, from %.1f to %.1f" % [h, ys.min(), ys.max()])
	DirFinish.force = 1
	_ok(bad.is_empty(), "the pack's circle round a player, bh from the player's own height: %s; with the finish off it's the circle as it was at each %s" % ["; ".join(PackedStringArray(at)), str(bad)])
	# the floor over a town: the player 5 bh over a house's roof and high over the ground beside it, every place of the pack, leaning or not
	var wasRoof: bool = WorldBrunt.roofOn()
	WorldBrunt.setRoof(true)
	var floorBh: float = float(DirHorde._rc().fold.floorBh)
	var low_: Array = []
	for over_ in [5.0, floorBh - 1.0]:
		var S := _scene(_roofX(S0), 5.0)
		var A = S.fighters[0]
		var bi: int = -1
		for q in range(S.buildings.size()):
			var b = S.buildings[q]
			if b.alive and (bi < 0 or WorldStructures.curH(b) > WorldStructures.curH(S.buildings[bi])):
				bi = q
		DirHorde._ts(A, DirHorde.T_RNEAR, bi + 1)
		var top: float = DirHorde._roofTop(S, A)
		A.y = top + over_ * BH
		for folded in [false, true]:
			var ys: Array = range(24).map(func(j): return DirHorde._circleY(S, A, folded, 2.0 * SimMathx.PI * float(j) / 24.0))
			low_.append([snappedf((ys.min() - top) / BH, 0.01), snappedf((A.y - top) / BH, 0.01), snappedf(DirFinish.over(S, A) / BH, 0.1)])
	WorldBrunt.setRoof(wasRoof)
	_ok(low_.all(func(q): return float(q[2]) > float(c.fromBh) and absf(float(q[0]) - minf(floorBh, float(q[1]))) < 0.02), "over a town no place waits lower than %.0f bh over a roof, or than a player who is lower still; [the lowest place, the player, both over the roof, the player over the ground], bh: %s" % [floorBh, str(low_)])
	var rise: Array = []
	for h in [float(c.fromBh) - 1.0, float(c.fullBh) + 4.0]:
		var S := _scene(soil, h)
		var k: int = _body(S)
		var vy: float = NAN
		for t in range(40):
			_pin(S, k, soil, h + 0.3)   # 0.3 bh over where it broke: under the juggle's own ceiling, over the high one
			var i := SimIntent.new()
			i.light = t == 0
			SimCore.step(S, [i, null, null, null, null])
			if _drain(S).any(func(e): return e.type == "cue" and String(e.kind) == "horde_juggle"):
				vy = float(S.fighters[k].jug.vy)
				break
		rise.append(vy)
	_ok(float(rise[0]) > 50.0 and absf(float(rise[1])) < 1.0, "a plain X on a juggled body low down sends it up (%.0f a second), and high up it goes level (%.0f)" % rise)
	var mids: Array = []
	for sd in [4, 1017191]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, {"horde": true, "intro": false, "juggle": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]})
		var hs: Array = []
		for t in range(3000):
			var ins: Array = []
			for s in range(2):
				S.fighters[s].hp = S.fighters[s].maxhp
				S.fighters[s].ki = maxf(S.fighters[s].ki, 60.0)
				var i := SimIntent.new()
				i.heavy = (t + 4 * s) % 50 == 0
				i.light = not i.heavy and (t + 4 * s) % 8 == 0
				ins.append(i)
			SimCore.step(S, [ins[0], ins[1], null, null, null])
			_drain(S)
			if S.horde.over != 0:
				break
			for s in range(2):
				hs.append(DirFinish.over(S, S.fighters[s]) / BH)
		hs.sort()
		mids.append(snappedf(hs[hs.size() / 2], 0.1))
		SimCore.dispose(S)
	_ok(mids.max() < 12.0, "two pads that only press X and Y fight at a middle height of %s bh in two matches (under 12; without the rule 18.7 and 14.5)" % str(mids))


## The press to the blow (finish.landing.pressTicks): a finishing B lands 12 ticks after the press or 4 after the release, a lunge's flight on top;
## with 0, or on an enemy that isn't broken, it's a plain B's.
func _quick() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var q: Dictionary = DirFinish.cfg().landing
	var was: int = int(q.pressTicks)
	var bad: Array = []
	for gap in [1.0, 2.0, 8.0]:
		var fl: int = 0
		for n in [2, 5, 20, 40]:
			var got: Array = []
			for on_ in [was, 0]:
				q.pressTicks = on_
				var S := _scene(soil, 5.0, 1.0, 1.0, false, 21, gap)
				var play := func(i: SimIntent, t: int, _since: int) -> void:
					i.sig = t == 0
					i.sigHeld = t < n
					i.my = 1.0 if t <= n + 1 else 0.0
				got.append(int(_feel(S, soil, 5.0, gap, play).hit))
			q.pressTicks = was
			if n == 2 and gap > 1.1:
				fl = int(got[1]) - n - int(DirHorde._lungeWind(3))   # (a tapped B's own flight, whatever its clock)
			var want: int = maxi(was, n + int(q.releaseTicks)) + fl
			print("      %.0f bh off, B held %d ticks: the blow lands %d ticks after the press; with the number at 0, %d" % [gap, n, got[0], got[1]])
			if int(got[0]) != want or int(got[1]) < int(got[0]) or (n < 12 and int(got[1]) == int(got[0]) and fl == 0):
				bad.append([gap, n, got, want])
	_ok(bad.is_empty(), "a finishing B lands %d ticks after its press or %d after its release, whichever is later, and a lunge's flight comes on top %s" % [was, int(q.releaseTicks), str(bad)])
	var plain: Array = []
	for on_ in [was, 0]:
		q.pressTicks = on_
		var S := _scene(soil, 5.0)
		var k: int = _body(S)
		var A = S.fighters[0]
		var o: int = _other(S, -1.0)
		S.fighters[k].out = true   # nobody broken here
		S.horde.mark[0] = o
		A.face = -1.0
		var hit: int = -1
		for t in range(60):
			var i := SimIntent.new()
			i.sig = t == 0
			i.sigHeld = t < 2
			SimCore.step(S, [i, null, null, null, null])
			for e in _drain(S):
				if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "land" and hit < 0:
					hit = t
		plain.append(hit)
	q.pressTicks = was
	_ok(plain[0] == plain[1] and int(plain[0]) > was, "B on an enemy that isn't broken keeps its own clock: %d ticks, and %d with the number at 0" % plain)


## The stop at the blow (finish.landing.stopTicks): the striker and the body stand still for the row's ticks, nothing else does, and then the body goes as it
## would have gone at once. With the list at 0 it leaves on the blow's own tick.
func _holdRow() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var c: Dictionary = DirFinish.cfg().landing
	var was: Array = c.stopTicks
	var bad: Array = []
	var seen: Dictionary = {}
	for r0 in [["X past the cap", 0], ["B tapped", 1], ["B, level 2", 2], ["B, level 3", 3]]:
		for w in LEFT5:
			var res: Array = []
			for hold in [was, [0, 0, 0, 0]]:
				c.stopTicks = hold
				var S := _scene(soil, 5.0, 1.0, 2.0, true)
				S.fighters[1].x = SimWrap.wrap(soil - 30.0 * BH)
				S.fighters[1].y = S.fighters[0].y
				if r0[1] == 0:
					DirHorde._ts(S.fighters[_body(S)], DirHorde.T_JH, int(DirHorde._jc().capBlows))
				var n: int = int(TICKS[int(r0[1])])
				var play := func(i: SimIntent, t: int, since: int) -> void:
					i.light = r0[1] == 0 and t == 0
					i.sig = r0[1] != 0 and t == 0
					i.sigHeld = r0[1] != 0 and t < n
					i.mx = float(w[1]) if t <= n + 1 else (1.0 if since >= 0 else 0.0)   # (and the stick is pushed over all through the stop)
					i.my = float(w[2]) if t <= n + 1 else 0.0
				res.append(_feel(S, soil, 5.0, 1.0, play, n + 70))
			c.stopTicks = was
			var a: Dictionary = res[0]
			var b: Dictionary = res[1]
			var want: int = int(was[int(r0[1])])
			seen[r0[0]] = int(a.left) - int(a.hit)
			var same: bool = SimDetMath.hypot(float(a.vx) - float(b.vx), float(a.vy) - float(b.vy)) <= 0.03 * SimDetMath.hypot(float(b.vx), float(b.vy)) + 0.001
			if a.hit < 0 or a.left - a.hit != want or a.n != want or (a.way != "spike" and a.nf != want) or a.moved > 0.001 or absf(float(a.ran) - want) > 0.01 or a.free != a.left + 1 or not a.faced \
					or b.hit != a.hit or b.left != b.hit or b.n != 0 or b.way != a.way or not same:
				bad.append([r0[0], w[0], a, b])
	_ok(bad.is_empty(), "20 finishes, five ways: striker and body stand still for %s ticks, the clock runs on, the striker moves off the tick after, and the body goes as it does with no stop %s" % [str(seen), str(bad.slice(0, 2))])
	var P := _scene(soil, 5.0, 1.0, 1.0, true)   # the partner beside them
	var B = P.fighters[1]
	B.x = SimWrap.wrap(soil - 6.0 * BH)
	B.y = P.fighters[0].y
	var went: Array = [0.0, 0]
	var M = P.fighters[_body(P)]
	DirHorde._ts(P.fighters[0], DirHorde.T_KDIR, 0)
	DirFinish.go(P, P.fighters[0], M, DirFinish.UP, false, 0, 3, "B", int(was[3]))
	var x0: float = B.x
	for t in range(int(was[3]) - 1):
		var i := SimIntent.new()
		i.mx = -1.0
		SimCore.step(P, [SimIntent.new(), i, null, null, null])
		_drain(P)
	went = [absf(SimWrap.sdx(B.x, x0)), DirFinish.held(M)]
	_ok(float(went[0]) > 20.0 and went[1], "the partner isn't held: %.0f units in the stop's %d ticks" % [went[0], int(was[3]) - 1])


## What's pressed in the stop is never lost: it acts on the tick the stop ends, or at its own release if that's later.
func _keptRow() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var n: int = int(DirFinish.cfg().landing.stopTicks[1])
	var tally: Dictionary = {}
	var bad: Array = []
	var flurry: bool = SimHorde.data().blow.flurry.enabled
	SimHorde.data().blow.flurry.enabled = true
	var stamped: Array = []   # an X pressed in the stop: the ticks between its press and the press the flurry counts from (0, or a steady pace lands half blows)
	for what in ["X", "Y", "B", "flick", "B held on", "X before the blow", "B then X", "a shot"]:
		tally[what] = 0
		for j in range(1, n + 1):
			var S := _scene(soil, 5.0)
			_other(S, -0.9)   # (the string steps to a body within 1.5 bh of where the blow leaves the striker)
			var hold: int = 30 if what == "B held on" else 2
			var play := func(i: SimIntent, t: int, since: int) -> void:
				i.sig = t == 0
				i.sigHeld = t < 2
				i.my = 1.0 if t <= 3 else 0.0
				if what == "X before the blow":
					i.light = t == 11 - j   # (the finishing B lands on tick 12)
					return
				if since < 0:
					return
				match what:
					"X":
						i.light = since == j
					"Y":
						i.heavy = since == j
					"B", "B held on", "B then X":
						i.sig = since == j
						i.sigHeld = since >= j and since < j + hold
						i.light = what == "B then X" and since == j + 3
					"a shot":
						i.mode = 1 if since == j else 0
						i.light = since == j
					"flick":
						i.rsStart = since == j
						i.rsHeld = since >= j and since < j + 2
						i.rsRelease = since == j + 2
						i.rsDir = SimStrikeRead.LEFT
						i.rsAim = 16
			var at: Dictionary = {}
			var each := func(S2: SimState, r2: Dictionary, t: int) -> void:
				at[t] = S2.tick
				if what == "X" and not (r2.starts as Array).is_empty() and t == int(r2.starts[0][0]) + 1:
					stamped.append(DirHorde._tg(S2.fighters[0], DirHorde.P_F) - 1 - int(at[int(r2.hit) + j + 1]))
			var r: Dictionary = _feel(S, soil, 5.0, 1.0, play, 80, true, each)
			var due: int = int(r.hit) + n
			if what in ["B", "flick", "B held on", "B then X"]:
				due = maxi(due, int(r.hit) + j + hold)
			var weight: int = {"X": 1, "Y": 2, "B": 3, "flick": 2, "B held on": 3, "X before the blow": 1, "B then X": 3, "a shot": 0}[what]
			var ok: bool = r.left == r.hit + n and (r.shots == [due] if what == "a shot" else not r.starts.is_empty() and int(r.starts[0][0]) == due and int(r.starts[0][1]) == weight)
			if what == "B then X":
				ok = ok and r.starts.size() >= 2 and int(r.starts[1][1]) == 1
			if ok:
				tally[what] += 1
			else:
				bad.append([what, j, r.hit, r.left, r.starts, r.shots])
	_ok(bad.is_empty(), "pressed on each of the stop's %d ticks, and before the blow: thrown on the tick the stop ends, or at the button's own release %s %s" % [n, str(tally), str(bad.slice(0, 4))])
	_ok(stamped.size() == n and stamped.all(func(d): return d == stamped[-1]) and absi(int(stamped[-1])) <= 1, "an X pressed in the stop counts for the flurry from its press, not from the stop's end: the ticks between, by the stop's tick, %s" % str(stamped))
	SimHorde.data().blow.flurry.enabled = flurry


## The same line within 3 in 100, and a speed at most a quarter off: with the long slide on, a finish toward gets the speed that stops it 15 bh from the striker, so it changes with where the striker is as the body goes.
func _sameLine(r: Dictionary, still: Dictionary) -> bool:
	var a: float = SimDetMath.hypot(float(r.vx), float(r.vy))
	var b: float = SimDetMath.hypot(float(still.vx), float(still.vy))
	if a <= 0.0 or b <= 0.0:
		return false
	return SimDetMath.hypot(float(r.vx) / a - float(still.vx) / b, float(r.vy) / a - float(still.vy) / b) <= 0.03 and a >= 0.75 * b and a <= 1.25 * b


## A hit on the striker ends the stop at once: the body goes on that tick, and what was pressed is thrown. A dodge or a guard frees the striker at once, the
## body goes on its own tick the way it was struck, whichever side the striker is on by then, and a hit after it changes nothing.
func _cutRow() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var n: int = int(DirFinish.cfg().landing.stopTicks[1])
	var res: Array = []
	var bad: Array = []
	for w in LEFT5:
		var still: Dictionary = {}
		for how in ["nothing", "hit", "guard", "dodge back", "dodge through", "a small hit, spoils on", "a bruiser's hit, spoils on"]:   # (horde.json spoils, docs/design/swarm.md section 3: a small blow ends nothing, a bruiser's the stop, as any did)
			DirHorde.setSpoilsForce(1 if how.ends_with("spoils on") else 0)
			var S := _scene(soil, 5.0)
			var o: int = _other(S, 1.4)
			var loose: Array = [-1]
			var play := func(i: SimIntent, t: int, since: int) -> void:
				i.sig = t == 0
				i.sigHeld = t < 2
				i.mx = float(w[1]) if t <= 3 else 0.0
				i.my = float(w[2]) if t <= 3 else 0.0
				if since < 1 or how == "nothing":
					return
				i.light = since == 1 or (since == 5 and how != "hit" and not how.ends_with("spoils on"))   # one X before the dodge or the guard, and one after
				i.guard = since >= 2 and since <= 4 and how == "guard"
				i.guardPress = since == 2 and how == "guard"
				i.dodge = since == 2 and how.begins_with("dodge")
				if how.begins_with("dodge") and since <= 4:
					i.mx = 1.0 if how == "dodge through" else -1.0
			var each := func(S2: SimState, r: Dictionary, t: int) -> void:
				if r.hit >= 0 and loose[0] < 0 and not DirFinish.holding(S2.fighters[0]):
					loose[0] = t - 1 - int(r.hit)   # (read before this tick's step: free since the tick before)
				if r.hit >= 0 and t == int(r.hit) + 4 and how == "dodge through":
					S2.fighters[0].x = SimWrap.wrap(S2.fighters[_body(S2)].x + 1.5 * BH)   # (out on the body's other side before it goes, however far a dodge takes a body)
				if r.hit >= 0 and t == int(r.hit) + 3 and how != "nothing":
					S2.fighters[o].hd.phase = 3
					S2.fighters[o].hd.at = S2.tick + 1
					S2.fighters[o].hd.kind = 2 if how.begins_with("a bruiser") else 1
			var r: Dictionary = _feel(S, soil, 5.0, 1.0, play, 60, true, each)
			var went: int = int(r.left) - int(r.hit)
			var ok: bool = r.hit >= 0
			if how == "nothing":
				still = r
				ok = ok and went == n and loose[0] == n
			elif how.begins_with("a small"):   # (the stop runs its length, and the X pressed in it is thrown as it ends)
				ok = ok and went == n and loose[0] == n and not r.starts.is_empty() and int(r.starts[0][0]) == int(r.left) and r.way == still.way
			elif how == "hit" or how.begins_with("a bruiser"):
				ok = ok and went == 3 and loose[0] == 3 and not r.starts.is_empty() and int(r.starts[0][0]) == int(r.left)
			else:   # (the X before it is off; the X after it is thrown on its own tick, but for the one who guarded: the pack blow's guard still holds them)
				ok = ok and went == n and loose[0] == 2 and (r.starts.is_empty() if how == "guard" else not r.starts.is_empty() and int(r.starts[0][0]) == int(r.hit) + 5)
				ok = ok and r.way == still.way and (_sameLine(r, still) if DirFinish.slideOn() and String(w[0]) == "toward" else SimDetMath.hypot(float(r.vx) - float(still.vx), float(r.vy) - float(still.vy)) <= 0.03 * SimDetMath.hypot(float(still.vx), float(still.vy)) + 0.001)
			if w == LEFT5[0]:
				res.append("%s: the striker free after %d, the body gone after %d" % [how, loose[0], went])
			if not ok:
				bad.append([w[0], how, loose[0], went, r.way, r.starts, r.vx, r.vy, still.get("vx"), still.get("vy")])
	DirHorde.setSpoilsForce(-1)
	_ok(bad.is_empty(), "a hit, a guard and a dodge in the stop, five ways (%s) %s" % ["; ".join(PackedStringArray(res)), str(bad.slice(0, 5))])


## In the stop the body is nobody's: the partner's X, Y and B, pressed on any tick before it or in it, never meet it, and a shot changes nothing (it bursts
## on it and counts for nothing, as on any sent body): it stands, and it goes as it does with no partner. Its time to be counted down starts as it goes.
func _nobody() -> void:
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var n: int = int(DirFinish.cfg().landing.stopTicks[1])
	var met: Array = []
	var stops: int = 0
	var swung: Dictionary = {}   # the partner's blows thrown at the body, by how each ended
	for w in [LEFT5[0], LEFT5[4]]:
		var alone: Array = []
		for what in ["nothing", "X", "Y", "B", "shot", "big shot"]:
			for j in (range(-10, n + 12, 2) if what != "nothing" else [0]):
				var S := _scene(soil, 5.0, 1.0, 1.0, true)
				var A = S.fighters[0]
				var P = S.fighters[1]
				var k: int = _body(S)
				var M = S.fighters[k]
				S.horde.mark[1] = k
				var hit: int = -1
				var left: int = -1
				var was_at: bool = false
				var as_hit: Array = []
				var went: Array = []
				for t in range(50):
					if hit < 0:
						_pin(S, k, soil, 5.0)
					if hit < 0 and P.hd.at == 0:
						P.x = SimWrap.wrap(soil + 1.0 * BH)
						P.y = M.y
						P.face = -1.0
					P.ki = 100.0
					P.hp = P.maxhp
					var a := SimIntent.new()
					a.sig = t == 0
					a.sigHeld = t < 2
					a.mx = float(w[1]) if t <= 3 else 0.0
					a.my = float(w[2]) if t <= 3 else 0.0
					var b := SimIntent.new()
					b.mode = 1 if what.ends_with("shot") else 0
					b.light = what in ["X", "shot"] and t == j + 12
					b.heavy = what in ["Y", "big shot"] and t == j + 12
					b.sig = what == "B" and t == j + 12
					b.sigHeld = what == "B" and t >= j + 12 and t < j + 14
					SimCore.step(S, [a, b, null, null, null])
					var at: bool = P.hd.at != 0 and DirHorde._blowBody(S, P) == M
					for e in _drain(S):
						if e.type == "cue" and String(e.kind) == "horde_blow" and int(e.actor) == 1 and hit >= 0 and String(e.text) in ["land", "whiff"]:
							var how: String = "%s %s%s" % [what, e.text, "" if was_at else " on another"]
							swung[how] = int(swung.get(how, 0)) + 1
							if was_at and String(e.text) == "land":
								met.append([w[0], what, j, t - hit, left - hit])
						if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "land" and int(e.actor) == 0 and hit < 0:
							hit = t
						elif hit >= 0 and left < 0 and ((e.type == "launch" and int(e.actor) == k) or (e.type == "cue" and String(e.kind) == "juggle_slam")):
							left = t
							went = [M.vx, M.vy]
						elif e.type == "shot_hit" and int(e.victim) == k and hit >= 0 and left < 0:
							swung["%s bursts" % what] = int(swung.get("%s bursts" % what, 0)) + 1
					was_at = at
					if hit >= 0 and DirFinish.held(M):
						var now: Array = [M.hd.worth, M.x, M.y, M.hd.phase, DirHorde._tg(M, DirHorde.T_JH)]
						if t > hit and now != as_hit:
							met.append([w[0], what, j, t - hit, as_hit, now])
						as_hit = now
				stops += 1 if hit >= 0 and left == hit + n else 0
				if what == "nothing":
					alone = went
				if hit < 0 or left != hit + n or went != alone:
					met.append([w[0], what, j, "left after", left - hit, went, alone])
	_ok(met.is_empty() and stops >= 60, "the partner's X, Y, B and shots, pressed from 10 ticks before the blow to after the stop: in %d stops none moved the body or changed its send %s %s" % [stops, str(swung), str(met.slice(0, 5))])
	var down: Array = []
	for stop in [n, 0]:
		var was: Array = DirFinish.cfg().landing.stopTicks
		DirFinish.cfg().landing.stopTicks = [stop, stop, stop, stop]
		var S := _scene(soil, 5.0)
		var k: int = _body(S)
		var M = S.fighters[k]
		var went: int = -1
		var gone: int = -1
		DirHorde._ts(S.fighters[0], DirHorde.T_KDIR, 0)
		DirFinish.go(S, S.fighters[0], M, DirFinish.UP, false, 0, 1, "B", stop)
		for t in range(300):
			if M.state == "launched":
				went = t if went < 0 else went
				M.y = maxf(M.y, SimJuggle._surface(S, M.x, 1.0e6, M.z) + 4.0 * BH)   # it never comes down
				M.vy = maxf(M.vy, 0.0)
			if gone < 0 and (M.out or not DirFinish.sent(M)):
				gone = t
				break
			SimCore.step(S, [SimIntent.new(), null, null, null, null])
			_drain(S)
		DirFinish.cfg().landing.stopTicks = was
		down.append([went, gone])
	_ok(int(down[0][1]) - int(down[0][0]) == int(down[1][1]) - int(down[1][0]) and int(down[0][0]) - int(down[1][0]) == n, "a body that never comes to rest is counted down as long after it goes, held or not: [gone, counted] %s" % str(down))


## Online, a late input takes the match back into a finish: from a snapshot on every tick, before the press to after the send, the same inputs give the same match.
func _rewind() -> void:
	DirHorde.setSpoilsForce(0)   # (one of them is cut short by a small enemy's hit: with horde.json spoils on it isn't)
	var S0 := _scene(0.0, 3.0)
	var soil: float = _soilX(S0)
	var bad: Array = []
	var n: int = 0
	var inside: int = 0
	for c in [["up, X in the stop", 2, 0.0, 1.0, "X"], ["across at level 2, B in the stop", 32, 1.0, 0.0, "B"], ["the spike, a flick in the stop", 2, 0.0, -1.0, "flick"], ["down and away, cut short by a hit", 2, 1.0, -1.0, "hit"], ["up and away, a dodge in the stop", 2, 1.0, 1.0, "dodge"]]:
		var S := _scene(soil, 5.0, 1.0, 1.0, false, 21, 1.0)
		var o: int = _other(S, -1.3 if c[4] != "hit" else 1.4)
		if c[4] == "hit":
			S.fighters[o].hd.phase = 3
			S.fighters[o].hd.at = S.tick + 17
		var last: int = int(c[1]) + 40
		var said: Array = []
		var make := func(t: int) -> SimIntent:
			var i := SimIntent.new()
			i.sig = t == 0 or (c[4] == "B" and t == int(c[1]) + 7)
			i.sigHeld = t < int(c[1]) or (c[4] == "B" and t >= int(c[1]) + 7 and t < int(c[1]) + 10)
			i.mx = float(c[2]) if t <= int(c[1]) + 1 else 0.0
			i.my = float(c[3]) if t <= int(c[1]) + 1 else 0.0
			i.light = c[4] == "X" and t == 15
			i.dodge = c[4] == "dodge" and t == 15
			if c[4] == "flick" and t >= 14 and t <= 16:
				i.rsStart = t == 14
				i.rsHeld = t < 16
				i.rsRelease = t == 16
				i.rsDir = SimStrikeRead.LEFT
				i.rsAim = 16
			return i
		var snaps: Array = []
		var held: Array = []
		for t in range(last):
			snaps.append(NetSnapshot.take(S))
			held.append(DirFinish.holding(S.fighters[0]))
			SimCore.step(S, [make.call(t), null, null, null, null])
			for e in _drain(S):
				if e.type == "cue" and String(e.kind) in ["horde_finish", "juggle_slam"]:
					said.append([t, e.kind])
		var want: String = str(SimHash.stateHash(S))
		for t in range(last):
			NetSnapshot.restore(S, snaps[t])
			for u in range(t, last):
				SimCore.step(S, [make.call(u), null, null, null, null])
				_drain(S)
			n += 1
			inside += 1 if held[t] else 0
			if str(SimHash.stateHash(S)) != want:
				bad.append([c[0], t])
		if said.is_empty() or not held.has(true):
			bad.append([c[0], "no finish, or no stop", said])
	_ok(bad.is_empty() and inside >= 20, "taken back to each of %d ticks round five finishes, %d of them inside the stop, and played again: the same match every time %s" % [n, inside, str(bad.slice(0, 6))])
