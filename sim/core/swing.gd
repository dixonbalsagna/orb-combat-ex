class_name SimSwing
extends RefCounted
## The turntable (Game Design's ring-any-angle/game-design.md, the rate law; Camera's curve, camera.md sections 2 and 5; docs/architecture/field-ground.md): the world swings round the fighters by turning the
## sim's line, S.frame, about a pivot on it. Fighters, gaps and velocities stay on the line; only the ground under them moves. The director asks (Encounter's DirSwing) and the core runs: no score here, no
## draws, no planning. Only on a field world (S.frame); with anything else this is never called and a match is the same to the bit. Runs on live ticks only: nothing moves in a hit-stop, a pause or the intro.
##
## The angle at a tick is a closed form of the swing's plan and its own clock `tau`, so frameAt(n) lands on it with nothing accumulated. The rate law slows the clock, never the curve's shape: a tick moves
## tau by 1, or by less where the sweep limits or the rise backstop ask, so a slowed swing comes down the same curve.
## Plan kinds:
##   RAMPED  a rate rising over `in` ticks, held, falling over `out`: a launch, a chase, a form's pause, a brawl; and a rest, which is a ramp with no rise
##   BLOW    a small swing with a blow to hide its start: fast start, soft landing (1 - (1 - u)^3)
##   SMOOTH  a small swing with nothing to cause it: smootherstep, since a fast start would read as a jerk
## left and deg are signed: above 0 the heading turns toward the camera (toward heading x point, Rendering's sd), as CamPlaces.turned turns.
## The rate never jumps: an ask on a running swing starts its ramp from the rate it's at, and a reversal, or a small swing, first eases the running one to rest and waits there (next*).
## A match's motion (setup.swing, "full", "slow" or "off"; Accessibility's swing-motion.md): slow caps every peak at slowRate; off refuses every ask. A setup value, so it's in the match key and the replay; a lobby crosses two players' by strongest().

const HASHED: Array = ["poseK", "layN", "layNearOn", "waterWarm", "waterSeen", "layK", "layC", "active", "rate", "left", "way", "cause", "n", "restT", "pivotHeld", "pivotX", "age", "clamps", "kind", "deg", "ticks", "rampIn", "rampOut", "ptick", "r0", "cruise", "tau", "motion", "nextDeg", "nextCause", "nextRate", "nextBlow", "nextHeld", "nextX", "nextRest"]
const RAMPED: int = 0
const BLOW: int = 1
const SMOOTH: int = 2

static var ticks: int = 0   # swing ticks stepped, for tools; never a sim input
static var sweepWhole: bool = false   # tests only: clearAngle tests every candidate on every step, as before 2026-12-21 (walls_check)
static var sweepBlind: int = 0        # tests only: 1, a building's reach taken as nothing past its point (walls_check's negative control)
static var sweepTests: int = 0        # for tools: the building tests clearAngle has asked for (its work); never a sim input
static var pairOnly: bool = false      # tests only: _pair names the first two slots, as before any number of players (turn_any_number_check's negative control)


static func data() -> Dictionary:
	return SimField.data()


## Start or replace the swing. Optional capWho (Fighter.keys) and capSpeed: the players whose ground it may not slide faster than that (capLimit). deg: signed degrees to turn. cause: "launch", "chase", "form", "brawl" or "small". Optional rate: a peak in deg/s under the cause's. Optional blow: a small swing's cause is a blow. Optional pivotX: a
## strip x held as one planet point until rest. Optional restBy: ticks from now by which it is at rest (the angle gives way, as a flight has only so much time). False if it can't run now: no field world, or a beam in the air.
static func ask(S: SimState, a: Dictionary) -> bool:
	if S.frame == null or S.swing == null or S.swing.motion == "off" or S.beams.size() > 0 or SimStage.halts(S) or float(a.get("deg", 0.0)) == 0.0 or SimRings.holds(S):   # (two rings: a rejoining ring takes only its own swing)
		return false
	if SimDir.lineHeld(S):   # a body thrown along the ground is on its way: nothing starts, and what waited for a rest goes
		return false
	var sw = S.swing
	var deg: float = float(a.deg)
	var cause: String = String(a.get("cause", "launch"))
	var way: float = 1.0 if deg > 0.0 else -1.0
	var moving: bool = sw.active and sw.rate > 0.0
	if moving and (way != sw.way or cause == "small" or sw.kind != RAMPED):   # a reversal, or a curve that starts from rest: the running one eases out, and this one waits
		sw.nextDeg = deg
		sw.nextCause = cause
		sw.nextRate = float(a.get("rate", 0.0))
		sw.nextBlow = a.get("blow", false) == true
		sw.nextHeld = a.has("pivotX")
		sw.nextX = float(a.get("pivotX", 0.0))
		sw.nextRest = S.tick + int(a.restBy) if a.has("restBy") else -1
		sw.nextMin = float(a.get("min", 0.0)) if S.wallsOn else 0.0
		if sw.rampIn > 0.0 or sw.kind != RAMPED:   # not already easing out
			rest(S, int(data().causes.get(sw.cause, data().causes.launch).out))
		return true
	if S.wallsOn:   # the walls (ADR 0015; rulings-2026-12-19.md section 5): it stops at the last angle that leaves every player, partner and rival clear of a standing building, and isn't taken below the asker's own minimum (a.min, degrees)
		var clear: float = clearAngle(S, float(a.pivotX) if a.has("pivotX") else _pivotFree(S), absf(deg), way)
		if clear < absf(deg):
			if clear <= 0.0 or clear < float(a.get("min", 0.0)):
				return false
			deg = way * clear
	var r0: float = sw.rate / 60.0 if moving else 0.0
	sw.nextDeg = 0.0
	sw.active = true
	sw.way = way
	sw.cause = cause
	sw.n += 1
	sw.restT = S.tick + int(a.restBy) if a.has("restBy") else -1
	sw.pivotHeld = a.has("pivotX")
	sw.pivotX = float(a.get("pivotX", 0.0))
	sw.capWho = PackedStringArray(a.get("capWho", PackedStringArray()))
	sw.capSpeed = float(a.get("capSpeed", 0.0))
	sw.age = 0
	_plan(sw, absf(deg), cause, a.get("blow", false) == true, float(a.get("rate", 0.0)), r0)
	if a.has("restBy") and sw.ticks > float(a.restBy):
		_plan(sw, minf(absf(deg), mostFor(float(a.restBy) / 60.0, cause)), cause, a.get("blow", false) == true, float(a.get("rate", 0.0)), r0)
	sw.left = sw.way * sw.deg
	SimFx.swingEvent(S, "swing_start", cause, deg, int(ceil(sw.ticks)))
	return true


## The peak a swing of this size may run at by its cause: the cause's, the asker's, the size ceiling, the flash governor. Degrees a second.
static func peakFor(deg: float, cause: String, rate: float = 0.0) -> float:
	var d: Dictionary = data()
	var c: Dictionary = d.small if cause == "small" else d.causes.get(cause, d.causes.launch)
	var p: float = minf(float(c.peak), float(d.flashRate))
	if rate > 0.0:
		p = minf(p, rate)
	return minf(p, float(d.small.peak) * minf(1.0, sqrt(float(d.smallSize) / maxf(deg, 0.001))))


## This match's motion: setup.swing if it's one of the three, else the data's.
static func motionOf(setup: Dictionary) -> String:
	var m: String = String(setup.get("swing", data().motion))
	return m if m == "full" or m == "slow" or m == "off" else String(data().motion)


## The strongest of two players' motion settings: a lobby's answer (the sensitive player's need outranks the other's preference).
static func strongest(a: String, b: String) -> String:
	if a == "off" or b == "off":
		return "off"
	return "slow" if a == "slow" or b == "slow" else "full"


## r0: the rate it's at now, degrees a tick: the ramp starts there.
static func _plan(sw, deg: float, cause: String, blow: bool, rate: float, r0: float = 0.0) -> void:
	var d: Dictionary = data()
	var ptick: float = peakFor(deg, cause, rate) / 60.0
	if sw.motion == "slow":
		ptick = minf(ptick, float(d.slowRate) / 60.0)
	sw.tau = 0.0
	sw.deg = deg
	sw.r0 = r0
	if cause == "small":
		sw.kind = BLOW if blow else SMOOTH
		sw.ticks = maxf(float(d.small.floorTicks), (float(d.small.blowShape) if blow else float(d.small.smoothShape)) * deg / ptick)
		return
	var c: Dictionary = d.causes.get(cause, d.causes.launch)
	var i: float = float(c["in"])
	var o: float = float(c["out"])
	sw.kind = RAMPED
	sw.rampIn = i
	sw.rampOut = o
	var ramped: float = 0.5 * (r0 + ptick) * i + 0.5 * ptick * o
	if deg < ramped:   # too short to reach its rate: the ramps alone, at the rate that makes the angle
		var p2: float = (2.0 * deg - r0 * i) / (i + o)
		sw.cruise = 0.0
		if p2 >= 0.0:
			sw.ptick = p2
			sw.ticks = i + o
		else:   # moving too fast to rise at all: only the way out
			sw.rampIn = 0.0
			sw.rampOut = 2.0 * deg / r0
			sw.ptick = r0
			sw.ticks = sw.rampOut
		return
	sw.ptick = ptick
	sw.cruise = (deg - ramped) / ptick
	sw.ticks = i + sw.cruise + o


## The largest swing a flight of flightS seconds has time for, resting by its landing: about the cause's rate less 15 degrees at a launch's (Camera's). Degrees.
static func mostFor(flightS: float, cause: String = "launch") -> float:
	var d: Dictionary = data()
	var c: Dictionary = d.causes.get(cause, d.causes.launch)
	var ptick: float = minf(float(c.peak), float(d.flashRate)) / 60.0
	var both: float = float(c["in"]) + float(c["out"])
	var t: float = flightS * 60.0
	if t <= both:
		return ptick * 0.5 * both * t / both * t / both
	return ptick * (t - 0.5 * both)


## The angle the plan has reached by its clock t, 0 to its size.
static func at(sw, t: float) -> float:
	if t <= 0.0:
		return 0.0
	if t >= sw.ticks:
		return sw.deg
	if sw.kind == BLOW:
		var v: float = 1.0 - t / sw.ticks
		return sw.deg * (1.0 - v * v * v)
	if sw.kind == SMOOTH:
		var u: float = t / sw.ticks
		return sw.deg * u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
	if t < sw.rampIn:
		var ui: float = t / sw.rampIn
		return sw.r0 * t + (sw.ptick - sw.r0) * sw.rampIn * ui * ui * ui * (1.0 - 0.5 * ui)   # the integral of smoothstep, from the rate it started at
	if t < sw.rampIn + sw.cruise:
		return 0.5 * (sw.r0 + sw.ptick) * sw.rampIn + sw.ptick * (t - sw.rampIn)
	var w: float = (sw.ticks - t) / sw.rampOut
	return sw.deg - sw.ptick * sw.rampOut * w * w * w * (1.0 - 0.5 * w)


## Is the world turning this tick? `S.swing` holds its numbers through a hit-stop, a pause and the intro, when the sim is frozen: rate and left are then stale, and this is false.
static func movingNow(S: SimState) -> bool:
	return S.swing != null and S.swing.active and S.pause.left <= 0 and SimClock.left(S) <= 0.0


## Ease to rest in `ticks_` ticks from the rate it is at now: a ramp with no rise. The angle to go becomes what that ease covers.
static func rest(S: SimState, ticks_: int) -> void:
	var sw = S.swing
	if sw == null or not sw.active:
		return
	var o: float = float(maxi(1, ticks_))
	var r: float = sw.rate / 60.0   # the rate it is really at: the law may have it under the plan's
	if r <= 0.0:
		o = 1.0   # not moving yet: nothing to ease
	sw.kind = RAMPED
	sw.rampIn = 0.0
	sw.rampOut = o
	sw.cruise = 0.0
	sw.ptick = r
	sw.ticks = o
	sw.deg = 0.5 * r * o
	sw.tau = 0.0
	sw.left = sw.way * sw.deg
	sw.restT = -1


## The running swing ends here with no ease, and what waited for its rest goes. For a tick after which the line stands still anyway: a throw's landing, whose hit-stop holds it (DirSwing.thrown).
static func halt(S: SimState) -> void:
	S.swing.nextDeg = 0.0
	if S.swing.active:
		_stop(S)


## The rate law now, no ease: the moment a fighter becomes standing (Game Design 11, an early landing). The tick does this by itself; for a director's own landing.
static func clampNow(S: SimState) -> void:
	var sw = S.swing
	if sw == null or not sw.active:
		return
	var lim: float = _limit(S, _pivot(S))
	if sw.rate > lim:
		sw.rate = lim
		sw.clamps += 1


## On the ground, or on the water's floor (Game Design's table: the floor counts).
static func _standing(S: SimState, f) -> bool:
	if _stOn:   # a swing tick before its turn: each body's answer once (the pivot, the law, the backstop and the floor's list all ask)
		var k: int = _stF.find(f)
		if k >= 0:
			return bool(_stV[k])
	var v: bool = f.state != "launched" and f.y <= SimFighter.floorFor(S, f, f.x, f.z) + 1.0
	if _stOn:
		_stF.append(f)
		_stV.append(v)
	return v


static var _stOn: bool = false   # (Performance's cause 2: nothing a swing tick does before its turn changes whether a body stands)
static var _stF: Array = []
static var _stV: Array = []


## Game Design's pivot: a standing fighter if exactly one stands, else the middle of them; a swing with an arrival keeps its point until it rests.
## The bodies a swing answers to: its pivot, its law, who stays on the floor as it turns, whose marks and poses it keeps. Every player who is in: in a Pile-On every seat that is, however
## many there are; in any other match the two it is between. (The name is older than the rule: nothing here may take it that there are two.)
static func _pair(S: SimState) -> Array:
	if S.stage != null:
		return S.fighters if S.stage.split else SimStage.bodies(S)   # (two rings, split: the fight's own pair)
	if S.hordeOn and not pairOnly:
		var seats: Array = []
		for f in S.fighters:
			if not f.out and (f.hd == null or f.hd.kind == 0):   # (a seat, not a pack body; an empty one is parked far away and out, and no body of the fight)
				seats.append(f)
		if not seats.is_empty():
			return seats
	return [S.fighters[0], S.fighters[1]]


## What the line is anchored and laid by: every player (_pair), but in a match of two fights the first two, the first fight's own, as before any number of players. That fight stays the
## one-on-one of its seed to the bit while the two are apart, so its line has to re-anchor at the ticks and points a one-on-one's would: the ground's last bit hangs on where it last did.
static func _anchorPair(S: SimState) -> Array:
	var players: Array = _pair(S)
	return players if S.stage == null else [players[0], players[1]]


## The middle of the players: of one, their place; of two, half the shorter way between them; of more, the middle of the shortest stretch of the ring that holds them all, so the
## list's order changes nothing.
static func _middle(players: Array) -> float:
	var a = players[0]
	if players.size() < 3:
		return SimWrap.wrap(a.x + SimWrap.sdx(a.x, players[players.size() - 1].x) * 0.5)
	var xs: PackedFloat64Array = PackedFloat64Array()
	for f in players:
		xs.append(SimWrap.wrap(f.x))
	xs.sort()
	var n: int = xs.size()
	var widest: float = -1.0
	var after: int = 0
	for i in range(n):
		var gap: float = (xs[i + 1] - xs[i]) if i < n - 1 else (xs[0] + SimConst.W - xs[n - 1])
		if gap > widest:
			widest = gap
			after = (i + 1) % n
	return SimWrap.wrap(xs[after] + (SimConst.W - widest) * 0.5)


static func _pivot(S: SimState) -> float:
	var sw = S.swing
	if sw.pivotHeld:
		return sw.pivotX
	return _pivotFree(S)


## The pivot with none held.
static func _pivotFree(S: SimState) -> float:
	if S.stage != null and not S.stage.split:   # (two rings, split: the pivot is the fight's own pair's)
		return SimStage.middle(S)
	var players: Array = _pair(S)
	var standers: int = 0
	var stander: float = 0.0
	for f in players:
		if _standing(S, f):
			standers += 1
			stander = f.x
	return stander if standers == 1 else _middle(players)


## The rate in deg/s the sweep limits allow at this pivot: the limit over the distance, for each player (other bodies don't slow it), and the turn's own cap on the players it names.
static func _limit(S: SimState, px: float) -> float:
	var d: Dictionary = data()
	if d.get("limitOff", false) == true:
		return 1.0e9
	var lim: float = 1.0e9
	for f in _pair(S):
		var r: float = absf(SimWrap.sdx(px, f.x))
		if r > 1.0:
			lim = minf(lim, (float(d.standingLimit) if _standing(S, f) else float(d.airborneLimit)) / r * 180.0 / SimMathx.PI)
	if S.swing != null:
		lim = minf(lim, capLimit(S, px, S.swing.capWho, S.swing.capSpeed))
	return lim


## The most a turn about px may run, degrees a second, with the ground under nobody named in `who` (Fighter.keys) sliding faster than `speed` units a second (Game Design section 18:
## 1,000, under every player but the one it turns round). Each one's distance plus one tick of their flight, as the law reads before the fighters move. Any number of names; who belongs
## on the list is the asker's business. No names, or no speed: no cap.
static func capLimit(S: SimState, px: float, who: PackedStringArray, speed: float) -> float:
	var lim: float = 1.0e9
	if who.is_empty() or speed <= 0.0:
		return lim
	for f in S.fighters:
		if f.out or not who.has(f.keys):
			continue
		var r: float = absf(SimWrap.sdx(px, f.x)) + absf(f.vx) * SimConst.DT
		if r > 1.0:
			lim = minf(lim, speed / r * 180.0 / SimMathx.PI)
	return lim


## One live tick, before the fighters act: the clock moves by what the law allows, and the line turns about the pivot by what the plan says for that clock.
static func tick(S: SimState) -> void:
	var sw = S.swing
	if sw == null or S.frame == null:
		return
	if not sw.active:
		_anchorAtRest(S)
		if sw.layK >= 0:
			_layMarks(S)
		if sw.poseK >= 0:
			_posesFar(S)
		return
	sw.poseK = -1   # a swing again: its rest poses them all from the start
	sw.layK = -1   # a swing again: the line is moving, and its rest lays them from the start
	ticks += 1
	sw.age += 1
	if (S.beams.size() > 0 or SimStage.halts(S)) and (sw.rampIn > 0.0 or sw.kind != RAMPED):   # a beam: to rest, on a launch's way out (a rest already running has no ramp in)
		rest(S, int(data().causes.launch.out))
	elif sw.restT >= 0 and sw.ticks - sw.tau > float(sw.restT - S.tick + 1):   # the law slowed it, and it's due at rest sooner than the plan ends (this tick counts: an ask's tick numbers restBy from the one before its first)
		rest(S, maxi(1, sw.restT - S.tick + 1))
	_stOn = true   # each body's standing read once until the turn
	_stF.clear()
	_stV.clear()
	var px: float = _pivot(S)
	var deg1: float = at(sw, sw.tau + 1.0) - at(sw, sw.tau)   # the plan's next tick, degrees
	var want: float = deg1 * 60.0
	var lim: float = _limit(S, px)
	var k: float = 1.0
	if want > lim:
		if sw.rate > lim:
			sw.clamps += 1   # a law that fell below the running rate: a fighter has just become standing; at once (Game Design 11)
		k = lim / want
	k = _riseBackstop(S, px, deg1, k)
	var nt: float = sw.tau + k
	var deg: float = at(sw, nt) - at(sw, sw.tau)
	var limTick: float = lim / 60.0
	if deg > limTick:   # on a falling curve a shorter step has a steeper mean than the plan's next tick: bring it down to the law
		for it in range(3):
			k *= limTick / deg
			nt = sw.tau + k
			deg = at(sw, nt) - at(sw, sw.tau)
			if deg <= limTick:
				break
	sw.tau = nt
	sw.rate = deg * 60.0
	sw.left = sw.way * (sw.deg - at(sw, nt))
	if deg != 0.0 and S.wallsOn and _wouldTrap(S, px, deg * sw.way):   # the walls: this tick's turn would carry a player, partner or rival into a building, so it stops at the last clear angle
		_stOn = false   # (the standing cache is this tick's, before the turn: never past it)
		_stop(S)
		return
	if deg != 0.0:
		var pair: Array = _pair(S)
		var on: Array = []
		for f in pair:
			on.append(_standing(S, f))
		_stOn = false   # the ground moves under them now
		_applyTurn(S.frame, px, deg * sw.way)
		if S.waterFollowsOn:   # the columns stand for other ground now: what was kept by column goes (the sea and the lakes are read from the planet)
			S.water.fill(0.0)
			S.waterWin.clear()
			if S.stage != null and not S.stage.split:   # two fights on one line: the other's windows too
				for r in S.stage.fights:
					r.waterWin.clear()
		for q in range(pair.size()):
			if on[q]:   # standing, he stays on the ground as it moves under him, down as well as up: a free fighter has no gravity, so ground turned out from under him would leave him hanging, airborne by the law, and the swing would run at full speed that way only
				pair[q].y = SimFighter.floorFor(S, pair[q], pair[q].x, pair[q].z)
		_layNear(S)
	_stOn = false
	if sw.tau >= sw.ticks:
		_stop(S)
		return
	_poses(S, false)
	if S.wallsOn:
		_packOut(S, ceilf(sw.ticks - sw.tau))   # a pack body the turn carried into a building leaves by its nearest way out over what's left of the turn
	_aimsFollow(S)


## A flight aimed at a building takes its depth from where the building is now. The plan read it at the launch, and a swing moves it: without this a body stopped at the
## building's x with its face 1,400 units off in depth.
static func _aimsFollow(S: SimState) -> void:
	for f in S.fighters:
		if f.aimB < 0:
			continue
		var b = S.buildings[f.aimB]
		var dir: float = -1.0 if f.vx < 0.0 else 1.0
		f.aimZ1 = WorldBrunt.faceZ(b)
		f.aimD = maxf(absf(SimWrap.sdx(f.aimX0, SimBox.edge(b, f.aimZ1, dir))), 1.0)   # its near edge at the depth he flies to: the box as drawn (square: b.x - dir w/2, to the bit)


## Turn a frame about the point at strip px, by deg, and put x0 there: the same line elsewhere, seen from the pivot.
static func _applyTurn(fr, px: float, deg: float) -> void:
	var a: float = SimWrap.sdx(fr.x0, px) / SimField.R
	var c: float = SimDetMath.cos(a)
	var s: float = SimDetMath.sin(a)
	var mx: float = fr.px * c + fr.tx * s
	var my: float = fr.py * c + fr.ty * s
	var mz: float = fr.pz * c + fr.tz * s
	var hx: float = fr.tx * c - fr.px * s
	var hy: float = fr.ty * c - fr.py * s
	var hz: float = fr.tz * c - fr.pz * s
	var rad: float = deg * SimMathx.PI / 180.0
	var dc: float = SimDetMath.cos(rad)
	var ds: float = SimDetMath.sin(rad)
	var kx: float = hy * mz - hz * my   # toward the camera: heading x point
	var ky: float = hz * mx - hx * mz
	var kz: float = hx * my - hy * mx
	var tx: float = hx * dc + kx * ds
	var ty: float = hy * dc + ky * ds
	var tz: float = hz * dc + kz * ds
	# Keep them unit and square, or a long match's rounding drifts the line off the sphere.
	var nm: float = sqrt(mx * mx + my * my + mz * mz)
	mx /= nm; my /= nm; mz /= nm
	var dd: float = tx * mx + ty * my + tz * mz
	tx -= dd * mx; ty -= dd * my; tz -= dd * mz
	var nt: float = sqrt(tx * tx + ty * ty + tz * tz)
	fr.px = mx; fr.py = my; fr.pz = mz
	fr.tx = tx / nt; fr.ty = ty / nt; fr.tz = tz / nt
	fr.x0 = px


static func _stop(S: SimState) -> void:
	var sw = S.swing
	sw.active = false
	sw.rate = 0.0
	sw.left = 0.0
	sw.pivotHeld = false
	sw.capWho = PackedStringArray()
	sw.capSpeed = 0.0
	sw.restT = -1
	SimFx.swingEvent(S, "swing_rest", sw.cause, 0.0, sw.age)
	_poses(S, S.bFirst == 0)
	if S.bFirst > 0:
		sw.poseK = 0   # thousands of free buildings: the near ones now, as a swing tick has them, and the rest a share a tick. All at once was 25 ms
	_aimsFollow(S)
	if S.wallsOn:
		_packOut(S, 1.0)   # at rest, the rest of the way out
	_layBegin(S)
	if sw.nextDeg != 0.0:   # what waited for this rest
		var a: Dictionary = {"deg": sw.nextDeg, "cause": sw.nextCause, "rate": sw.nextRate, "blow": sw.nextBlow}
		if sw.nextHeld:
			a["pivotX"] = sw.nextX
		if sw.nextRest >= 0:
			a["restBy"] = maxi(1, sw.nextRest - S.tick)
		if sw.nextMin > 0.0:
			a["min"] = sw.nextMin
		sw.nextMin = 0.0
		sw.nextDeg = 0.0
		ask(S, a)


## Should water's flow wait this tick? A flow step reads every column of its windows at the near ground, up to 118 new nodes and 335 sub-reads in a tick on a new line: Combat's hitch.
## So it waits while the line turns, and when the line rests or a window opens wide it reads those columns, `waterWarmCols` a tick, before it flows. The reads change
## nothing: only the wait is state, so every peer waits the same whatever its cache holds.
static func waterHeld(S: SimState) -> bool:
	var sw = S.swing
	if S.waterWin.is_empty():
		sw.waterWarm = 0
		sw.waterSeen = 0
		return false
	var span: int = 0
	for w in S.waterWin:
		span += 2 * int(w[1]) + 1
	var d: Dictionary = data()
	if movingNow(S):
		sw.waterWarm = span
		sw.waterSeen = span
		return true
	if sw.waterWarm <= 0:
		if span - sw.waterSeen < int(d.waterWarmGrow):
			sw.waterSeen = span
			return false
		sw.waterWarm = span
	var at: int = maxi(span - sw.waterWarm, 0)
	var n: int = int(d.waterWarmCols)
	_waterWarmSlice(S, at, at + n)
	sw.waterWarm = maxi(sw.waterWarm - n, 0)
	sw.waterSeen = span
	return true


## Reads the columns from..to-1 of the windows, taken end to end.
static func _waterWarmSlice(S: SimState, from: int, to: int) -> void:
	var at: int = 0
	for w in S.waterWin:
		var c: int = int(w[0])
		var h: int = int(w[1])
		var n: int = 2 * h + 1
		for q in range(maxi(from, at), mini(to, at + n)):
			SimField.col(S, posmod(c - h + q - at, SimConst.NC))
		at += n


## While the line turns, the strip's marks near the pair keep to the records under it, a share a tick, so a scar doesn't ride with the line and snap at the rest (in 5 of 156
## natural swings one did, up to 51 columns within 800 units of a fighter). Only with such a record near: nearly every swing has none, and costs a walk of the store every 8 ticks.
static func _layNear(S: SimState) -> void:
	var sw = S.swing
	if sw.age % 8 == 1:
		sw.layNearOn = _marksNear(S)
	if not sw.layNearOn:
		return
	var d: Dictionary = data()
	var r: int = int(d.layNearCols)
	var side: int = 2 * r + 1
	var nc: int = SimConst.NC
	var players: Array = _anchorPair(S)
	if players.size() > 2:   # each one's own stretch in turn, by place so the list's order changes nothing
		var cols: PackedInt32Array = PackedInt32Array()
		for f in players:
			cols.append(int(floor(SimWrap.wrap(f.x) / SimConst.COL)))
		cols.sort()
		var total: int = cols.size() * side
		for q in range(int(d.layNearPerTick)):
			var j: int = (sw.layN + q) % total
			_layCol(S, posmod(cols[int(floor(float(j) / float(side)))] - r + j % side, nc))
		sw.layN = (sw.layN + int(d.layNearPerTick)) % total
		return
	var a: int = int(floor(SimWrap.wrap(players[0].x) / SimConst.COL))
	var gap: int = int(SimWrap.sdx(players[0].x, players[players.size() - 1].x) / SimConst.COL)
	var one: bool = absi(gap) < side   # close enough to be one stretch
	var span: int = absi(gap) + side if one else 2 * side
	var k: int = sw.layN
	for q in range(int(d.layNearPerTick)):
		var i: int = (k + q) % span
		if one:
			_layCol(S, posmod(a + mini(gap, 0) - r + i, nc))
		else:
			_layCol(S, posmod(a - r + i if i < side else a + gap - r + i - side, nc))
	sw.layN = (k + int(d.layNearPerTick)) % span


## Is a crack or a scorch within reach of a fighter? By planet distance, half as far again as the columns laid, as a mark has its own width and a crack its length.
static func _marksNear(S: SimState) -> bool:
	var reach: float = 1.5 * float(data().layNearCols) * SimConst.COL / SimField.R
	var reach2: float = reach * reach
	for f in S.fighters:
		SimField.pointAt(S, f.x)
		var px: float = SimField.ox
		var py: float = SimField.oy
		var pz: float = SimField.oz
		for i in range(S.storeN):
			var o: int = i * WorldStore.STRIDE
			var kind: int = int(S.store[o])
			if kind != WorldStore.KIND_CRACK and kind != WorldStore.KIND_SCORCH:
				continue
			var dx: float = S.store[o + 1] - px
			var dy: float = S.store[o + 2] - py
			var dz: float = S.store[o + 3] - pz
			if dx * dx + dy * dy + dz * dz <= reach2:
				return true
			if kind == WorldStore.KIND_CRACK:
				dx = S.store[o + 4] - px
				dy = S.store[o + 5] - py
				dz = S.store[o + 6] - pz
				if dx * dx + dy * dy + dz * dz <= reach2:
					return true
	return false


## The strip's cracks and scorch, from the planet's records, under the line where it came to rest (World's layCracks and layScorch, a slice a tick: 4,800 columns of look-ups are more than a tick has). Outward from the pair, so what's in view is right first: layPerTick columns a tick. Only when the store holds any. S.crack and S.scorch are hashed, and this writes them on the same tick on every peer; layK and layC are in the hash and the snapshot.
static func _layBegin(S: SimState) -> void:
	var sw = S.swing
	sw.layK = -1
	for i in range(S.storeN):
		var kind: int = int(S.store[i * WorldStore.STRIDE])
		if kind == WorldStore.KIND_CRACK or kind == WorldStore.KIND_SCORCH:
			sw.layK = 0
			sw.layC = int(floor(_middle(_anchorPair(S)) / SimConst.COL))
			return


static func _layMarks(S: SimState) -> void:
	var sw = S.swing
	var nc: int = SimConst.NC
	var half: int = nc / 2
	var n: int = int(data().layPerTick)
	var k: int = sw.layK
	var end: int = mini(k + (n + 1) / 2, half + 1)
	while k < end:
		_layCol(S, posmod(sw.layC + k, nc))
		if k > 0 and k < half:
			_layCol(S, posmod(sw.layC - k, nc))
		k += 1
	sw.layK = k if k <= half else -1


static func _layCol(S: SimState, c: int) -> void:
	SimField.pointAt(S, (float(c) + 0.5) * SimConst.COL)
	var qx: float = SimField.ox
	var qy: float = SimField.oy
	var qz: float = SimField.oz
	S.crack[c] = WorldStore.crackAt(S, qx, qy, qz)
	S.scorch[c] = WorldStore.scorchAt(S, qx, qy, qz)[0]


## Section 4's backstop: a standing fighter's ground rises at most riseMax a tick: read the ground one tick ahead under him and slow the clock. Two reads a standing body.
static func _riseBackstop(S: SimState, px: float, deg1: float, k: float) -> float:
	var d: Dictionary = data()
	if deg1 <= 0.0 or d.get("limitOff", false) == true:
		return k
	var riseMax: float = float(d.riseMax)
	var out: float = k
	var ahead = S.frame.copy()
	_applyTurn(ahead, px, deg1 * k * S.swing.way)
	for f in _pair(S):
		if not _standing(S, f):
			continue
		var rise: float = absf(SimField.groundIn(S, ahead, f.x, false) - SimField.groundIn(S, S.frame, f.x, false))
		if rise > riseMax:
			out = minf(out, k * riseMax / rise)
	return out


static var anchorBlind: bool = false   # tests only: the line's numbers stay where they are at rest (stage_check)


## The line's seam stays far from the fight at rest: once the pair's midpoint is past an eighth of the arena from x0, x0 moves
## to it. The same line, so nothing anyone reads changes but the last bits of a column read through it, and SimField's
## memos are laid again. The test is on the midpoint, where x0 goes: on fighter a, a pair more than a quarter of the
## arena apart left a past an eighth from the midpoint for good, and the line re-anchored on every tick at rest
## (Performance's late-match ticks, docs/perf/late-ticks-2026-11-07.md; anchorOld puts the old test back, for tests).
static var anchorOld: bool = false   # tests only: the test on fighter a
static func _anchorAtRest(S: SimState) -> void:
	if anchorBlind:
		return
	var fr = S.frame
	var players: Array = _anchorPair(S)
	var a = players[0]
	var m: float = _middle(players)
	if absf(SimWrap.sdx(fr.x0, a.x if anchorOld else m)) > SimConst.W * 0.125:
		_applyTurn(fr, m, 0.0)


## ===================================================================== the walls (ADR 0015)
## Game Design's rulings-2026-12-19.md section 5: no swing ends with a player, partner or rival inside a standing building (it stops
## at the last clear angle, and isn't taken below the asker's minimum); a pack body a turn carries into one leaves by its nearest
## way out over the turn's own ease. Only with S.wallsOn. A building stands on the planet and only the line turns, so these test
## each body's place on the line in a turned copy of the frame against the buildings posed in it, and write nothing.

## The bodies a turn may not carry into a building: every player, partner and rival, not a pack body or an away seat, and not a
## body in flight (the brunt's: it smashes through or embeds by the power ladder).
static func _kept(S: SimState) -> Array:
	var out: Array = []
	for f in S.fighters:
		if f.out or f.state == "launched":
			continue
		if S.hordeOn and f.hd != null and f.hd.kind != 0:
			continue
		out.append(f)
	return out


## The standing buildings whose footprint could reach body f within reach of where he stands now: on the planet, by its point in fr.
static func _nearOn(S: SimState, fr, f, reach: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var q: PackedFloat64Array = S.bDir
	var n: int = S.buildings.size()
	if q.size() != n * 3:
		return out
	SimField.placeIn(fr, f.x, f.z)
	var ox: float = SimField.ox
	var oy: float = SimField.oy
	var oz: float = SimField.oz
	var R: float = SimField.R
	var cand: PackedInt32Array = PackedInt32Array(range(n))
	if not ixOff:   # the index's cells (the swing index): one reach for all, the largest building's; each is tested as the walk tests it
		_ixBuild(S)
		var rr: float = (reach + _ixHD + SimDepth.rx + SimDepth.rz) / R
		cand = _ixCand(S, PackedFloat64Array([ox, oy, oz]), PackedFloat64Array([SimDetMath.cos(minf(rr, 3.0))]))
	for i in cand:
		var b = S.buildings[i]
		if not b.alive:
			continue
		var r: float = (reach + SimBox.halfDiag(b.w, b.d) + SimDepth.rx + SimDepth.rz) / R
		if q[i * 3] * ox + q[i * 3 + 1] * oy + q[i * 3 + 2] * oz >= SimDetMath.cos(minf(r, 3.0)):
			out.append(i)
	return out


## The candidates of cand that body f, at his place on the line, is inside in frame fr (their footprint posed there meets his box, and
## he stands, or his feet are under the roof), less those in skip. With all false it stops at the first. Writes nothing.
static func _insideIn(S: SimState, fr, f, cand, skip: Dictionary, all: bool) -> Dictionary:
	var out: Dictionary = {}
	var q: PackedFloat64Array = S.bDir
	var rx: float = SimDepth.rx
	var rz: float = SimDepth.rz
	var stand: bool = _standing(S, f)
	for bi in cand:
		if skip.has(bi):
			continue
		var b = S.buildings[bi]
		if not b.alive:
			continue
		SimField.stripIn(fr, q[bi * 3], q[bi * 3 + 1], q[bi * 3 + 2])
		var dx: float = SimWrap.sdx(SimField.sx, f.x)
		var dz: float = f.z - SimField.sz
		var hd: float = SimBox.halfDiag(b.w, b.d)
		if absf(dx) > hd + rx or absf(dz) > hd + rz:
			continue
		SimBox.footIn(S, fr, bi)
		if not SimBox.spanLoaded(b.w, b.d, dz, rx, rz) or dx < SimBox.lo or dx > SimBox.hi:
			continue
		if stand or f.y < WorldStructures.baseY(S, b) + WorldStructures.curH(b):
			out[bi] = true
			if not all:
				return out
	return out


## The largest angle up to deg (degrees, unsigned) the line may turn about strip px the way of way with every kept body clear of every
## standing building he wasn't already in: the turn sampled at about 2 rx of travel for the farthest of them from the pivot (720
## samples at most), the last clear sample. Reads only.
static func clearAngle(S: SimState, px: float, deg: float, way: float) -> float:
	var bodies: Array = _kept(S)
	if bodies.is_empty() or deg <= 0.0 or S.frame == null:
		return deg
	var far: float = 1.0
	for f in bodies:
		far = maxf(far, absf(SimWrap.sdx(px, f.x)))
	var step: float = clampf(2.0 * SimDepth.rx / far * 180.0 / SimMathx.PI, 0.05, 2.0)
	var n: int = mini(int(ceil(deg / step)), 720)
	step = deg / float(n)
	var reach: float = far * deg * SimMathx.PI / 180.0
	# Each building only on the steps that can reach it (_sweepSteps): the same angle as every candidate on every step, to the bit. A
	# shorter arena than the planet would alias strip x, so there every candidate, as before (every size in the data closes the circle).
	var narrow: bool = not sweepWhole and SimConst.NC == SimConst.PLANET_NC and S.bDir.size() == S.buildings.size() * 3
	var cands: Array = []
	var skips: Array = []
	var at: Array = []   # per body: step -> the candidates that step can reach
	for f in bodies:
		var c = _nearOn(S, S.frame, f, reach)
		if narrow:
			var w: Array = _sweepSteps(S, f, c, px, step * way, n)
			c = w[0]
			at.append(w[1])
		cands.append(c)
		skips.append(_insideIn(S, S.frame, f, c, {}, true))
	var fr = S.frame.copy()
	for i in range(1, n + 1):
		_applyTurn(fr, px, step * way)
		for k in range(bodies.size()):
			var c = cands[k]
			if narrow:
				c = at[k].get(i)
				if c == null:
					continue
			sweepTests += c.size()
			if not _insideIn(S, fr, bodies[k], c, skips[k], false).is_empty():
				return step * float(i - 1)
	return deg


## Turning the line about strip px is a rigid turn about the pivot's planet point P (_applyTurn), so a body keeps its angle from P and
## moves round it. It can be inside a building only while it is within M of the building's point Q: the strip test needs |dx| <= hd + rx
## and |dz| <= hd + rz, the sphere's distance is never more than the strip's, and a column is added for the reads' rounding. So each
## candidate of cand gets the steps (1 to n, d degrees each, signed) on which the body's bearing from P is within the spherical
## triangle's half angle of the building's, or none; near the pivot, where bearings mean nothing, the triangle inequality alone keeps it
## on every step or on none. Returns [the candidates any step can reach, step -> its candidates].
static func _sweepSteps(S: SimState, f, cand, px: float, d: float, n: int) -> Array:
	var reached: Array = []
	var steps: Dictionary = {}
	var q: PackedFloat64Array = S.bDir
	var R: float = SimField.R
	SimField.pointIn(S.frame, px)
	var ax: float = SimField.ox
	var ay: float = SimField.oy
	var az: float = SimField.oz
	SimField.placeIn(S.frame, f.x, f.z)
	var bx: float = SimField.ox
	var by: float = SimField.oy
	var bz: float = SimField.oz
	var cb: float = clampf(bx * ax + by * ay + bz * az, -1.0, 1.0)
	var sb: float = sqrt(maxf(0.0, 1.0 - cb * cb))
	var ex: float = 0.0   # e1: from P toward the body, e2 = P x e1: the bearings' axes
	var ey: float = 0.0
	var ez: float = 0.0
	var fx: float = 0.0
	var fy: float = 0.0
	var fz: float = 0.0
	var sense: float = 1.0
	if sb > 1.0e-3:
		ex = (bx - cb * ax) / sb
		ey = (by - cb * ay) / sb
		ez = (bz - cb * az) / sb
		fx = ay * ez - az * ey
		fy = az * ex - ax * ez
		fz = ax * ey - ay * ex
		var one = S.frame.copy()   # which way the turn moves the bearing: the body's own first step
		_applyTurn(one, px, d)
		SimField.placeIn(one, f.x, f.z)
		sense = 1.0 if SimField.ox * fx + SimField.oy * fy + SimField.oz * fz >= 0.0 else -1.0
	var dth: float = absf(d) * SimMathx.PI / 180.0
	var turn: float = dth * float(n)
	var angB: float = WorldPlanet.atan2f(sb, cb)
	var chB: float = sqrt(maxf(0.0, 2.0 - 2.0 * cb))   # the body's chord from P, for the ring test below
	for i in cand:
		var b = S.buildings[i]
		var hd: float = SimBox.halfDiag(b.w, b.d)
		var hx: float = hd + SimDepth.rx
		var hz: float = hd + SimDepth.rz
		var M: float = 0.0 if sweepBlind == 1 else (sqrt(hx * hx + hz * hz) + SimConst.COL) / R
		var cq: float = clampf(q[i * 3] * ax + q[i * 3 + 1] * ay + q[i * 3 + 2] * az, -1.0, 1.0)
		var ch2: float = 2.0 - 2.0 * cq   # off the body's ring round P: never (chords keep the triangle inequality, and a chord is never longer than its arc)
		if ch2 > (chB + M) * (chB + M) or (chB > M and ch2 < (chB - M) * (chB - M)):
			continue
		var sq: float = sqrt(maxf(0.0, 1.0 - cq * cq))
		var lo: int = 1
		var hi: int = n
		if sb <= 1.0e-3 or sq <= 1.0e-3:
			if absf(WorldPlanet.atan2f(sq, cq) - angB) > M + 2.0e-3:
				continue
		else:
			var cv: float = (SimDetMath.cos(M) - cb * cq) / (sb * sq)
			if cv > 1.0:
				continue
			if cv > -1.0:
				var half: float = WorldPlanet.atan2f(sqrt(maxf(0.0, 1.0 - cv * cv)), cv) + 2.0 * dth
				var th: float = sense * WorldPlanet.atan2f(q[i * 3] * fx + q[i * 3 + 1] * fy + q[i * 3 + 2] * fz, q[i * 3] * ex + q[i * 3 + 1] * ey + q[i * 3 + 2] * ez)
				var on: bool = false
				for k in range(-1, int(turn / SimMathx.TAU) + 2):
					var mid: float = th + float(k) * SimMathx.TAU
					var from: int = maxi(1, int(floor((mid - half) / dth)))
					var to: int = mini(n, int(ceil((mid + half) / dth)))
					for t in range(from, to + 1):
						if not steps.has(t):
							steps[t] = []
						steps[t].append(i)
						on = true
				if on:
					reached.append(i)
				continue
		reached.append(i)
		for t in range(lo, hi + 1):
			if not steps.has(t):
				steps[t] = []
			steps[t].append(i)
	return [reached, steps]


## Would turning the line by d (signed degrees) about strip px carry a kept body into a standing building he isn't in now? This tick's
## step only: the candidates are the buildings posed near him (the index), each read in the turned copy. Reads only.
static func _wouldTrap(S: SimState, px: float, d: float) -> bool:
	var fr = S.frame.copy()
	_applyTurn(fr, px, d)
	for f in _kept(S):
		var cand: Array = WorldStructures.near(S, f.x, SimDepth.rx + absf(SimWrap.sdx(px, f.x)) * absf(d) * SimMathx.PI / 180.0)
		var now: Dictionary = _insideIn(S, S.frame, f, cand, {}, true)
		if not _insideIn(S, fr, f, cand, now, false).is_empty():
			return true
	return false


## A pack body the turn has carried into a standing building moves toward its nearest clear way out at its depth (SimFighter.lineWayOut: along the line, or
## the roof) by 1 / left of the way this tick, left the turn's ticks to go: out by the turn's end, never in one tick while it runs. At
## rest, left is 1. The buildings are as this tick's turn posed them.
static func _packOut(S: SimState, left: float) -> void:
	if not S.hordeOn:
		return
	var rx: float = SimDepth.rx
	var rz: float = SimDepth.rz
	var k: float = 1.0 / maxf(1.0, left)
	for f in S.fighters:
		if f.out or f.hd == null or f.hd.kind == 0 or f.state == "launched":
			continue
		for bi in WorldStructures.near(S, f.x, rx):
			var b = S.buildings[bi]
			if not b.alive or not SimBox.meets(b, f.x, f.z, rx, rz):
				continue
			var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b) + SimDepth.SKIN
			if f.y >= top:
				continue
			SimFighter.lineWayOut(S, f.x, f.y, f.z)   # the nearest clear way out (past a neighbour a gap is too narrow for)
			var dx: float = SimWrap.sdx(f.x, SimFighter.outX) * k
			var dy: float = (SimFighter.outY - f.y) * k
			f.x = SimWrap.wrap(f.x + dx)
			f.y += dy
			if f.state == "juggled" and f.jug != null and f.jug.phase == SimJuggle.AIR:   # its arc goes with it, or the next tick of the arc would put it back
				f.jug.x0 = SimWrap.wrap(f.jug.x0 + dx)
				f.jug.y0 += dy
			break


## ===================================================================== for the planners
## Where the running swing's asked curve puts the line n ticks ahead, with today's pivot: a new frame; writes nothing. The law may slow the real one, not move where it ends. With no swing, the frame as it is.
static func frameAt(S: SimState, n: int):
	var fr = S.frame.copy()
	var sw = S.swing
	if sw == null or not sw.active or n <= 0:
		return fr
	var px: float = _pivot(S)
	_applyTurn(fr, px, (at(sw, sw.tau + float(n)) - at(sw, sw.tau)) * sw.way)
	var rem: float = sw.ticks - sw.tau
	if sw.nextDeg != 0.0 and float(n) > rem:   # and what waits for this rest, on its own curve
		var nx = SimState.Swing.new()
		nx.motion = sw.motion
		_plan(nx, absf(sw.nextDeg), sw.nextCause, sw.nextBlow, sw.nextRate)
		_applyTurn(fr, px, at(nx, float(n) - rem) * (1.0 if sw.nextDeg > 0.0 else -1.0))
	return fr


## ===================================================================== the buildings' poses
## Poses from their planet points: on a swing tick, the list below; all at rest, and at a launch plan's start (poseAll: its candidates reach 10,400). Past the list a stale pose is read only by the crowd's shelter and evacuation, which count people, not places. A pose crossing an index bucket moves it between copies of the two buckets (Performance's incremental index, identical to a whole buildIndex: the index is shared by snapshots, so no bucket is written in place).
static func _poses(S: SimState, all: bool) -> void:
	var n: int = S.bX.size()
	if n == 0 or S.bDir.size() != n * 3:
		return
	_poseThese(S, range(n) if all else _poseList(S))


## SimField.stripIn and WorldStructures.inBand, with what doesn't change along the list taken out of the loop: this runs over hundreds of buildings
## on a plan's ticks. The same sums, to the bit.
static func _poseThese(S: SimState, list) -> void:
	var buckets: int = WorldStructures.BUCKETS
	var bw: float = SimConst.W / 128.0
	var moved: bool = false
	var fr = S.frame
	var R: float = SimField.R
	var x00: float = fr.x0
	var tx: float = fr.tx
	var ty: float = fr.ty
	var tz: float = fr.tz
	var px: float = fr.px
	var py: float = fr.py
	var pz: float = fr.pz
	var nx: float = ty * pz - tz * py
	var ny: float = tz * px - tx * pz
	var nz: float = tx * py - ty * px
	var whole: bool = S.bFirst == 0
	var front: float = 0.0 if whole else WorldPlan.indexFront()
	var back: float = 0.0 if whole else -WorldPlan.indexBack(float(data().indexBand))
	var walls: bool = S.wallsOn or S.meetOn   # the walls or the meeting (ADR 0015): a building that reaches the fighters' line is indexed too (WorldStructures.inBand's rule, to the bit)
	var rzW: float = SimDepth.rz
	var q: PackedFloat64Array = S.bDir
	var blds: Array = S.buildings
	var feet: bool = S.bJ.size() == S.bX.size() * 4
	if feet:
		SimBox.framePair(S)
	for i in list:
		var x0: float = S.bX[i]
		var z0: float = S.bZ[i]
		var half: float = 0.5 * blds[i].d
		var qx: float = q[i * 3]
		var qy: float = q[i * 3 + 1]
		var qz: float = q[i * 3 + 2]
		var qn: float = qx * nx + qy * ny + qz * nz
		var sz: float = R * WorldPlanet.asinf(qn)
		var sx: float = SimWrap.wrap(x00 + R * WorldPlanet.atan2f(qx * tx + qy * ty + qz * tz, qx * px + qy * py + qz * pz))
		S.bX[i] = sx
		S.bZ[i] = sz
		if feet:
			SimBox.footAt(S, i, qx, qy, qz, qn)   # its footprint as drawn, with its pose (SimBox)
		var hw: float = SimBox.halfDiag(blds[i].w, blds[i].d) if walls else 0.0
		var in0: bool = whole or (z0 >= back and (z0 + half <= front or (walls and z0 - hw <= rzW)))
		var in1: bool = whole or (sz >= back and (sz + half <= front or (walls and sz - hw <= rzW)))
		if not in0 and not in1:
			continue
		var k0: int = mini(int(SimWrap.wrap(x0) / bw), buckets - 1)
		var k1: int = mini(int(SimWrap.wrap(sx) / bw), buckets - 1)
		if k0 != k1 or in0 != in1:
			if not moved:
				S.bIdx = S.bIdx.duplicate()   # the outer array only
				moved = true
			_rebucket(S, i, k0 if in0 else -1, k1 if in1 else -1)


## After a rest with places everywhere: the next share of the buildings, in index order. Until then a far one's pose is as stale as it was in the swing, and only a far one's.
static func _posesFar(S: SimState) -> void:
	var sw = S.swing
	var n: int = S.bX.size()
	var a: int = sw.poseK
	var b: int = mini(a + int(data().posesRestPerTick), n)
	_poseThese(S, range(a, b))
	sw.poseK = b if b < n else -1


## The buildings a swing tick poses, by planet distance (Performance's test: a stored pose is stale past the reach, so a building swinging in would never be found by it): within poseReach of the pivot, poseBody of each of the
## pair (a sent body flies far from the pivot, and its contacts read the buildings it meets) and poseShot of a shot, and a sent body's aimed building however far. Laid again when the pivot crosses 500 units, and every 8 swing
## ticks, since a far body's point moves with the turn. It lives in the state, as a snapshot's copy, because a pose is read by the sim: a memo outside the state would answer from another timeline after a rollback.
static func _poseList(S: SimState) -> PackedInt32Array:
	var d: Dictionary = data()
	var sw = S.swing
	var px: float = _pivot(S)
	var key: int = int(floor(SimWrap.wrap(px) / float(d.poseStep)))
	if key == S.bListKey and sw.age % int(d.poseEvery) != 1 and S.bListN == sw.n:
		return S.bList
	S.bListKey = key
	S.bListN = sw.n
	var fr = S.frame
	var cx := PackedFloat64Array()
	var cc := PackedFloat64Array()
	_centre(fr, px, float(d.poseReach), cx, cc)
	for f in _pair(S):
		_centre(fr, f.x, float(d.poseBody), cx, cc)
	for sh in S.shots:
		_centre(fr, sh.x, float(d.poseShot), cx, cc)
	var nc: int = cc.size()
	var out := PackedInt32Array()
	var q: PackedFloat64Array = S.bDir
	var n: int = S.bX.size()
	var cand: PackedInt32Array = PackedInt32Array(range(n)) if ixOff else _ixCand(S, cx, cc)   # the index's candidates, in index order (Performance's cause 2)
	for i in cand:
		var ax: float = q[i * 3]
		var ay: float = q[i * 3 + 1]
		var az: float = q[i * 3 + 2]
		for c in range(nc):
			if ax * cx[c * 3] + ay * cx[c * 3 + 1] + az * cx[c * 3 + 2] >= cc[c]:
				out.append(i)
				break
	for f in _pair(S):
		var ab: int = int(f.aimB)
		if ab >= 0 and ab < n and not out.has(ab):
			out.append(ab)   # the building a sent body flies at: its edge is read each tick, however far
	S.bList = out
	return out


## The pose list's index (Performance's cause 2, 2026-12-20): the buildings by their planet point in a fixed grid of the sphere, so a list
## reads only the cells a centre can reach instead of every building. Six cube faces of IX_N by IX_N cells; a cell's edges are great
## circles, so the farthest point of a cell from its middle is a corner, and a cell is read when a centre's reach plus the cell's radius
## (corner-wise, less a margin) can reach its middle. The candidates are then tested exactly as the walk tested every building, in index
## order, so the list is the walk's, bit for bit (sim/core/tools/pose_index_check.gd). The grid is the sphere's, made once; the buildings'
## cells are each match's, made the first time a list is laid, for the S.bDir they were made from (it's never written, and snapshots
## share it). Not state: nothing here is hashed or copied.
const IX_N: int = 8
static var _cellC := PackedFloat64Array()   # each cell's middle, a unit direction
static var _cellK := PackedFloat64Array()   # ... the cosine of its radius, less a margin
static var _cellS := PackedFloat64Array()   # ... and the sine
static var _ixDir = null                    # the S.bDir the buildings' cells were made from
static var _ixN: int = -1
static var _ixHD: float = 0.0                # the largest building's half diagonal (the walls' _nearOn reads the cells with it)
static var _ixCells: Array = []             # each cell's buildings, in index order (a PackedInt32Array each)
static var _ixVis := PackedByteArray()
static var ixOff: bool = false              # tests only (pose_index_check): the walk of every building, as before
static var ixBlind: int = 0                 # tests only: 1, the cells' radius taken as nothing (some buildings missed: the check must see it)


## A direction's cell: the face of its largest part, then where on that face.
static func _cellOf(x: float, y: float, z: float) -> int:
	var ax: float = absf(x)
	var ay: float = absf(y)
	var az: float = absf(z)
	var f: int
	var u: float
	var v: float
	if ax >= ay and ax >= az:
		f = 0 if x >= 0.0 else 1
		u = y / ax
		v = z / ax
	elif ay >= az:
		f = 2 if y >= 0.0 else 3
		u = x / ay
		v = z / ay
	else:
		f = 4 if z >= 0.0 else 5
		u = x / az
		v = y / az
	var i: int = clampi(int(floor((u + 1.0) * 0.5 * float(IX_N))), 0, IX_N - 1)
	var j: int = clampi(int(floor((v + 1.0) * 0.5 * float(IX_N))), 0, IX_N - 1)
	return (f * IX_N + i) * IX_N + j


## A point of face f at (u, v), as a unit direction (into _cx, _cy, _cz).
static var _cx: float = 0.0
static var _cy: float = 0.0
static var _cz: float = 0.0
static func _facePoint(f: int, u: float, v: float) -> void:
	var x: float
	var y: float
	var z: float
	match f:
		0: x = 1.0; y = u; z = v
		1: x = -1.0; y = u; z = v
		2: x = u; y = 1.0; z = v
		3: x = u; y = -1.0; z = v
		4: x = u; y = v; z = 1.0
		_: x = u; y = v; z = -1.0
	var m: float = sqrt(x * x + y * y + z * z)
	_cx = x / m
	_cy = y / m
	_cz = z / m


static func _cellsInit() -> void:
	if _cellC.size() > 0:
		return
	var n: int = 6 * IX_N * IX_N
	_cellC.resize(n * 3)
	_cellK.resize(n)
	_cellS.resize(n)
	_ixVis.resize(n)
	var h: float = 2.0 / float(IX_N)
	for f in range(6):
		for i in range(IX_N):
			for j in range(IX_N):
				var k: int = (f * IX_N + i) * IX_N + j
				var u0: float = -1.0 + h * float(i)
				var v0: float = -1.0 + h * float(j)
				_facePoint(f, u0 + 0.5 * h, v0 + 0.5 * h)
				var mx: float = _cx
				var my: float = _cy
				var mz: float = _cz
				var lo: float = 1.0
				for c in [[0.0, 0.0], [h, 0.0], [0.0, h], [h, h]]:
					_facePoint(f, u0 + float(c[0]), v0 + float(c[1]))
					lo = minf(lo, mx * _cx + my * _cy + mz * _cz)
				lo -= 1.0e-6   # a margin: the test below never leans on the last bits
				_cellC[k * 3] = mx
				_cellC[k * 3 + 1] = my
				_cellC[k * 3 + 2] = mz
				_cellK[k] = lo
				_cellS[k] = sqrt(maxf(0.0, 1.0 - lo * lo))


## The cells made at the match's start (SimCore's last piece), not at its first turn, where they were most of that tick (6,676 buildings: 15 of
## 20 ms). Still a memo outside the state: nothing it holds changes what a tick does, and a list laid without it makes it.
static func warmIndex(S: SimState) -> void:
	if S.swing != null and not ixOff and S.bX.size() > 0 and S.bDir.size() == S.bX.size() * 3:
		_ixBuild(S)


## The buildings' cells for this match's planet points.
static func _ixBuild(S: SimState) -> void:
	_cellsInit()
	var q: PackedFloat64Array = S.bDir
	var n: int = S.bX.size()
	if is_same(_ixDir, q) and _ixN == n:
		return
	_ixDir = q
	_ixN = n
	_ixHD = 0.0
	for b in S.buildings:
		_ixHD = maxf(_ixHD, SimBox.halfDiag(b.w, b.d))
	_ixCells = []
	for k in range(_cellK.size()):
		_ixCells.append(PackedInt32Array())
	for i in range(n):
		var c: int = _cellOf(q[i * 3], q[i * 3 + 1], q[i * 3 + 2])
		var a: PackedInt32Array = _ixCells[c]
		a.append(i)
		_ixCells[c] = a


## The candidates for centres cx (directions) and cc (the cosines of their reaches): every building of every cell a centre can reach,
## in index order.
static func _ixCand(S: SimState, cx: PackedFloat64Array, cc: PackedFloat64Array) -> PackedInt32Array:
	_ixBuild(S)
	var nk: int = _cellK.size()
	_ixVis.fill(0)
	var out := PackedInt32Array()
	for c in range(cc.size()):
		var cr: float = cc[c]
		var sr: float = sqrt(maxf(0.0, 1.0 - cr * cr))
		var x: float = cx[c * 3]
		var y: float = cx[c * 3 + 1]
		var z: float = cx[c * 3 + 2]
		for k in range(nk):
			if _ixVis[k] == 1:
				continue
			var ck: float = 1.0 if ixBlind == 1 else _cellK[k]
			var sk: float = 0.0 if ixBlind == 1 else _cellS[k]
			var d: float = x * _cellC[k * 3] + y * _cellC[k * 3 + 1] + z * _cellC[k * 3 + 2]
			if cr < -ck or d >= cr * ck - sr * sk - 1.0e-6:   # (a reach and a radius past half the sphere reach every cell)
				_ixVis[k] = 1
				out.append_array(_ixCells[k])
	out.sort()
	return out


## A centre of the list: its direction, and the cosine of its reach.
static func _centre(fr, x: float, reach: float, cx: PackedFloat64Array, cc: PackedFloat64Array) -> void:
	SimField.pointIn(fr, x)
	cx.append(SimField.ox)
	cx.append(SimField.oy)
	cx.append(SimField.oz)
	cc.append(SimDetMath.cos(reach / SimField.R))


## A plan's narrower pass: the buildings within posePlan of strip x by planet distance, posed in S.frame as it is now. It returns them, so a plan that swaps S.frame for frameAt's can put the same ones back with posesOf when it swaps back. Everything past the reach keeps its pose, and a rest poses them all (DirSwing's _planOn and _planOff; a launch plan's candidates).
static func posesNear(S: SimState, x: float) -> PackedInt32Array:
	if _heldFrame != null and _heldFrame == S.frame and _heldX == x:
		return _heldList   # DirSwing's plan posed these on this line, and nothing's moved: a pose is a function of the line
	var out := PackedInt32Array()
	var n: int = S.bX.size()
	if n == 0 or S.bDir.size() != n * 3:
		return out
	SimField.pointAt(S, x)
	var qx: float = SimField.ox
	var qy: float = SimField.oy
	var qz: float = SimField.oz
	var c: float = SimDetMath.cos(float(data().posePlan) / SimField.R)
	var q: PackedFloat64Array = S.bDir
	for i in range(n):
		if q[i * 3] * qx + q[i * 3 + 1] * qy + q[i * 3 + 2] * qz >= c:
			out.append(i)
	posesOf(S, out)
	return out


static var _heldFrame = null                  # the line a plan is on, in one call stack (DirSwing._planOn to _planOff)
static var _heldX: float = 0.0
static var _heldList := PackedInt32Array()


## A plan has posed these on the line it's on, about x: asking again in that plan needs no second pass. null ends it.
static func holdPlan(fr, x: float, list: PackedInt32Array) -> void:
	_heldFrame = fr
	_heldX = x
	_heldList = list


## These buildings, posed in S.frame as it is now.
static func posesOf(S: SimState, list: PackedInt32Array) -> void:
	_poseThese(S, list)


## A building that crossed from bucket k0 to k1, or into or out of the index (-1): both copied, then written. A bucket stays in ascending index order, as buildIndex makes it, so near() returns the same list in the same order.
static func _rebucket(S: SimState, i: int, k0: int, k1: int) -> void:
	if k0 >= 0:
		var a: PackedInt32Array = S.bIdx[k0].duplicate()
		var p: int = a.find(i)
		if p >= 0:
			a.remove_at(p)
		S.bIdx[k0] = a
	if k1 >= 0:
		var b: PackedInt32Array = S.bIdx[k1].duplicate()
		b.insert(b.bsearch(i), i)
		S.bIdx[k1] = b
