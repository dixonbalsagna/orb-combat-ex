extends SceneTree
## Pile-On: flying after the one you sent (Game Design, docs/design/chase-in-pile-on.md; sim/director/pile_chase.gd). Every row is staged from one saved moment on open soil: a
## broken enemy in the air, one finishing B, and the presses after it. A row that needs a rule is shown to fail without it (its "control").
##   godot --headless --path . --script res://sim/director/tools/pile_chase_check.gd [-- --planet=7 --old --only=flies,wait,...] (--old: the first kind of planet)
## Ends on the verdict line.

const BH: float = 75.0
const PLAYS: Dictionary = {"horde": true, "intro": false, "planetSize": "big", "touch": 2, "planetGen": 3, "juggle": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}

var failed: int = 0
var planet: int = 7
var old: bool = false   # the first kind of planet
var only: Array = []
const FARS: Array = [4.0, 3.0, 5.0, 6.0, 8.0, 10.0]   # body heights past a house, where the enemy starts
const AWAY: float = 1200.0   # units a second: 20 a tick, the slowest a thrown enemy flew in the air (three free throws, 29 December)
const UP: float = 500.0      # units a second: over a second in the air from 1.5 body heights up

var _soil: float = 0.0
var _seen: Array = [0, 0, 0]   # houses standing, on the line and tall enough, with both places clear (the last search)
var _starts: int = 0   # every chase in every run, and how they ended
var _ends: int = 0
var _up: int = 1   # how many of the wave are left in a scene: with one, no place fills again and nobody else comes
var _hang: bool = true   # the broken body hangs fresh until the first blow (finish_check's _pin)
var _said: int = 0
var _base: Dictionary = {}


func _init() -> void:
	WorldPin.oldOpening()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a.begins_with("--planet="):
			planet = int(a.substr(9))
		elif a == "--old":
			old = true
	DirFinish.force = 1
	DirHorde.setChargeForce(1)
	DirInterrupt.data().target.enabled = true   # the kept target, as Orb plays it
	DirPileChase.force = 1
	DirBeamMove.setStrikeForce(1)
	var flat: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(_scene(0.0, 3.0), 0.0)
	_ok(flat.ok, String(flat.why))
	if flat.ok:
		_soil = float(flat.x)
		for r in [["stage", _stage], ["flies", _flies], ["wait", _wait], ["once", _once], ["crowd", _crowd], ["else", _elsewhere], ["slide", _slide], ["aim", _aim], ["break", _break], ["dodge", _dodge], ["owed", _owed], ["lent", _lent], ["late", _late], ["edge", _edge], ["long", _long], ["fast", _fast], ["own", _own], ["last", _last], ["off", _off]]:
			if only.is_empty() or only.has(r[0]):
				print("-- " + r[0])
				(r[1] as Callable).call()
	_ok(_starts > 0 and _starts == _ends, "every chase that started ended in one line: %d started, %d met, missed or called off" % [_starts, _ends])
	DirFinish.force = -1
	DirHorde.setChargeForce(-1)
	DirPileChase.force = -1
	DirBeamMove.setStrikeForce(-1)
	print("PILE CHASE: planet %d (%s), chase forced on, finish and charge forced on; every other switch as the data has it" % [planet, "the first kind" if old else "the new kind"])
	print("PILE CHASE: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _ok(good: bool, what: String) -> void:
	print(("ok    " if good else "FAIL  ") + what)
	if not good:
		failed += 1


# --------------------------------------------------------------------------------------------------------------------------- staging

## Seat 0 beside one enemy h body heights up at x, broken already or fresh with `worth` toughness left. two: the partner is there too, far off.
func _scene(x: float, h: float, broke: bool = true, two: bool = false, worth: float = 1.0) -> SimState:
	if not _base.has(two):
		var B := SimCore.createSim()
		var set_: Dictionary = PLAYS.duplicate(true).merged({"planet": planet}, true)
		if old:
			set_.erase("planetGen")
			set_.erase("planetSize")
		SimCore.newMatch(B, 21, {"p1": false, "p2": not two}, set_)
		for _t in range(40):
			SimCore.step(B, [SimIntent.new(), SimIntent.new() if two else null, null, null, null])
		_base[two] = [B, NetSnapshot.take(B)]
	var S: SimState = _base[two][0]
	NetSnapshot.restore(S, _base[two][1])
	SimConst.setPlanet(S.planetNC)
	SimConst.setArena(S.arenaCols)
	WorldBiomes.planetCols = S.planetCols
	WorldBiomes.fineCols = S.fineCols
	WorldClimate.curGen = S.planetGen
	WorldBiomes.worldId = S.worldId
	SimField.bindStep(S)
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = _up
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 1000000   # nobody swings
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		if not S.fighters[k].out:
			DirHorde._away(S, k, "check")
		S.fighters[k].hd.t = S.tick + 1000000   # no place refills
	var A = S.fighters[0]
	A.x = SimWrap.wrap(x - 1.2 * BH)
	A.z = 0.0
	A.y = SimJuggle._surface(S, x, 1.0e6, 0.0) + h * BH
	A.face = 1.0
	A.state = "free"
	A.rush = null
	A.vx = 0.0
	A.vy = 0.0
	A.tier = 1.0
	A.power = 50.0
	A.ki = 100.0
	S.fighters[1].x = SimWrap.wrap(x + 0.5 * SimConst.W)
	var M = S.fighters[_enemy(S, 0, 1.2, 0.0, worth)]
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	if broke:
		DirHorde._break(S, A, M, 1, 0)
		for k in range(SimHorde.seats, S.fighters.size()):
			if _hang and DirHorde.broken(S.fighters[k]):
				_fresh(S, S.fighters[k])
	S.out.fx.clear()
	S.out.feed.clear()
	return S


## An enemy in place n, dx and dy body heights from seat 0, reeling where it is and never swinging.
func _enemy(S: SimState, n: int, dx: float, dy: float, worth: float = 99.0) -> int:
	var k: int = SimHorde.seats + n
	var A = S.fighters[0]
	SimHorde.fresh(S, k, String(SimHorde.packCfg(1).fighter), A.x, 0.0)
	var f = S.fighters[k]
	f.out = false
	SimHorde.clearBody(f.hd)
	f.hd.kind = 1
	f.hd.worth = worth
	f.hd.phase = 5
	f.hd.t = S.tick + 100000
	f.x = SimWrap.wrap(A.x + dx * BH)
	f.y = A.y + dy * BH
	f.z = 0.0
	S.horde.mark[k] = 0
	return k


## The broken body hangs where it is, open to a blow, as if it had broken just now.
func _fresh(S: SimState, M) -> void:
	var rose: int = DirHorde._tg(M, DirHorde.T_JR)
	SimJuggle.send(S, M, 0.0, 1.0)
	M.vx = 0.0
	M.vy = 0.0
	DirHorde._ts(M, DirHorde.T_JS, S.tick + 1)
	DirHorde._ts(M, DirHorde.T_J0, S.tick + 1)
	DirHorde._ts(M, DirHorde.T_JR, rose)
	DirHorde._ts(M, DirHorde.T_JOK, 1)


func _press(i: SimIntent, b: String) -> void:
	match b:
		"X":
			i.light = true
		"Y":
			i.heavy = true
		"B":
			i.sig = true


## Plays from the scene: the first press is `first` with the stick at (sx, sy). play(t, since) gives [stick x, stick y, the button pressed on this tick or ""] from the tick after the
## blow landed on, since: the ticks since the body left, -1 while it's held. The body hangs where it is until that blow.
func _run(S: SimState, first: String, sx: float, sy: float, play: Callable, most: int = 230, lock: Callable = Callable()) -> Dictionary:
	var A = S.fighters[0]
	var body = S.fighters[SimHorde.seats]
	for f in S.fighters:
		if DirHorde.broken(f):
			body = f
	var x0: float = body.x
	var y0: float = body.y
	var r: Dictionary = {"blow": -1, "left": -1, "starts": [], "catches": [], "after": [], "hits": [], "others": 0, "air": 0, "miss": 0, "step": 0.0, "jerk": 0.0, "ticks": 0, "way": [], "felled": S.horde.felled, "body": body, "deg": 999.0, "v": 0.0, "owed": [], "off": [], "why": [], "kinds": [], "cues": [], "whom": [], "slid": false}
	var px: float = A.x
	var py: float = A.y
	var was: float = 0.0   # the last tick's step: a flight's first one is measured from it
	for t in range(90 + most):
		var i := SimIntent.new()
		if r.blow < 0:
			i.mx = sx
			i.my = sy
			if t == 0:
				_press(i, first)
			body.x = x0
			body.y = y0
			body.vx = 0.0
			body.vy = 0.0
			if _hang and DirHorde.broken(body) and not DirFinish.held(body):
				_fresh(S, body)
		else:
			var p: Array = play.call(S.tick - int(r.blow), (S.tick - int(r.left)) if r.left >= 0 else -1)
			i.mx = p[0]
			i.my = p[1]
			_press(i, String(p[2]))
			if p.size() > 3:
				i.dodge = p[3]
		A.hp = A.maxhp
		A.ki = 100.0
		if lock.is_valid():
			lock.call(S)
			px = A.x   # (what the lock moved isn't a step)
			py = A.y
		var fl: bool = DirPileChase.flying(A)
		var lim: float = DirPileChase.limit(A)
		var at: int = S.tick
		SimCore.step(S, [i, SimIntent.new() if S.fighters[1].ai == null else null, null, null, null])
		var st: float = SimDetMath.hypot(SimWrap.sdx(px, A.x), A.y - py)
		px = A.x
		py = A.y
		if fl:
			r.ticks += 1
			r.step = maxf(r.step, st)
			r.past = maxf(float(r.get("past", -INF)), st - lim)   # how far its longest step went past the flight's own limit
			r.top = lim
			r.jerk = maxf(r.jerk, absf(st - was))
			r.v = maxf(r.v, SimDetMath.hypot(body.vx, body.vy) * SimConst.DT)
		was = st
		if r.left >= 0 and not body.out and DirPileChase.slides(S, body):
			r.slid = true
		for e in S.out.fx:
			if e.type == "launch" and S.fighters[int(e.actor)] == body and r.blow >= 0 and (r.left < 0 or not r.after.is_empty()):
				if r.left < 0:
					r.left = at
				elif r.deg > 900.0:
					r.deg = rad_to_deg(atan2(body.vy, absf(body.vx)))
			if e.type == "damage" and int(e.attacker) == 0 and r.left >= 0 and at > int(r.left) and float(e.amount) > 0.0:
				if S.fighters[int(e.victim)] == body:
					r.hits.append(at - int(r.left))
				else:
					r.others += 1 if String(e.kind) in ["light", "medium", "heavy"] else 0   # (the player's own blow; a flying body's says impact)
					r.whom.append("%s after %d" % [String(e.kind), at - int(r.left)])
			if e.type == "launch" or (e.type == "cue" and String(e.kind).begins_with("horde_")):
				if (r.cues as Array).size() < 14:
					r.cues.append("%d %s %s %s %d" % [t, e.type if e.type == "launch" else String(e.kind), String(e.text), String(e.source), int(e.actor)])
			if e.type != "cue":
				continue
			var who: int = int(e.actor)
			match String(e.kind):
				"horde_finish":
					if S.fighters[who] == body:
						if String(e.source) == DirPileChase.AGAIN:
							r.after.append(at)
						elif r.blow < 0:
							r.blow = at
							if int(e.n) == 0:
								r.left = at
				"horde_break":
					if S.fighters[who] == body:
						r.blow = at
						r.left = at
				"horde_chase":
					match String(e.text):
						"start":
							r.starts.append(at)
							r.kinds.append(String(e.source))
							r.n = int(e.n)
						"catch":
							r.catches.append(int(e.n))
						"miss":
							r.miss += 1
							r.why.append(String(e.source))
						"off":
							r.off.append(String(e.source))
						"owed":
							r.owed.append([at, String(e.source), who])
				"horde_blow":
					if who == 0 and r.blow >= 0 and at > int(r.blow) and String(e.text) == "air":
						r.air += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if r.blow >= 0 and at - int(r.blow) > most:
			break
	r.fell = S.horde.felled - int(r.felled)
	if (r.blow < 0 or r.left < 0) and _said < 6:
		_said += 1
		print("      the first blow never sent it (blow %d, left %d; the body at %s): %s" % [r.blow, r.left, body.state, r.cues])
	_starts += r.starts.size()
	_ends += r.catches.size() + int(r.miss) + r.off.size()
	return r


## Presses b once, `at` ticks after the body left, the stick at (sx, sy) all the way.
func _once_at(b: String, at: int, sx: float, sy: float) -> Callable:
	return func(_t: int, since: int) -> Array: return [sx, sy, b if since == at else ""]


func _mash(b: String, every: int, sx: float, sy: float) -> Callable:
	return func(t: int, _since: int) -> Array: return [sx, sy, b if t % every == 1 else ""]


# ------------------------------------------------------------------------------------------------------------------------------ rows

## Does the first B send the body at all? Every row after a last hit stands on it. The first line is the scene the rows use; the others say which part of it counts.
func _stage() -> void:
	for v in [[true, 1, 1], [false, 1, 1], [true, 5, 1], [true, 1, 0], [false, 5, 0]]:
		_hang = v[0]
		_up = v[1]
		DirBeamMove.setStrikeForce(int(v[2]))
		var r: Dictionary = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, func(_t: int, _since: int) -> Array: return [0.94, 0.34, ""], 40)
		var what: String = "hangs fresh %s, %d of the wave left, strikes %s: blow %d, left %d %s" % [v[0], v[1], v[2], r.blow, r.left, r.cues]
		if v == [true, 1, 1]:
			_ok(r.blow >= 0 and r.left >= 0, "the first B sends the enemy off: " + what)
		else:
			print("      " + what)
	_hang = true
	_up = 1
	DirBeamMove.setStrikeForce(1)


func _flies() -> void:
	var top: float = float(DirPileChase.cfg().flight.speed) * SimConst.DT
	for b in ["X", "Y", "B"]:
		for at in [2, 14, 24]:
			var r: Dictionary = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, _once_at(b, at, 0.94, 0.34))
			_ok(r.starts.size() == 1 and r.catches.size() == 1 and r.after.size() == 1 and r.miss == 0,
				"nobody else there, %s pressed %d ticks after it left, the stick still toward it: one chase, one blow (%d started, %d met, %d missed)" % [b, at, r.starts.size(), r.catches.size(), r.miss])
			if r.catches.size() == 1:
				_ok(int(r.catches[0]) >= 12, "  it met %d ticks after it left, never under 12" % int(r.catches[0]))
				_ok(r.step <= maxf(top * 1.1, r.v * 2.6), "  no step of the flight over %.0f units a tick (flight.speed and a tenth, or 2.6 times the body's own %.0f): the longest %.1f, over %d ticks" % [maxf(top * 1.1, r.v * 2.6), r.v, r.step, r.ticks])
				_ok(r.jerk <= maxf(12.0, r.v * 0.4), "  and no jump in it: from one tick's step to the next at most %.0f units, the most %.1f" % [maxf(12.0, r.v * 0.4), r.jerk])
				_ok(r.fell == 1, "  the enemy counted once: %d" % r.fell)
	DirPileChase.easeForTests = false
	DirPileChase.lastForTests = false   # (with it the limit holds these steps in too, 29 December: 7.6)
	var c: Dictionary = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, _once_at("X", 24, 0.94, 0.34))
	DirPileChase.easeForTests = true
	DirPileChase.lastForTests = true
	_ok(c.catches.size() == 1 and c.jerk > maxf(12.0, c.v * 0.4), "  control: with a lunge's even steps it does jump (%.1f, over %.0f)" % [c.jerk, maxf(12.0, c.v * 0.4)])


func _wait() -> void:
	for b in ["X", "B"]:
		var r: Dictionary = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, _mash(b, 4, 0.94, 0.34))
		_ok(r.catches.size() == 1 and int(r.catches[0]) >= 12, "%s mashed from the blow on, nobody else there: the chase meets it no sooner than 12 ticks after it left %s" % [b, r.catches])
		_ok(r.starts.size() > 0 and int(r.starts[0]) - int(r.left) <= 2, "  the press made before it left waited and flew: started %s, left %d" % [r.starts, r.left])
	DirPileChase.waitForTests = false
	var least: int = int(DirPileChase.cfg().flight.minTicks)
	DirPileChase.cfg().flight.minTicks = 4
	var c: Dictionary = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, _mash("X", 4, 0.94, 0.34))
	DirPileChase.waitForTests = true
	DirPileChase.cfg().flight.minTicks = least
	_ok(c.catches.size() > 0 and int(c.catches[0]) < 12, "  control: without the wait it's met sooner %s" % [c.catches])


func _once() -> void:
	var r: Dictionary = _run(_scene(_soil, 10.0), "B", 0.94, 0.34, _mash("X", 5, 0.94, 0.34), 200)
	_ok(r.starts.size() == 1 and r.fell == 1, "mashed on for 200 ticks: one chase for one last hit (%d), the enemy counted once (%d)" % [r.starts.size(), r.fell])


func _crowd() -> void:
	_up = 2
	var held: Callable = _once_at("X", 16, 0.94, 0.34)
	var anew: Callable = func(t: int, since: int) -> Array: return [0.0 if t < 8 else 0.94, 0.0 if t < 8 else 0.34, "X" if since == 16 else ""]
	var S: SimState = _scene(_soil, 8.0)
	_enemy(S, 1, -3.0, 0.0)
	var r: Dictionary = _run(S, "B", 0.94, 0.34, held)
	_ok(r.starts.is_empty() and r.others == 1, "somebody else could be hit and the stick is only still held from the blow: no chase, the other one is hit (%d chases, %d hits)" % [r.starts.size(), r.others])
	S = _scene(_soil, 8.0)
	_enemy(S, 1, -3.0, 0.0)
	r = _run(S, "B", 0.94, 0.34, anew)
	_ok(r.starts.size() == 1 and r.catches.size() == 1, "the stick let go and pushed toward it again: the chase (%d started, %d met)" % [r.starts.size(), r.catches.size()])
	S = _scene(_soil, 8.0)
	var e: int = _enemy(S, 1, -3.0, 0.0)
	var by: Callable = func(Q: SimState) -> void:
		if DirPileChase.mine(Q, Q.fighters[0]) != null and Q.fighters[e].hd.phase == 5:   # (once the first one is on its way: here it can't take the first B)
			Q.fighters[e].x = SimWrap.wrap(Q.fighters[0].x + 1.4 * BH)
			Q.fighters[e].y = Q.fighters[0].y + 0.4 * BH
	r = _run(S, "B", 0.94, 0.34, anew, 230, by)
	_ok(r.starts.is_empty() and r.others == 1, "an enemy within 2 bh that way comes first, whatever the stick did (%d chases, %d hits by the player; everything that hurt somebody else: %s)" % [r.starts.size(), r.others, r.whom])
	DirPileChase.askForTests = false
	S = _scene(_soil, 8.0)
	_enemy(S, 1, -3.0, 0.0)
	r = _run(S, "B", 0.94, 0.34, held)
	DirPileChase.askForTests = true
	_ok(r.starts.size() == 1, "  control: without the question whether there's anybody else, the held stick flies off (%d)" % r.starts.size())
	_up = 1


func _elsewhere() -> void:
	var r: Dictionary = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, func(_t: int, since: int) -> Array: return [-1.0, 0.0, "X" if since == 16 else ""])
	_ok(r.starts.is_empty(), "pointed somewhere else: never a chase (%d)" % r.starts.size())
	r = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, func(_t: int, since: int) -> Array: return [0.0, 0.0, "X" if since == 16 else ""])
	_ok(r.starts.size() == 1 and r.catches.size() == 1, "the stick at rest and nobody to hit: the chase (%d started, %d met)" % [r.starts.size(), r.catches.size()])


## One that slides along the ground, sent across from just over it: only a stick pushed toward it after the blow goes after it.
func _slide() -> void:
	var c: Dictionary = DirFinish.cfg().line.slide
	var was: Array = [c.enabled, WorldTrench.on(), bool(WorldTrench.data().sized.enabled)]
	c.enabled = true
	WorldTrench.setOn(true)
	WorldTrench.setSized(true)
	for v in [["still held, X once", _once_at("X", 12, 1.0, 0.0)], ["still held, X mashed", _mash("X", 4, 1.0, 0.0)], ["at rest, X mashed", _mash("X", 4, 0.0, 0.0)]]:
		var r: Dictionary = _run(_scene(_soil, 0.95), "B", 1.0, 0.0, v[1], 60)
		_ok(r.slid and r.left >= 0 and r.starts.is_empty(), "one that slides, nobody else there, the stick %s: no chase (%d; it slid: %s)" % [v[0], r.starts.size(), r.slid])
	var anew: Callable = func(t: int, since: int) -> Array: return [0.0 if t < 8 else 1.0, 0.0, "X" if since == 8 else ""]
	var a: Dictionary = _run(_scene(_soil, 0.95), "B", 1.0, 0.0, anew)
	_ok(a.slid and a.starts.size() == 1 and a.catches.size() == 1, "  the stick let go and pushed toward it again: the chase (%d started, %d met %s, ends %s %s)" % [a.starts.size(), a.catches.size(), a.catches, a.why, a.off])
	DirPileChase.slideForTests = false
	var b: Dictionary = _run(_scene(_soil, 0.95), "B", 1.0, 0.0, _once_at("X", 12, 1.0, 0.0), 60)
	DirPileChase.slideForTests = true
	_ok(b.slid and b.starts.size() == 1, "  control: without the question whether it slides, the still held stick flies after it (%d)" % b.starts.size())
	# sent through the air from too high up to slide: it flies, and carries a trench's size all the same, for where it lands. [set to this height, the player beside it as high (-1: as they are), chases, what, touched the ground, the size alone asked, whether it slides asked]
	for v in [[0.5, 0, "touched the ground and is low over it", 1, false, true], [0.5, 1, "touched the ground and is low over it, control: without the question whether it slides", 1, false, false], [-1.0, 1, "touched the ground and is bounced up high again", 1, false, true], [-1.0, 1, "is sent off high and never touched the ground", 0, false, true],
			[-1.0, 0, "is sent off high, control: the trench's size alone taken for a slide, as before", 0, true, true]]:
		DirPileChase.sizeForTests = v[4]
		DirPileChase.slideForTests = v[5]
		var S := _scene(_soil, 10.0)
		var how: Array = [-1.0, 0.0, 0.0, 0.0]
		var play: Callable = func(_t: int, since: int) -> Array:
			for k in range(SimHorde.seats, S.fighters.size()):
				var f = S.fighters[k]
				if since == 11 and not f.out and DirFinish.sent(f):
					if int(v[3]) == 1:
						f.jContacts = 1
						f.jV0 = SimDetMath.hypot(f.vx, f.vy)   # as a real first touch leaves it: without it the core holds the body still in the air (slope.speedCap)
					if float(v[0]) >= 0.0:
						f.y = SimJuggle._surface(S, f.x, 1.0e6, f.z) + float(v[0]) * BH
						S.fighters[0].y = maxf(f.y, SimJuggle._surface(S, S.fighters[0].x, 1.0e6, 0.0) + float(v[0]) * BH)
					how[0] = DirFinish.height(S, f) / BH
				if since == 12 and not f.out and DirFinish.sent(f):
					how[1] = SimDetMath.hypot(f.vx, f.vy) * SimConst.DT
					how[2] = DirBands.dist(S.fighters[0], f) / BH
					how[3] = WorldContact.trenchShare(f)
			return [0.94, 0.34, "X" if since == 12 else ""]
		var r: Dictionary = _run(S, "B", 0.94, 0.34, play, 80)
		_ok(r.starts.size() == int(v[1]) and (float(how[0]) >= 0.0 and float(how[0]) < 1.0 if float(v[0]) >= 0.0 else float(how[0]) > 2.0) and float(how[1]) > 1.0 and float(how[3]) > 0.0, "one that %s, %.1f bh up, the stick still held: %d chases (%d); at the press it flew %.0f units a tick, %.1f bh off, its trench's size %.2f" % [v[2], how[0], r.starts.size(), v[1], how[1], how[2], how[3]])
	DirPileChase.sizeForTests = false
	DirPileChase.slideForTests = true
	c.enabled = was[0]
	WorldTrench.setOn(was[1])
	WorldTrench.setSized(was[2])


func _aim() -> void:
	for a in [[0.0, 1.0, 50.0, 95.0, "up"], [0.0, -1.0, -95.0, -10.0, "down"]]:
		var r: Dictionary = _run(_scene(_soil, 10.0), "B", 0.94, 0.34, func(_t: int, since: int) -> Array: return [0.94 if since < 20 else float(a[0]), 0.34 if since < 20 else float(a[1]), "Y" if since == 16 else ""])
		_ok(r.after.size() == 1 and r.deg >= float(a[2]) and r.deg <= float(a[3]), "the stick turned %s on the way: the chase's blow sends it that way (%.0f degrees)" % [a[4], r.deg])


func _break() -> void:
	for b in ["X", "Y", "B"]:
		var r: Dictionary = _run(_scene(_soil, 8.0, false, false, 0.5), "B", 0.0, 0.0, _mash(b, 4, 0.0, 0.0))
		DirPileChase.force = 0
		var c: Dictionary = _run(_scene(_soil, 8.0, false, false, 0.5), "B", 0.0, 0.0, _mash(b, 4, 0.0, 0.0))
		DirPileChase.force = 1
		_ok(r.hits.size() > 0 and int(r.hits[0]) >= 12 and r.catches.size() >= 1, "an enemy broken by B, %s mashed after it: hit again no sooner than 12 ticks after it left %s" % [b, r.hits])
		if b == "X":
			_ok(c.hits.size() > 0 and int(c.hits[0]) < 12 and c.starts.is_empty(), "  control, the switch off: %s" % [c.hits])
		else:
			print("      the switch off: %s" % [c.hits])   # (a heavier blow takes about that long by itself)
	var on: Dictionary = _run(_scene(_soil, 8.0, false, false, 0.5), "X", 0.0, 0.0, _mash("X", 6, 0.0, 0.0))
	DirPileChase.force = 0
	var off: Dictionary = _run(_scene(_soil, 8.0, false, false, 0.5), "X", 0.0, 0.0, _mash("X", 6, 0.0, 0.0))
	DirPileChase.force = 1
	var end: int = int(on.starts[0]) - int(on.left) if not on.starts.is_empty() else 1000000
	var a: Array = on.hits.filter(func(h: int) -> bool: return h <= end)
	var b_: Array = off.hits.filter(func(h: int) -> bool: return h <= end)
	_ok(a.size() > 0 and str(a) == str(b_) and not on.kinds.has("break"), "one broken open by X: X mashed on the spot is as it was, blow for blow, up to the last hit (%s and %s; then %s)" % [a, b_, on.kinds])


func _dodge() -> void:
	var S: SimState = _scene(_soil, 8.0)
	var r: Dictionary = _run(S, "B", 0.94, 0.34, func(_t: int, since: int) -> Array: return [0.94, 0.34, "X" if since == 14 else "", since == 18])
	_ok(r.starts.size() == 1 and r.catches.is_empty() and r.off == ["dodge"] and not DirPileChase.flying(S.fighters[0]), "a dodge on the way calls it off, and it says so: no blow (%d started, %d met)" % [r.starts.size(), r.catches.size()])
	S = _scene(_soil, 8.0)
	var hit: Callable = func(Q: SimState) -> void:
		if DirPileChase.flying(Q.fighters[0]) and DirPileChase.flown(Q, Q.fighters[0]) == 5:   # (what a pack blow's flinch does to the blow in hand)
			Q.fighters[0].hd.at = 0
			Q.fighters[0].rush = null
	r = _run(S, "B", 0.94, 0.34, _once_at("X", 14, 0.94, 0.34), 230, hit)
	_ok(r.starts.size() == 1 and r.catches.is_empty() and r.off == ["hit"], "so does a blow that lands on the chaser (staged): %s" % [r.off])


## The swing a chase owes, staged: the chaser 20 bh away with a swing owed, three of the pack marked at it and ready.
func _owed() -> void:
	for two in [true, false]:
		var S: SimState = _scene(_soil, 8.0, false, two)
		var A = S.fighters[0]
		var x: float = A.x
		for n in range(3):
			var k: int = _enemy(S, n, 1.0 + n, 0.5 * n)
			S.fighters[k].hd.phase = 2
			S.fighters[k].hd.ready = 0
		for i in range(S.horde.lane.size()):
			S.horde.lane[i] = 0
		if two:
			S.fighters[1].x = SimWrap.wrap(x - 3.0 * BH)
			S.fighters[1].y = A.y
		A.x = SimWrap.wrap(x - 20.0 * BH)
		DirPileChase._s(A, DirPileChase.P_OWE, S.tick + 1)
		var said: Array = []
		var winds: Array = []
		var moved: int = -1
		for t in range(100):
			for q in range(2):
				S.fighters[q].hp = S.fighters[q].maxhp
			SimCore.step(S, [SimIntent.new(), SimIntent.new() if two else null, null, null, null])
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_chase" and String(e.text) == "owed":
					said.append(String(e.source))
					moved = int(e.actor)
				elif e.type == "cue" and String(e.kind) == "horde_wind" and int(e.actor) == moved:
					winds.append(S.fighters[moved].hd.at - S.tick)
			S.out.fx.clear()
			S.out.feed.clear()
		if two:
			_ok(said == ["partner"], "with a partner beside the pack: one enemy whose turn has come takes the partner, one only %s" % [said])
			_ok(winds.size() > 0 and int(winds[0]) >= 13, "  and it winds up from the start, in whole: %s ticks" % [winds.slice(0, 1)])
		else:
			_ok(said == ["follows"], "alone: one enemy flies after the chaser, one only %s" % [said])
			_ok(winds.size() > 0 and DirBands.dist(S.fighters[moved], A) <= 8.0 * BH, "  and winds up where the chaser is (%s ticks, %.1f bh off)" % [winds.slice(0, 1), DirBands.dist(S.fighters[moved], A) / BH])


## One lent to the partner takes one swing there and goes back, also when the partner's next turn is free on the very tick its opening ends (staged: that turn is free on every tick).
func _lent() -> void:
	for mend in [true, false]:
		DirPileChase.homeForTests = mend
		var S: SimState = _scene(_soil, 8.0, false, true)
		var A = S.fighters[0]
		var x: float = A.x
		var f = S.fighters[_enemy(S, 0, 1.0, 0.0)]
		f.hd.phase = 2
		f.hd.ready = 0
		for i in range(S.horde.lane.size()):
			S.horde.lane[i] = 0
		S.fighters[1].x = SimWrap.wrap(x - 3.0 * BH)
		S.fighters[1].y = A.y
		A.x = SimWrap.wrap(x - 20.0 * BH)
		DirPileChase._s(A, DirPileChase.P_OWE, S.tick + 1)
		var there: int = 0   # its swings at the partner
		var ended: int = 0   # the times one of them was over
		var was: int = 2
		var back: int = -1   # the ticks from its first swing's end to being the chaser's again
		var t0: int = -1
		for t in range(400):
			for q in range(2):
				S.fighters[q].hp = S.fighters[q].maxhp
			for i in range(S.horde.lane.size()):
				S.horde.lane[i] = mini(S.horde.lane[i], 0)
			SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_wind" and S.fighters[int(e.actor)] == f and S.horde.mark[int(e.actor)] == 1:
					there += 1
			if f.hd.phase == 2 and was != 2 and there > 0:
				ended += 1
				t0 = t if t0 < 0 else t0
			was = f.hd.phase
			if t0 >= 0 and back < 0 and S.horde.mark[S.fighters.find(f)] == 0:
				back = t - t0
			S.out.fx.clear()
			S.out.feed.clear()
			if back >= 0 and t - t0 > 10:
				break
		if mend:
			_ok(there == 1 and ended >= 1 and back >= 0 and back <= 1, "one lent to the partner, whose next turn is free at once: one swing there (%d), and it's the chaser's again %d ticks after it" % [there, back])
		else:
			_ok(there > 1, "  control, given back in the seats' tick alone: %d swings there" % there)
	DirPileChase.homeForTests = true


## Held up on its way, a flight is late; it never makes the time up in one step. Staged without a house (it is put back for six ticks), then with one, the enemy flying on behind it. The control makes it
## up at once, as before.
func _late() -> void:
	for mend in [true, false]:
		var h: Dictionary = {"k": 0, "x": 0.0, "y": 0.0}
		DirPileChase.limitForTests = mend
		var r: Dictionary = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, _once_at("X", 24, 0.94, 0.34), 230, func(T): _hold(T, h))
		DirPileChase.limitForTests = true
		_lateRow(mend, "held for six ticks on its way", r, [])
	_town("over a house", _lateHouse)


func _lateRow(mend: bool, how: String, r: Dictionary, more: Array) -> void:
	var past: float = float(r.get("past", -INF))
	var said: String = "%s: the longest step %.1f units, its limit %.1f, in %d ticks; %d met, %d missed %s, %d called off" % [how, r.step, float(r.get("top", 0.0)), r.ticks, r.catches.size(), r.miss, r.why, r.off.size()]
	if mend:
		_each([["one chase", r.starts.size() == 1], ["one end", r.catches.size() + r.miss + r.off.size() == 1]] + more + [["inside its limit (%.2f units past it)" % past, past <= 0.05]], said)
	else:
		_each([["one chase", r.starts.size() == 1], ["past its limit (by %.1f units)" % past, past > 1.0]], "  control, the time made up at once: " + said)


## A stage: the lowest house a chase really goes over, the enemy flying on behind it (nobody holds it). One the enemy comes down before it's reached is none.
func _lateHouse() -> bool:
	for s in _spots(_scene(_soil, 8.0), 1.0, FARS, 1.5):
		var ran: Array = _flight(s, AWAY, UP)
		var r: Dictionary = ran[0]
		if not _isOver(s, ran):
			continue
		_lateRow(true, _houseSaid(s), r, [["over the roof (%.1f body heights up)" % (ran[1].up / BH), ran[1].up > s.h], ["met", r.catches.size() == 1]])
		print("        where it was, and the enemy, every fourth tick, in body heights from the house's near face and over its foot: " + ran[1].way)
		DirPileChase.limitForTests = false
		var c: Array = _flight(s, AWAY, UP)
		DirPileChase.limitForTests = true
		_lateRow(false, _houseSaid(s), c[0], [])
		return true
	return false


## An enemy that goes up and comes down close by the far wall of a house, so the place beside it is just past the roof the chase has to cross; both ways round. The stage is the first house where the chase
## as it was never gets down to it. Then with every place beside the enemy shut: over as soon as it's at that house.
func _edge() -> void:
	for way in [1.0, -1.0]:
		_town("close by a house's far wall, flying %s" % ("right" if way > 0.0 else "left"), func() -> bool: return _edgeOne(way))
	_town("every place beside it shut", _shutOne)


func _edgeOne(way: float) -> bool:
	var parts: Array = DirHorde._c().play.besideParts
	var near_: float = float(parts[parts.size() - 1]) * DirHorde._offset() / BH + 0.01   # its nearest place is a hundredth of a body height past the house
	for s in _spots(_scene(_soil, 8.0), way, [near_], 2.5):
		for up in [UP, 350.0]:
			DirPileChase.roofForTests = false
			var c: Dictionary = _flight(s, 0.0, up)[0]
			DirPileChase.roofForTests = true
			if c.starts.size() != 1 or c.miss != 1 or String(c.why[0]) == "late":
				continue
			var ran: Array = _flight(s, 0.0, up)
			_lateRow(true, "%s, the enemy coming down %.2f body heights past its margin" % [_houseSaid(s), s.far], ran[0], [["over the roof (%.1f body heights up)" % (ran[1].up / BH), ran[1].up > s.h], ["met", ran[0].catches.size() == 1]])
			print("        where it was, and the enemy, every fourth tick, in body heights from the house's near face and over its foot: " + ran[1].way)
			print("  read    control, no further along the roof than before: %d met, %d missed %s, in %d ticks (the stage is picked by it)" % [c.catches.size(), c.miss, c.why, c.ticks])
			return true
	return false


func _shutOne() -> bool:
	var play: Dictionary = DirHorde._c().play
	var parts: Array = play.besideParts
	for s in _spots(_scene(_soil, 8.0), 1.0, [0.3], 2.5):
		play.besideParts = []
		DirPileChase.closeForTests = false
		var c: Dictionary = _flight(s, 0.0, UP)[0]
		DirPileChase.closeForTests = true
		var r: Dictionary = _flight(s, 0.0, UP)[0]
		play.besideParts = parts
		if c.starts.size() != 1 or c.miss != 1 or String(c.why[0]) == "late":
			continue
		_each([["one chase", r.starts.size() == 1], ["one miss", r.miss == 1], ["sooner than in the control, which waits for its blow's tick (%d)" % c.ticks, r.ticks < c.ticks]], "%s, every place beside the enemy shut: over after %d ticks" % [_houseSaid(s), r.ticks])
		return true
	return false


func _houseSaid(s: Dictionary) -> String:
	return "over a house of %.1f body heights (and %d more on the way)" % [s.h / BH, s.more]


func _isOver(s: Dictionary, ran: Array) -> bool:
	return ran[0].starts.size() == 1 and ran[1].up > s.h and ran[1].past > 0.0 and not (ran[0].miss == 1 and String(ran[0].why[0]) == "late")


## Runs a row that needs a house on this planet, and on others until one has a stage for it (row returns true once it has judged). None anywhere is a red of its own.
func _town(what: String, row: Callable) -> void:
	var was: Array = [planet, _soil]
	var tried: String = ""
	var got: bool = false
	for p in [was[0], 5, 9, 4, 3, 1]:
		if p != planet:
			planet = p
			_base.clear()
			var flat: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(_scene(0.0, 3.0), 0.0)
			if not flat.ok:
				tried += " planet %d: no open ground;" % p
				continue
			_soil = float(flat.x)
		got = row.call()
		tried += " planet %d: %d standing, %d on the line and tall enough, %d with a clear place before and behind;" % [p, _seen[0], _seen[1], _seen[2]]
		if got:
			break
	if planet != was[0]:
		planet = was[0]
		_soil = was[1]
		_base.clear()
	if got:
		print("  read  the stage for \"%s\":%s" % [what, tried])
	else:
		_ok(false, "%s: no stage found, so nothing is shown:%s" % [what, tried])


## A row of several conditions: it says each of them.
func _each(c: Array, what: String) -> void:
	var good: bool = true
	var t: String = ""
	for x in c:
		good = good and bool(x[1])
		t += "%s %s: %s" % [";" if t != "" else "", x[0], "yes" if bool(x[1]) else "NO"]
	_ok(good, what + " |" + t)


## Held up for good, a flight ends after flight.heldTicks in all, as a miss, and the stick steers from that tick on. Staged: the enemy hangs where it is, the chaser is put back every tick from its
## fifth to its ninetieth (with the floor under every seat's run off, which would end it sooner). The control has no such end.
func _long() -> void:
	var most: int = int(DirPileChase.cfg().flight.heldTicks)
	DirHorde.floorForTests = false
	for bound in [true, false]:
		DirPileChase.boundForTests = bound
		var h: Dictionary = {"k": 0, "x": 0.0, "y": 0.0, "bx": 0.0, "by": 0.0, "free": 0, "went": 0.0, "first": 0.0}
		var r: Dictionary = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, _once_at("X", 24, 0.94, 0.34), 230, func(T): _pin(T, h))
		DirPileChase.boundForTests = true
		if bound:
			var free_: Array = _freely(0.94, 0.34)
			_each([["one chase", r.starts.size() == 1], ["one miss", r.miss == 1], ["over at tick %d (%d)" % [r.ticks, most], r.ticks >= most - 1 and r.ticks <= most],
				["the stick moves the player on the first tick after it (%.1f units, a free one from standing %.1f)" % [h.first, free_[0]], h.first >= 0.95 * free_[0] and h.first > 0.0],
				["and as far as a free one in 10 ticks (%.0f units, a free one %.0f)" % [h.went, free_[1]], h.went >= 0.95 * free_[1]]], "held up for good")
		else:
			_ok(r.starts.size() == 1 and r.ticks > most + 10, "  control, without that end: it flies for %d ticks" % r.ticks)
	for mend in [true, false]:   # ... and one whose run is taken away late on its way, its blow put off past the bound by then
		var h: Dictionary = {"k": 0, "x": 0.0, "y": 0.0, "bx": 0.0, "by": 0.0, "free": 0, "went": 0.0, "first": 0.0, "shut": most - 5, "due": 0}
		DirPileChase.shutForTests = mend
		var r: Dictionary = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, _once_at("X", 24, 0.94, 0.34), 230, func(T): _pin(T, h))
		DirPileChase.shutForTests = true
		var said: String = "held up, its run taken away on tick %d, its blow due on tick %d by then: over on tick %d (%d at most)" % [int(h.shut), h.due, r.ticks, most]
		var c: Array = [["one chase", r.starts.size() == 1], ["the blow was due past the bound", int(h.due) > most + 1]]
		if mend:
			_each(c + [["over in time", r.ticks >= most - 1 and r.ticks <= most], ["one miss", r.miss == 1]], said)
		else:
			_each(c + [["past the bound", r.ticks > most]], "  control, the bound read only with a run, as before: " + said)
	DirHorde.floorForTests = true


## The last tick of a flight is held to its limit like any other. Staged: one tick before its blow is due, the chaser is put 4 body heights above where it was, far behind its clock. It goes no
## further than its limit, isn't set beside the enemy, misses, and goes on at the speed of that last step. The control lets the run take the whole way at once. Then over a house, enemy close behind
## it: the longest step the plan ever asks for from where the chaser stands at the end of a tick (the control's is only printed: how low the plan read depends on the house).
func _last() -> void:
	for mend in [true, false]:
		var h: Dictionary = {"k": 0, "y": 0.0, "x": 0.0, "went": 0.0, "v": -1.0, "off": 0.0}
		var S: SimState = _scene(_soil, 8.0)
		DirPileChase.lastForTests = mend
		var r: Dictionary = _run(S, "B", 0.94, 0.34, _once_at("X", 18, 0.94, 0.34), 230, func(T): _lift(T, h))
		DirPileChase.lastForTests = true
		var past: float = float(r.get("past", -INF))
		var said: String = "put 4 body heights off on the tick before its blow: it went %.1f units on the last one, its limit %.1f; %d met, %d missed; %.1f units a tick right after" % [h.went, float(r.get("top", 0.0)), r.catches.size(), r.miss, h.v]
		var c: Array = [["one chase", r.starts.size() == 1], ["it was put there", h.k >= 1]]
		if mend:
			_each(c + [["inside its limit (%.2f units past it)" % past, past <= 0.05], ["a miss", r.catches.is_empty() and r.miss == 1], ["on at its own speed", absf(float(h.v) - float(h.went)) <= 1.0]], said)
		else:
			_each(c + [["past its limit (by %.1f units)" % past, past > 1.0]], "  control, the last tick free, as before: " + said)
	_town("the plan over a roof", _lastHouse)


func _lastHouse() -> bool:
	for s in _spots(_scene(_soil, 8.0), 1.0, FARS, 1.5):
		var top: Array = [-INF, 0]
		var ran: Array = _flight(s, AWAY, UP, func(T): _asks(T, top))
		if not _isOver(s, ran):
			continue
		_each([["one chase", true], ["plans read", int(top[1]) >= 5], ["never past the limit", float(top[0]) <= 0.5], ["met", ran[0].catches.size() == 1]],
			"%s, the longest step the plan asks for: %.2f units past the limit, %d plans read; %d met %s" % [_houseSaid(s), top[0], top[1], ran[0].catches.size(), ran[0].why])
		top = [-INF, 0]
		DirPileChase.lastForTests = false
		var c: Array = _flight(s, AWAY, UP, func(T): _asks(T, top))
		DirPileChase.lastForTests = true
		print("  read    control, planned before the walls: %.2f units past the limit, %d plans read; %d met" % [top[0], top[1], c[0].catches.size()])
		return true
	return false


## Before a step: the tick before the blow, the chaser is put 4 body heights up; after that step, how far it went and how fast it is.
func _lift(S: SimState, h: Dictionary) -> void:
	var A = S.fighters[0]
	if h.k == 0 and DirPileChase.flying(A) and A.hd.at - S.tick == 1:
		A.y += 4.0 * BH
		if A.rush != null:
			A.rush.ly = maxf(A.rush.ly, A.y)   # (as the walls' lift leaves it: the core lets it down as fast as its line)
		DirPileChase._stood(A)
		h.k = 1
		h.x = A.x
		h.y = A.y
	elif h.k == 1:
		h.k = 2
		h.went = SimDetMath.hypot(SimWrap.sdx(h.x, A.x), A.y - h.y)
		h.v = SimDetMath.hypot(A.vx, A.vy) * SimConst.DT


## The step the core will take next by the run's own clock, from where the chaser stands now, against the flight's limit.
func _asks(S: SimState, top: Array) -> void:
	var A = S.fighters[0]
	if not DirPileChase.flying(A) or A.rush == null or A.rush.tgt == null or A.rush.dur <= 0.0:
		return
	var r = A.rush
	var way: float = SimDetMath.hypot(SimWrap.sdx(A.x, SimWrap.wrap(r.tgt.x + r.off)), DirHorde._endY(S, A, r.tgt, r.off) - A.y)
	top[0] = maxf(top[0], way * minf(1.0, SimConst.DT / maxf(r.end - S.T - SimConst.DT, 1.0e-9)) - DirPileChase.limit(A))
	top[1] = int(top[1]) + 1


## Never over flight.mostSpeed. Staged: as the enemy leaves, it's given a speed, and X comes some ticks later. A level 3 across at the ordinary 1.5 along the line (3,900 units a second across, 486
## up): at 18 and 20 ticks met; at 24 it's past today's leap, so no flight begins. At 4,700 (about what 1.8 gives) 36 ticks are too few: later, never faster. At 6,400 (into a house at full strength) it
## can't be met in time: none begins. The controls plan as before, where the cap decides.
func _fast() -> void:
	var top: float = DirPileChase.most()
	var held: int = int(DirPileChase.cfg().flight.heldTicks)
	var plain: int = int(DirPileChase.cfg().flight.maxTicks)
	for row in [[3900.0, 486.0, 18, "met"], [3900.0, 486.0, 20, "met"], [3900.0, 486.0, 24, "far"], [4700.0, 486.0, 12, "later"], [6400.0, 780.0, 8, "none"]]:
		for cap in [true, false]:
			if not cap and not String(row[3]) in ["later", "none"]:
				continue
			var h: Dictionary = {"done": false, "v": 0.0}
			DirPileChase.capForTests = cap
			var S: SimState = _scene(_soil, 8.0)
			var M = S.fighters[SimHorde.seats]
			for f in S.fighters:
				if DirHorde.broken(f):
					M = f
			var r: Dictionary = _run(S, "B", 0.94, 0.34, _once_at("X", row[2], 0.94, 0.34), 230, func(T): _speed(T, M, row, h))
			DirPileChase.capForTests = true
			var said: String = "left at %.0f units a tick, pressed %d ticks later: %d begun, %d met, %d missed, the longest step %.1f (%.1f at most), %d ticks" % [h.v, row[2], r.starts.size(), r.catches.size(), r.miss, r.step, top, r.ticks]
			var c: Array = [["it left that fast", h.done]]
			if not cap:
				_each(c + [["one begun", r.starts.size() == 1], ["faster than the most", r.step > top + 1.0]], "  control, the plan as before: " + said)
			elif String(row[3]) in ["far", "none"]:
				_each(c + [["none begun", r.starts.is_empty()], ["an ordinary press", r.air + r.others >= 1]], said)
			else:
				c += [["one begun", r.starts.size() == 1], ["met", r.catches.size() == 1], ["never faster", r.step <= top + 0.5], ["in %d ticks" % held, r.ticks <= held]]
				if String(row[3]) == "later":
					c.append(["later than %d ticks" % plain, r.ticks > plain])
				_each(c, said)


## ... or the player's own flat out where that's more: at power 100 only the highest form's is (section 5). A body sent at 4,700 is met sooner there, and one at 5,600 at all; the control, flight.mostSpeed
## alone, is held to 117 units a tick in every form. The third form flies slower than that itself, so nothing changes for it.
func _own() -> void:
	for row in [[4700.0, 486.0, 8, 4.0], [5600.0, 486.0, 8, 4.0], [4700.0, 486.0, 8, 3.0]]:
		var got: Array = []
		var tops: Array = []
		for own in [true, false]:
			var h: Dictionary = {"done": false, "v": 0.0}
			DirPileChase.ownForTests = own
			var S: SimState = _scene(_soil, 8.0)
			var M = S.fighters[SimHorde.seats]
			for f in S.fighters:
				if DirHorde.broken(f):
					M = f
			got.append(_run(S, "B", 0.94, 0.34, _once_at("X", row[2], 0.94, 0.34), 230, func(T): _formed(T, M, row, h)))
			S.fighters[0].tier = row[3]   # (as it stood at the press)
			S.fighters[0].power = 100.0
			tops.append(DirPileChase.most(S, S.fighters[0]))
			DirPileChase.ownForTests = true
			_ok(h.done, "it left at %.0f a second in form %d" % [row[0], int(row[3])])
		var a: Dictionary = got[0]
		var b: Dictionary = got[1]
		var plain: float = DirPileChase.most()
		var said: String = "form %d, sent at %.0f a second: %d begun, %d met, the longest step %.1f (%.1f at most), %d ticks; with 117 alone %d begun, %d met, %.1f (%.1f at most), %d ticks" % [int(row[3]), row[0], a.starts.size(), a.catches.size(), a.step, tops[0], a.ticks, b.starts.size(), b.catches.size(), b.step, tops[1], b.ticks]
		var c: Array = [["met", a.starts.size() == 1 and a.catches.size() == 1], ["never faster than its most", a.step <= float(tops[0]) + 0.5]]
		if float(row[3]) < 4.0:
			c += [["117 is its most", absf(float(tops[0]) - plain) < 0.001], ["the same without", b.ticks == a.ticks and absf(b.step - a.step) < 0.001]]
		else:
			c += [["its own flat out is more", float(tops[0]) > plain + 1.0], ["faster than 117", a.step > plain + 0.5], ["the control never", b.step <= plain + 0.5]]
			c.append(["the control later", b.starts.size() == 1 and b.ticks > a.ticks] if float(row[0]) < 5000.0 else ["the control begins none", b.starts.is_empty()])
		_each(c, said)


func _formed(S: SimState, M, row: Array, h: Dictionary) -> void:
	S.fighters[0].tier = row[3]
	S.fighters[0].power = 100.0
	_speed(S, M, row, h)


func _speed(S: SimState, M, row: Array, h: Dictionary) -> void:
	if not h.done and M.state == "launched" and DirPileChase._g(M, DirPileChase.P_AT) != 0:
		h.done = true
		M.vx = float(row[0]) * (1.0 if M.vx >= 0.0 else -1.0)
		M.vy = row[1]
		h.v = SimDetMath.hypot(M.vx, M.vy) * SimConst.DT


## A player who stands in the air and pushes the stick, no boost, nothing else going on: how far after 1 tick and after 10.
func _freely(sx: float, sy: float) -> Array:
	var S: SimState = _scene(_soil, 8.0)
	var A = S.fighters[0]
	A.vx = 0.0
	A.vy = 0.0
	var x: float = A.x
	var y: float = A.y
	var went: Array = []
	for t in range(10):
		var i := SimIntent.new()
		i.mx = sx
		i.my = sy
		SimCore.step(S, [i, SimIntent.new() if S.fighters[1].ai == null else null, null, null, null])
		went.append(SimDetMath.hypot(SimWrap.sdx(x, A.x), A.y - y))
	return [went[0], went[9]]


func _pin(S: SimState, h: Dictionary) -> void:
	var A = S.fighters[0]
	if not DirPileChase.flying(A):
		if h.k > 0 and h.free <= 10:
			if h.free == 0:
				h.x = A.x
				h.y = A.y
			h.free += 1
			h.went = SimDetMath.hypot(SimWrap.sdx(h.x, A.x), A.y - h.y)
			if h.free == 2:
				h.first = h.went
		return
	h.k += 1
	var M = A.rush.tgt if A.rush != null else h.get("m")
	if h.k == 1:
		h["m"] = M
		h.bx = M.x
		h.by = M.y
	if h.k == 5:
		h.x = A.x
		h.y = A.y
	if h.k <= 90:
		M.x = h.bx
		M.y = h.by
		M.vx = 0.0
		M.vy = 0.0
		if h.k > 5:
			A.x = h.x
			A.y = h.y
			DirPileChase._stood(A)
	if A.rush != null and h.has("shut") and DirPileChase.flown(S, A) >= int(h.shut):
		h.due = DirPileChase.flown(S, A) + A.hd.at - S.tick
		A.rush = null


## What holds it up: from its fifth tick on it is put back for six ticks.
func _hold(S: SimState, h: Dictionary) -> void:
	var A = S.fighters[0]
	if not DirPileChase.flying(A):
		return
	h.k += 1
	if h.k == 5:
		h.x = A.x
		h.y = A.y
	elif h.k > 5 and h.k <= 11:
		A.x = h.x
		A.y = h.y
		DirPileChase._stood(A)


## Houses to fly over, going the way of `way` (1 right): the lowest first, eight at most, each at least `least` body heights tall, with a clear place before it for the player and one behind it for the
## enemy, 1.5 body heights up and the first of `fars` body heights past the house's margin that's clear. b its index, near and past its faces, more the other houses between the two places.
func _spots(S: SimState, way: float, fars: Array, least: float) -> Array:
	var out: Array = []
	_seen = [0, 0, 0]
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if not b.alive:
			continue
		_seen[0] += 1
		if WorldStructures.curH(b) < least * BH or not SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
			continue
		_seen[1] += 1
		var near_: float = SimWrap.wrap(b.x + (SimBox.lo if way > 0.0 else SimBox.hi))
		var past_: float = SimWrap.wrap(b.x + (SimBox.hi if way > 0.0 else SimBox.lo))
		var foot: float = WorldStructures.baseY(S, b)
		var from_: float = -1.0
		for d in [0.5, 1.0, 2.0, 3.0, 5.0]:
			if _clear(S, SimWrap.wrap(near_ - way * d * BH), foot, 0.5):
				from_ = d
				break
		if from_ < 0.0:
			continue
		for far in fars:
			var to: float = SimWrap.wrap(past_ + way * float(far) * BH)
			if _clear(S, to, foot, 1.5):
				_seen[2] += 1
				var at: float = SimWrap.wrap(near_ - way * from_ * BH)
				var more: int = 0
				for o in WorldStructures.along(S, at, to, SimDepth.rx):
					if o != bi and S.buildings[o].alive and SimBox.span(S.buildings[o], 0.0, SimDepth.rx, SimDepth.rz):
						more += 1
				out.append({"b": bi, "h": WorldStructures.curH(b), "way": way, "near": near_, "past": past_, "foot": foot, "at": at, "to": to, "far": float(far), "more": more})
				break
	out.sort_custom(func(p, q): return p.h < q.h or (p.h == q.h and p.b < q.b))
	return out.slice(0, 8)


## One chase at that house. The player and the enemy it sent are put at their places until the chase begins; from then on the enemy flies by itself, from vx units a second away from the house and vy up.
func _flight(s: Dictionary, vx: float, vy: float, ask: Callable = Callable()) -> Array:
	var h: Dictionary = {"k": 0, "m": null, "up": -INF, "past": -INF, "way": ""}
	var r: Dictionary = _run(_scene(_soil, 8.0), "B", 0.94, 0.34, _once_at("X", 24, 0.94 * float(s.way), 0.34), 230, func(T): _flyBy(T, s, h, vx, vy, ask))
	return [r, h]


func _flyBy(S: SimState, s: Dictionary, h: Dictionary, vx: float, vy: float, ask: Callable) -> void:
	var A = S.fighters[0]
	var on_: bool = DirPileChase.flying(A)
	if h.m == null:
		for f in S.fighters:
			if f.state == "launched" and DirPileChase._g(f, DirPileChase.P_AT) != 0 and S.tick - (DirPileChase._g(f, DirPileChase.P_AT) - 1) >= 21:
				h.m = f
		if h.m == null:
			return
	if on_:
		h.k += 1
		h.up = maxf(h.up, A.y - s.foot)
		h.past = maxf(h.past, SimWrap.sdx(s.past, A.x) * s.way)
		if h.k % 4 == 1:
			h.way += " (%.2f, %.2f; %.2f, %.2f)" % [SimWrap.sdx(s.near, A.x) * s.way / BH, (A.y - s.foot) / BH, SimWrap.sdx(s.near, h.m.x) * s.way / BH, (h.m.y - s.foot) / BH]
		if ask.is_valid():
			ask.call(S)
	elif h.k == 0:
		A.x = s.at
		A.y = maxf(s.foot, SimFighter.floorFor(S, A, A.x, A.z)) + 0.5 * BH
		A.vx = 0.0
		A.vy = 0.0
		if h.m.state == "launched":
			h.m.x = s.to
			h.m.y = maxf(s.foot, SimFighter.floorFor(S, h.m, s.to, h.m.z)) + 1.5 * BH
			h.m.vx = vx * s.way
			h.m.vy = vy
			h.m.aimB = -1


## No house at x on the line, `up` body heights over the ground there (or over `foot`, the higher).
func _clear(S: SimState, x: float, foot: float, up: float) -> bool:
	return DirWalls.inside(S, x, maxf(foot, SimFighter.floorFor(S, S.fighters[0], x, 0.0)) + up * BH, 0.0) == null


func _off() -> void:
	DirPileChase.force = 0
	var S: SimState = _scene(_soil, 8.0)
	var r: Dictionary = _run(S, "B", 0.94, 0.34, _once_at("X", 16, 0.94, 0.34))
	var wrote: int = 0
	for f in S.fighters:
		for k in range(DirPileChase.P_BY, DirPileChase.P_PY + 1):
			wrote += 1 if DirPileChase._g(f, k) != 0 else 0
	DirPileChase.force = 1
	_ok(r.starts.is_empty() and r.air == 1 and wrote == 0, "the switch off: the same press is a swing at the air, as today, and nothing of the chase is written (%d in the air, %d numbers)" % [r.air, wrote])
	var a: Array = []
	for _n in range(2):
		S = _scene(_soil, 8.0)
		r = _run(S, "B", 0.94, 0.34, _mash("X", 4, 0.94, 0.34))
		a.append("%s %s %s %s" % [S.fighters[0].x, S.fighters[0].y, r.body.x, r.body.y])
	_ok(a[0] == a[1], "played twice, the same to the last bit")
