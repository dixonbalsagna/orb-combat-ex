class_name DirBodyHits
extends RefCounted
## A sent body has touched another in Pile-On: whether that's a hit, and what the struck one does (docs/director/body-hits.md; Game Design's
## rulings-2026-12-19.md section 9.7; Combat's numbers, docs/combat/body-hit-numbers.md). The contact, its order, the once-a-flight bits and the sent
## body's own loss are Simulation's (docs/architecture/body-hit-contact.md). It asks square and then bodyHit, and on a yes leastSpeed, all before it slows
## the sent body: that loses its share x square, never under leastSpeed, along its own way.
##
## There's no most hits a flight: it goes on until its speed runs out (Orb, 13 November 2026). The core offers each body once a flight.
## Numbers: data/fight/bodyhit.json. Float64, the sim's own trig, no draw from S.rng.

const FILE: String = "res://data/fight/bodyhit.json"
const HALVES: int = 4   # leastSpeed's steps: to a sixteenth of the speed

static var _d = null
static var last: String = ""   # tests and the debug feed: why the last touch was a hit or not; never read by the sim


static func data() -> Dictionary:
	if _d == null:
		_d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _d


static func weight(f) -> float:
	var w: Dictionary = data().weight
	return float(w[SimHorde.KINDS[f.hd.kind]] if f.hd != null and f.hd.kind != 0 else w.fighter)


## How fast the sent body closes on the other, along its own way, by the speeds they show (SimBodyHit.velocity: a paced first leg shows less, or more, than
## the body's own numbers), as the contact counts it.
static func closing(mover, target) -> float:
	var v: PackedFloat64Array = SimBodyHit.velocity(mover)
	var t: PackedFloat64Array = SimBodyHit.velocity(target)
	var sp: float = SimDetMath.hypot(v[0], v[1])
	return ((v[0] - t[0]) * v[0] + (v[1] - t[1]) * v[1]) / sp if sp > 0.0 else 0.0


## How square a touch is: 1 head on, 0 only grazed. It's the cosine between the way the two close and `line`, from the sent one's centre to the struck
## one's at the touch. Only the speed along that line changes hands (Combat), for both of them.
static func square(mover, target, line: PackedFloat64Array) -> float:
	var v: PackedFloat64Array = SimBodyHit.velocity(mover)
	var t: PackedFloat64Array = SimBodyHit.velocity(target)
	var x: float = v[0] - t[0]
	var y: float = v[1] - t[1]
	var d: float = SimDetMath.hypot(x, y) * SimDetMath.hypot(line[0], line[1])
	return SimMathx.jclamp((x * line[0] + y * line[1]) / d, 0.0, 1.0) if d > 0.0 else 1.0


## Sent body `mover` has touched `target`. push: [x, y] units a second along the sent one's way, what a square touch would give the struck one. line: [x, y]
## units, the struck one's centre from the sent one's at the touch. True: it's a hit, the struck body has been dealt with, and the core slows the
## sent one. False: it passes, and neither changes.
static func bodyHit(S: SimState, mover, target, push: PackedFloat64Array, line: PackedFloat64Array) -> bool:
	last = _no(S, mover, target)
	if last != "":
		return false
	var c: Dictionary = data()
	var p: float = SimDetMath.hypot(push[0], push[1]) * square(mover, target, line)
	var skid: bool = mover.slide > 0.0
	if p <= 0.0 or closing(mover, target) < float(c.least.skid if skid else c.least.air):
		last = "slow"
		return false
	if skid and DirFinish.height(S, target) >= float(c.skid.upBh) * DirBands.BH:
		last = "over it"
		return false
	var A = S.fighters[sender(mover)]
	var v: PackedFloat64Array = _turned(S, mover, target, line, p)
	if target.hd.phase == 8:
		_on(S, A, target, v)
		last = "sent on"
		return true
	var worth: float = float(c.skid.worth) if skid else SimMathx.jmin(float(c.worthMax), float(c.worthPerBh) * p / DirBands.BH)
	target.hd.worth -= worth
	# what it takes, said as a landing's: no fist's sound (Audio), no number, no freeze, and no draw (the region is named)
	SimDamage.hurt(S, target, float(DirBrawl.cfg().light.damage) * worth, A, "spread", "impact", "", false, "", 0, SimWounds.CORE)
	if target.hd.worth <= 0.0:
		if skid:   # it pops up where it stood, a heavy's send at popDeg
			var h: Dictionary = DirHorde._jc().send.heavy
			v = DirHorde._sendV(DirHorde._sendSpeed(float(h.bh), float(h.riseDeg)), float(c.skid.popDeg), SimMathx.jsign(v[0]) if v[0] != 0.0 else 1.0)
			p = SimDetMath.hypot(v[0], v[1])
		DirHorde._break(S, A, target, 2, 0, -1, PackedFloat64Array([v[0] / p, v[1] / p]), "body", 0, p)
		last = "broken"
	elif target.hd.phase == 1:
		last = "arriving"   # still on its way in: it's hurt and comes on, as from a shot (DirHorde.shots)
	elif p < float(c.reelFrom) and not skid:
		if target.hd.phase == 2:
			_slide(S, target, v, p)   # (one in the middle of a swing stands its ground)
		SimFx.cue(S, target, "horde_shrug", "body", SimHorde.KINDS[target.hd.kind])
		last = "pushed"
	elif p >= float(c.offFeet.from) and DirOffFeet.start(S, A, target, v[0], v[1]):
		last = "off its feet"
	else:
		_knocked(S, target, v, p)
		last = "knocked"
	return true


## The speed, units a second, a sent body must keep after a hit: 0 for most. One on its way into a building keeps what it needs to get there on its way
## and meet it as planned (the EP, 26 December 2026: it's slowed like any other, and still arrives). Read before the loss; it writes nothing. In the body's
## own numbers, which its course and the forecast fly, not the speed a paced leg shows.
static func leastSpeed(S: SimState, mover) -> float:
	if not promised(S, mover):
		return 0.0
	var sp: float = SimDetMath.hypot(mover.vx, mover.vy)
	if mover.aimB < 0:
		return sp   # planned into a mountainside: no forecast to slow it by, so it keeps its speed
	var was: String = _meets(S, mover, 1.0)
	if was == "":
		return sp   # the forecast can't see it arrive even as it flies: nothing is taken from it
	var lo: float = 0.0
	var hi: float = 1.0
	for _n in range(HALVES):
		var q: float = (lo + hi) * 0.5
		if _meets(S, mover, q) == was:
			hi = q
		else:
			lo = q
	return hi * sp


## A send with a planned arrival that hasn't arrived: a finish into something, or a set piece in flight.
static func promised(S: SimState, f) -> bool:
	if f.state != "launched" or f.hd == null or f.hd.kind == 0 or f.jContacts > 0 or f.slide > 0.0:
		return false
	if f.hd.phase == 6:
		var by: int = DirHorde._tg(f, DirFinish.F_BY)
		return by != 0 and (by - 1) / 8 == DirFinish.INTO and f.flightHits == 0
	var sp: int = DirHorde._tg(f, DirHorde.T_JSP)
	return sp != 0 and f.flightHits <= sp - 1


## What f does to the building it's aimed at, flown on from here at q of its speed (World's own forecast): "" when it doesn't get there.
static func _meets(S: SimState, f, q: float) -> String:
	var b = S.buildings[f.aimB]
	var trav: float = f.launchT if f.launchT > 0.0 else 1.0
	if not b.alive:
		return ""
	if f.splashed.has(WorldBrunt.MARK_ROOF):
		return "roof" if WorldBrunt._flightRoof(S, f, b, f.vx * q, f.vy * q, trav).ok else ""   # (a house's roof takes it through at any speed)
	var r: Dictionary = WorldBrunt.flightTo(S, f.x, f.y, f.vx * q, f.vy * q, trav, b, f.z)
	if not r.ok:
		return ""
	if S.meetOn:
		return String(SimMeet.decide(S, f, b, r.y, absf(r.vx) / trav, absf(r.vy), f.launchBy).outcome)
	return String(WorldBrunt.outcomeOf(S, b, r.y, r.spN, WorldBrunt.tierAt(S, b, WorldBrunt.tierOf(f.launchBy, f))).outcome)


## Why a touch is no hit, or "".
static func _no(S: SimState, mover, target) -> String:
	if not S.hordeOn or not S.jugOn or S.horde.over != 0:
		return "no pack"
	var s: int = sender(mover)
	if s < 0 or s >= SimHorde.seats or S.fighters[s].out:
		return "no sender"
	if target.out or target.hd == null or target.hd.kind == 0 or target == mover:
		return "a friend"
	if target.hd.phase == 8:
		if DirHorde._onGround(target):
			return "down"
		if DirHorde._tg(target, DirHorde.T_JC) != 0 or DirHorde._tg(target, DirHorde.T_JSB) != 0 or DirFinish.held(target) or promised(S, target):
			return "spoken for"   # a press said "slam" and it waits for it, it's on its way down from one, or it's a planned smash in flight
		return ""
	return "" if target.hd.phase >= 1 and target.hd.phase <= 5 else "gone"


## The seat whose blow sent it, or -1: the last to meet it, kept through a chain (_break marks each struck body with the same seat).
static func sender(f) -> int:
	return DirHorde._tg(f, DirHorde.T_JA) - 1 if f.hd != null and f.hd.kind != 0 else -1


## The struck body's way at speed p: along the line between the centres, held within turnDeg of the sent body's own way, and up off the ground for a
## standing body.
static func _turned(S: SimState, mover, target, line: PackedFloat64Array, p: float) -> PackedFloat64Array:
	var c: Dictionary = data()
	var sp: float = SimDetMath.hypot(mover.vx, mover.vy)
	var wx: float = mover.vx / sp
	var wy: float = mover.vy / sp
	var d: float = SimDetMath.hypot(line[0], line[1])
	var x: float = line[0] / d if d > 0.0 else wx
	var y: float = line[1] / d if d > 0.0 else wy
	var cs: float = SimDetMath.cos(float(c.turnDeg) * SimMathx.PI / 180.0)
	if x * wx + y * wy < cs:
		var sn: float = SimDetMath.sin(float(c.turnDeg) * SimMathx.PI / 180.0) * (1.0 if wx * y - wy * x >= 0.0 else -1.0)
		x = wx * cs - wy * sn
		y = wx * sn + wy * cs
	var lo: float = SimDetMath.sin(float(c.riseDeg) * SimMathx.PI / 180.0)
	if y < lo and DirFinish.height(S, target) <= float(SimHorde.data().knock.standBh) * DirBands.BH:
		y = lo
		x = (SimMathx.jsign(x) if x != 0.0 else 1.0) * sqrt(1.0 - lo * lo)
	return PackedFloat64Array([x * p, y * p])


## A beaten body in the air is sent on: the velocity it shows and the push, airCap at most. Its window opens again; it isn't one of its six blows.
static func _on(S: SimState, A, M, v: PackedFloat64Array) -> void:
	var own: PackedFloat64Array = SimBodyHit.velocity(M)
	var x: float = own[0] + v[0]
	var y: float = own[1] + v[1]
	var sp: float = SimDetMath.hypot(x, y)
	var cap: float = float(data().airCap)
	var k: float = cap / sp if sp > cap else 1.0
	if M.state == "launched":
		WorldBrunt.endFlight(S, M)
	SimJuggle.send(S, M, x * k, y * k, 0.0, {"by": A})
	DirHorde._ts(M, DirHorde.T_JA, S.fighters.find(A) + 1)
	DirHorde._ts(M, DirHorde.T_JSP, 0)
	DirHorde._ts(M, DirHorde.T_JS, S.tick + 1)
	DirHorde._ts(M, DirHorde.T_JR, 0)


## One with toughness left: its swing is off, it reels as from a heavy, and it slides along the push.
static func _knocked(S: SimState, M, v: PackedFloat64Array, p: float) -> void:
	DirHorde._spoil(S, M)
	M.hd.phase = 5
	M.hd.t = S.tick + int(SimHorde.data().hold.heavy) + int(SimHorde.data().play.reelTicks)
	_slide(S, M, v, p)
	SimFx.cue(S, M, "horde_knock", "heavy", SimHorde.KINDS[M.hd.kind])


static func _slide(S: SimState, M, v: PackedFloat64Array, p: float) -> void:
	var c: Dictionary = data().slide
	DirHorde._slideTo(S, M, v[0] / p, v[1] / p, 0.5 * minf(p, float(c.most)) * float(c.ticks) * SimConst.DT, float(c.ticks))
