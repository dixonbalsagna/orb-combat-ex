class_name DirWalls
## The walls' director side (ADR 0015; Game Design's docs/design/rulings-2026-12-19.md sections 1, 4 and 5), only with S.wallsOn
## (Simulation's switch: data/combat/depth.json walls, off on main; a setup's "walls"). Simulation's contact (SimFighter.contactLine)
## stops a body's own movement at a building's face at the line; a rush is left out of it, so the rest is here:
##   over    a body closing on its target (closing: a lunge, a zip, a chase, an exchange's close, the flight strike's loop, a pack body's
##           step, and the meeting after a dare) arcs over a standing building between where its rush began and where it ends: he is
##           held above a line from his start to the building's near roof corner (walls.clearBh over the roof), along it, and down a line
##           from its far corner to the rush's end. It never ploughs through, and climbs walls.riseBh a tick at most, short of the face until it is
##           high enough. For every fighter: depth.md section 5's split by care is not made here (plain_fight's rule). A body sent by a
##           blow (a recoil shove, a pop, Pile-On's medium send) never arcs (Game Design's ruling on section 2, 19 December). Sent as a rush at walls.sendLine or faster into
##           a building, World's brunt takes him there (DirLaunch._wallsSend); otherwise it stops a skin short of the first face (stopShort).
##           The burst's shove (DirInterrupt.burst) is a shove, never a send, whatever its speed (Combat): the contact stops it at a face.
##   out     a body put inside a standing building at the line this tick (a rush that ended in one, a meeting that stopped a body
##           a little past a face, an exchange's placement, a spawn) is put at the nearest clear place (SimFighter.lineWayOut) on
##           the same tick, so none is drawn inside one. A body that comes to inside one after a knock or a throw (f.wallIn not 0)
##           is left: it walks or flies out, or is walked out (SimFighter.wayOut), with no jump. A rush that starts inside a
##           building doesn't arc over it (need). Bodies the contact leaves alone are left alone here too: a launched or down body
##           (World's brunt), and a pack body while a swing turns (SimSwing._packOut eases it out).
##   climb   the computer and the pack (steer): a body whose stick drives it along the line into a standing building ahead within
##           walls.lookBh, below that roof plus walls.clearBh, climbs: it rises over the roof by clearBh (1 bh) and comes on. A retreat
##           is the same, so the computer slides up a face and over it, and never keeps pressing into a wall.
##   open    a pack body's circling place inside a standing building takes the nearest open place on its circle (openAt; DirHorde).
## Numbers: data/director/interrupts.json walls. With the walls off nothing here runs or reads, except the meeting: with it on, a send (Rush.send) still meets buildings (tick).


static func cfg() -> Dictionary:
	return DirInterrupt.data().get("walls", {})


## After the fighters' step and the director's placements (DirExchange.dirUpdate, last): the rushes arc over, and a body put inside this tick is put out.
static func tick(S: SimState) -> void:
	if not (S.wallsOn or S.meetOn) or S.depthOn:
		return   # (the meeting on and the walls off: only a send meets; nothing else here runs)
	var easing: bool = S.hordeOn and S.swing != null and S.swing.active
	for f in S.fighters:
		if S.hordeOn and f.out:
			continue
		if f.rush != null:
			if S.meetOn and (f.rush.send or (S.wallsOn and not closing(S, f))) and _meetSend(S, f):   # (the walls off: a send only, a fighter's own move passes as before; a closing rush, the meeting after a dare, is never a send: it arcs)
				continue   # a send met a face this tick (the projectile meeting): it flies on by what the meeting decided
			if S.wallsOn and closing(S, f):
				_over(S, f)
			continue
		if f.state == "launched" or f.state == "down" or f.state == "juggled":
			continue   # World's brunt: a body in flight, or lying where a knock brought it down; a juggled body is the juggle's (its own contact, SimJuggle)
		if not S.wallsOn or f.wallIn != 0:
			continue   # knocked or thrown in: it walks out (SimFighter.wayOut)
		if easing and f.hd != null and f.hd.kind != 0:
			continue   # the swing eases a carried pack body out over its turn (SimSwing._packOut), never in one tick
		if inside(S, f.x, f.y, f.z) == null:
			continue
		SimFighter.lineWayOut(S, f.x, f.y, f.z)
		if SimFighter.outY != f.y:
			f.y = SimFighter.outY
			f.vy = maxf(f.vy, 0.0)
		else:
			var way: float = 1.0 if SimWrap.sdx(f.x, SimFighter.outX) >= 0.0 else -1.0
			f.x = SimFighter.outX
			if f.vx * way < 0.0:
				f.vx = 0.0


## The walls (Game Design's ruling on section 2, 19 December): a body sent by a blow (a point rush: a knock-back's drift or slide, a recoil, a
## pop or a spike, a throw apart, Pile-On's medium send) whose way meets a standing building at the line stops a skin short of its first face:
## the same speed over a shorter way, no lodge, no pin. Its way is known when it is sent (straight, or Rush.arc's bow, as SimFighter.rushAt
## steps it from where he is), so the stop is made then, with no state of its own: r's end point moves (and a bow's size, in proportion,
## checked clear again), and the ticks it returns are the rush's in proportion to the shorter way (one at least). The walls off, depth on, a
## rush with a target (it arcs) or a loop: ticks as given, r untouched. A send at walls.sendLine or faster that World's brunt takes
## (DirLaunch._wallsSend) never comes here.
static func stopShort(S: SimState, f, r, ticks: float) -> float:
	r.send = true   # every send calls this: the meeting reads it with the walls off (Rush.send)
	if not S.wallsOn or S.depthOn or r.tgt != null or r.loop != 0 or S.meetOn:
		return ticks   # (the meeting on: the send keeps its whole way, and meets the face when it gets there, _meetSend)
	var sx: float = f.x
	var sy: float = f.y
	var z: float = f.z
	var u: float = _firstIn(S, sx, sy, r.px, r.py, r.arc, z)
	if u > 1.0:
		return ticks   # clear all the way
	var whole: float = _len(sx, sy, r.px, r.py, r.arc, 1.0)
	var us: float = maxf(0.0, u - SimDepth.SKIN / maxf(whole, 1.0))
	var arc: float = r.arc
	var e: PackedFloat64Array = _at(sx, sy, r.px, r.py, arc, us)
	if r.arc != 0.0:   # a bow: the shorter way keeps its bow in proportion to its chord, and is checked clear again (a little shorter each time)
		var chord: float = SimDetMath.hypot(SimWrap.sdx(sx, r.px), r.py - sy)
		var k: int = 0
		while k < 10:
			e = _at(sx, sy, r.px, r.py, r.arc, us)
			arc = r.arc * SimDetMath.hypot(SimWrap.sdx(sx, e[0]), e[1] - sy) / maxf(chord, 1.0)
			if us <= 0.0 or _firstIn(S, sx, sy, e[0], e[1], arc, z) > 1.0:
				break
			us = maxf(0.0, us - 0.1)
			k += 1
		if us <= 0.0 or k >= 10:
			us = 0.0
			e = PackedFloat64Array([sx, sy])
			arc = 0.0
	var part: float = _len(sx, sy, r.px, r.py, r.arc, us)
	r.px = SimWrap.wrap(e[0])
	r.py = e[1]
	r.arc = arc
	return maxf(1.0, round(ticks * part / maxf(whole, 1.0e-6)))


## The projectile meeting for a send (S.meetOn; Game Design's rulings-2026-12-19.md section 2 as amended, a hit body is a projectile;
## docs/architecture/projectile-meet.md, Encounter's part): every point rush that isn't a launch (a knock-back's drift or slide, a recoil,
## a pop or a spike, a throw apart, Pile-On's sends) meets the first building face its next step crosses (WorldStructures.sweep, the
## juggle's own test, a building it already overlaps passed). It's met there, now: the body is put at the face, SimMeet.meet decides and
## applies it with the way's own pace at that point (unboosted: the rush's), and the body goes on by what it returns, for what's left of
## the rush's time. Through: on along its way at the speed left (the building it's in is passed). Embedded: held at the face
## (WorldBrunt.holdBody), the rush over. Otherwise the part along the face at alongMul and away from it at the speed back; a stop keeps
## only the part along. Down onto a roof: it stops on it. No state of its own: the rush's own fields say where it is on its way. The
## sender's tier is World's reading (WorldBrunt._sender); a pack body takes none (tier 1), as the juggle's. True when it met one.
static func _meetSend(S: SimState, f) -> bool:
	var r = f.rush
	if r.tgt != null or r.loop != 0:
		return false
	var dt: float = SimConst.DT
	var remN: float = r.end - S.T - dt   # the next step's (S.T moves on a tick before the core steps it, SimFighter.stepRush)
	if remN <= 0.0:
		return false
	var x0: float = r.x0 if r.dur > 0.0 else f.x   # (a rush not yet stepped, sent this tick: its first step takes where he is, and remN as its time)
	var y0: float = r.y0 if r.dur > 0.0 else f.y
	var dur: float = r.dur if r.dur > 0.0 else remN
	var uC: float = clampf(1.0 - remN / dur, 0.0, 1.0)   # where he is on its way (a bow's reckoning)
	var uN: float = clampf(1.0 - (remN - dt) / dur, 0.0, 1.0)   # ... and where the next step puts him
	var p2: PackedFloat64Array
	if remN <= dt:
		p2 = PackedFloat64Array([r.px, r.py])   # its last step: to the end
	elif r.arc != 0.0:
		p2 = _at(x0, y0, r.px, r.py, r.arc, uN)
	else:
		p2 = PackedFloat64Array([SimWrap.wrap(f.x + SimWrap.sdx(f.x, r.px) * dt / remN), f.y + (r.py - f.y) * dt / remN])
	var body: Array = WorldLanes.body()
	var list: Array = WorldStructures.along(S, f.x, p2[0], float(body[0]) + 64.0)
	list = list.filter(func(i): return not WorldBrunt.passes(S, S.buildings[i]))   # a barred landmark is passed only where walls are not solid (RL-519)
	if list.is_empty():
		return false
	var hr: Dictionary = WorldStructures.sweep(S, list, f.x, f.y, f.z, p2[0], p2[1], f.z, float(body[0]), float(body[1]), float(body[2]), true)
	if not hr.hit or String(hr.face) == "bottom":
		return false
	var vx: float
	var vy: float
	if r.arc == 0.0:
		vx = SimWrap.sdx(f.x, r.px) / remN   # a straight rush's pace: what's left of its way over what's left of its time
		vy = (r.py - f.y) / remN
	else:
		var uh: float = uC + (uN - uC) * float(hr.t)
		var ua: float = maxf(0.0, uh - 0.01)
		var ub: float = minf(1.0, uh + 0.01)
		var pa: PackedFloat64Array = _at(x0, y0, r.px, r.py, r.arc, ua)
		var pb: PackedFloat64Array = _at(x0, y0, r.px, r.py, r.arc, ub)
		vx = SimWrap.sdx(pa[0], pb[0]) / ((ub - ua) * dur)   # a bow's tangent there
		vy = (pb[1] - pa[1]) / ((ub - ua) * dur)
	var rem: float = remN + dt
	f.x = SimWrap.wrap(float(hr.x))
	f.y = float(hr.y)
	if String(hr.face) == "top":
		f.rush = null   # down onto a roof: it stops on it
		f.vx = 0.0
		f.vy = 0.0
		return true
	var nx: float = float(hr.get("nx", 0.0))
	if nx == 0.0:
		nx = -1.0 if vx > 0.0 else 1.0
	nx = 1.0 if nx > 0.0 else -1.0   # (the face's outward normal along x: depth is off here)
	var dn: float = vx * nx
	var vi: float = maxf(0.0, -dn)
	var px: float = vx - dn * nx
	var vp: float = SimDetMath.hypot(px, vy)
	var by = null if SimMeet.isPack(f) else WorldBrunt._sender(S, f)
	var d: Dictionary = SimMeet.meet(S, f, S.buildings[int(hr.b)], f.y, vi, vp, by, String(hr.face), f.x, f.z)
	match String(d.outcome):
		"through":
			var m: float = float(d.throughMul)
			_goOn(S, f, vx * m, vy * m, rem)
		"embed":
			f.rush = null
			f.vx = 0.0
			f.vy = 0.0
			WorldBrunt.holdBody(S, f, float(d.hold))
		_:
			var am: float = float(d.alongMul)
			_goOn(S, f, px * am + nx * float(d.away), vy * am, rem)
	return true


## A send going on from where it is at (vx, vy), units a second, for rem seconds: a point rush of its own (the core steps it, its first
## step taking where it began). Under a unit of way, it stops there.
static func _goOn(S: SimState, f, vx: float, vy: float, rem: float) -> void:
	if SimDetMath.hypot(vx, vy) * rem < 1.0:
		f.rush = null
		f.vx = 0.0
		f.vy = 0.0
		return
	var r2 := SimState.Rush.new()
	r2.send = true   # a send's way on after it met a face
	r2.px = SimWrap.wrap(f.x + vx * rem)
	r2.py = f.y + vy * rem
	r2.pz = f.z
	r2.end = S.T + rem
	f.rush = r2


## Where a rush from (sx, sy) to (px, py) with bow arc is at u (0 to 1): SimFighter.rushAt's own sums, the floor left out. [x, y].
static func _at(sx: float, sy: float, px: float, py: float, arc: float, u: float) -> PackedFloat64Array:
	var bx: float = SimWrap.sdx(sx, px)
	var by: float = py - sy
	var x: float = sx + bx * u
	var y: float = sy + by * u
	if arc != 0.0:
		var bl: float = SimDetMath.hypot(bx, by)
		var bow: float = arc * 4.0 * u * (1.0 - u)
		if bl > 0.0:
			x += -by / bl * bow
			y += bx / bl * bow
		else:
			y += bow
	return PackedFloat64Array([SimWrap.wrap(x), y])


## The length of that way from its start to u (a straight one exactly; a bow by 32 chords).
static func _len(sx: float, sy: float, px: float, py: float, arc: float, u: float) -> float:
	if arc == 0.0:
		return SimDetMath.hypot(SimWrap.sdx(sx, px), py - sy) * u
	var n: int = 32
	var out: float = 0.0
	var a: PackedFloat64Array = _at(sx, sy, px, py, arc, 0.0)
	for k in range(1, n + 1):
		var b: PackedFloat64Array = _at(sx, sy, px, py, arc, u * float(k) / float(n))
		out += SimDetMath.hypot(SimWrap.sdx(a[0], b[0]), b[1] - a[1])
		a = b
	return out


## The first u (0 to 1) where that way's body enters a standing building (the contact's test, inside), found to a hair; above 1 when it
## never does. A building it starts in is not one it enters (it is no wall to him: SimFighter.contactLine). Samples at half the
## body's half width along it, then halves the last gap 20 times. Reads only.
static func _firstIn(S: SimState, sx: float, sy: float, px: float, py: float, arc: float, z: float) -> float:
	var n: int = maxi(8, int(ceil(_len(sx, sy, px, py, arc, 1.0) / maxf(1.0, 0.5 * SimDepth.rx))))
	var lo: float = 0.0
	var out: bool = inside(S, sx, sy, z) == null
	for k in range(1, n + 1):
		var u: float = float(k) / float(n)
		var p: PackedFloat64Array = _at(sx, sy, px, py, arc, u)
		if inside(S, p[0], p[1], z) == null:
			lo = u
			out = true
			continue
		if not out:
			continue   # still in the one it started in
		var hi: float = u
		for i in range(20):
			var m: float = 0.5 * (lo + hi)
			var q: PackedFloat64Array = _at(sx, sy, px, py, arc, m)
			if inside(S, q[0], q[1], z) == null:
				lo = m
			else:
				hi = m
		return lo
	return 2.0


## Whether f's rush closes on a target, so it arcs (Game Design, 19 December): a fighter rush homes on its target (Rush.tgt), and the meeting
## after a dare is a point rush of both (DirBands.meet: the one who answered is on his way in with MEET, and the dared rushes to meet him).
## A point rush that is neither is a body sent by a blow. Reads only.
static func closing(S: SimState, f) -> bool:
	if f.rush.tgt != null:
		return true
	if DirBands.pending(f) and (DirInterrupt.gi(f, DirInterrupt.APPR_REQ) & DirBands.MEET) != 0:
		return true
	for o in S.fighters:   # (the one who answered: any other fighter on his way in with MEET; a meeting is the two of a dare)
		if o != f and DirBands.pending(o) and (DirInterrupt.gi(o, DirInterrupt.APPR_REQ) & DirBands.MEET) != 0:
			return true
	return false


## The rush of f arcs over what stands between its start and its end. Each tick, after its step: he is held at or above the arc's height
## at his place along the rush (need). A rush that hasn't taken a step yet is left to its first. He climbs walls.riseBh a tick at most: a face
## close by where the rush begins would else stand him on its roof in one. Until he is high enough he is kept short of that face (_shortOf). A
## bowed rush or a loop is worked out from its start afresh each tick, so it takes the height at once.
static func _over(S: SimState, f) -> void:
	var r = f.rush
	if r.dur <= 0.0:
		return
	var tx: float
	var ty: float
	if r.loop != 0:
		tx = r.tgt.x + r.ls * r.lr   # a loop ends at the circle's far side, at its centre's height
		ty = r.tgt.y + r.lm
	else:
		tx = r.tgt.x + r.off if r.tgt != null else r.px
		ty = r.tgt.y if r.tgt != null else r.py
	var n: float = need(S, r.x0, r.y0, tx, ty, f.x, f.z)
	if f.y >= n:
		return
	var cap: float = float(cfg().get("riseBh", 0.0)) * DirInterrupt.BH   # 0 or none: the height at once
	if cap <= 0.0 or n - f.y <= cap or r.loop != 0 or r.arc != 0.0:
		f.y = n
	else:
		f.y += cap
		_shortOf(S, f, r.x0, tx)
	if f.vy < 0.0:
		f.vy = 0.0


## A body still climbing toward a roof is kept short of its face: back along its rush from x0 toward x1, never behind where the rush began.
## More than once for a row of houses, where the one behind may stand too tall for him too.
static func _shortOf(S: SimState, f, x0: float, x1: float) -> void:
	var way: float = 1.0 if SimWrap.sdx(x0, x1) >= 0.0 else -1.0
	var s: float = SimWrap.sdx(x0, f.x) * way   # how far along the rush he is
	for k in range(4):
		var b = inside(S, f.x, f.y, f.z)
		if b == null:
			return
		SimBox.span(b, f.z, SimDepth.rx, SimDepth.rz)
		var face: float = SimWrap.sdx(x0, b.x + (SimBox.lo if way > 0.0 else SimBox.hi)) * way - SimDepth.SKIN
		if s <= maxf(0.0, face):
			return   # it began against this one
		s = maxf(0.0, face)
		f.x = SimWrap.wrap(x0 + s * way)


## The arc's height at x for a rush from (x0, y0) to (x1, y1) at depth z: over every standing building the line meets between them, a line
## up from the start to its near roof corner, its roof (walls.clearBh over it), and a line down from its far corner to the end; the highest of
## these. -INF where none rises. A building the rush starts inside is no wall to him (SimFighter.contactLine) and gives no height. A building
## the rush ends inside keeps him on its roof to the end. Past the rush's end the line down stays at the end's height (his target can draw
## back under him, and the line carried on would climb). Reads only.
## A rush that ends on the building's roof, or in the air over it, may come down to that height once it's over the roof: held clearBh up it
## would never get there, and a seat's blow waits until it does (DirHorde._pace; Encounter, 28 December).
static var roofEndForTests: bool = true   # tests only: false, held clearBh over the roof to the end, as it was
static func need(S: SimState, x0: float, y0: float, x1: float, y1: float, x: float, z: float) -> float:
	var span: float = SimWrap.sdx(x0, x1)
	var dir: float = 1.0 if span >= 0.0 else -1.0
	var len_: float = absf(span)
	var s: float = SimWrap.sdx(x0, x) * dir   # how far along the rush he is
	var clear: float = maxf(SimDepth.SKIN, float(cfg().get("clearBh", 0.0)) * DirInterrupt.BH)   # over the roof by walls.clearBh, as the climb
	var best: float = -INF
	for bi in WorldStructures.along(S, x0, x1, SimDepth.rx):
		var b = S.buildings[bi]
		if not b.alive or not SimBox.span(b, z, SimDepth.rx, SimDepth.rz):
			continue
		var sa: float = SimWrap.sdx(x0, b.x + SimBox.lo) * dir
		var sb: float = SimWrap.sdx(x0, b.x + SimBox.hi) * dir
		var near_: float = minf(sa, sb)
		var far_: float = maxf(sa, sb)
		if far_ <= 0.0 or near_ >= len_:
			continue   # behind where it began, or past its end
		var gy: float = WorldStructures.baseY(S, b)
		if near_ <= 0.0 and y0 >= gy - 2.0 * SimDepth.ry and y0 <= gy + WorldStructures.curH(b) and SimBox.meets(b, x0, z, SimDepth.rx, SimDepth.rz):
			continue   # it began inside this one: no wall to him until he is clear, so nothing to arc over
		var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b) + clear
		var h: float
		if s < near_:
			h = y0 + (top - y0) * (s / near_) if near_ > 0.0 else top
		elif s <= far_ or far_ >= len_:
			h = top
			if far_ >= len_ and roofEndForTests and y1 >= top - clear:
				h = minf(top, maxf(top - clear + SimDepth.SKIN, y1))
		else:
			h = top + (y1 - top) * minf(1.0, (s - far_) / (len_ - far_))
		best = maxf(best, h)
	return best


## The climb (section 4's "over", and the computer's retreat): a body steered by the computer (a duel's, a partner's, the pack's) whose stick
## drives it along the line into a standing building ahead within walls.lookBh, or over one, below that roof plus walls.clearBh, rises: its
## stick goes up, and the contact slides it up the face. Over the roof by clearBh it comes on as it was going, and holds that height until
## it is past. No draw.
## reach: how far along the line the place it is going to is (none: no end). A building past that place isn't in its way: a target with a house at
## its back, or in a gap between two, is flown at and come down to, never climbed over.
static func steer(S: SimState, f, i: SimIntent, reach: float = INF) -> void:
	if not S.wallsOn or S.depthOn or f.rush != null or (f.state != "free" and f.state != "charging") or absf(i.mx) < 0.05:
		return
	var c: Dictionary = cfg()
	var dir: float = 1.0 if i.mx > 0.0 else -1.0
	var look: float = minf(float(c.get("lookBh", 0.0)) * DirInterrupt.BH, reach)
	var clear: float = float(c.get("clearBh", 0.0)) * DirInterrupt.BH
	var top: float = ahead(S, f.x, f.y - clear, f.z, dir, look, true)   # (a roof up to clearBh under his feet still counts: he goes over it by that much)
	if top > -INF and f.y < top + clear:
		i.my = 1.0
		if aheadNear >= 0.0 and aheadNear < 0.5 * clear:
			i.mx = 0.0   # at the face: straight up until he's clear, then on (he never presses a face)


## The roof of the highest standing building the line meets ahead of a body at (x, y, z), going the way of dir, whose near face is within
## look and whose roof is above y; -INF for none. A building he is past is not ahead; one he is over counts only with over. Sets aheadNear.
## Reads only the world.
static var aheadNear: float = -1.0   # ahead's: how far ahead the near face of the building it gave is (-1 when he is over it, or none)


static func ahead(S: SimState, x: float, y: float, z: float, dir: float, look: float, over: bool = false) -> float:
	var best: float = -INF
	aheadNear = -1.0
	for bi in WorldStructures.along(S, x, SimWrap.wrap(x + dir * look), SimDepth.rx):
		var b = S.buildings[bi]
		if not b.alive or not SimBox.span(b, z, SimDepth.rx, SimDepth.rz):
			continue
		var sa: float = SimWrap.sdx(x, b.x + SimBox.lo) * dir
		var sb: float = SimWrap.sdx(x, b.x + SimBox.hi) * dir
		if minf(sa, sb) > look or maxf(sa, sb) <= 0.0 or (minf(sa, sb) < 0.0 and not over):
			continue
		var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		if (top > y or (over and minf(sa, sb) < 0.0)) and top > best:
			best = top
			aheadNear = minf(sa, sb) if minf(sa, sb) >= 0.0 else -1.0
	return best


## The first standing building a body at strip (x, y), depth z, is inside (the contact's own test: its footprint widened by the body, and from
## 2 ry under its base to its roof), or null. Reads only.
static func inside(S: SimState, x: float, y: float, z: float):
	for bi in WorldStructures.near(S, x, SimDepth.rx + 400.0):
		var b = S.buildings[bi]
		if not b.alive or not SimBox.meets(b, x, z, SimDepth.rx, SimDepth.rz):
			continue
		var gy: float = WorldStructures.baseY(S, b)
		if y >= gy - 2.0 * SimDepth.ry and y <= gy + WorldStructures.curH(b):
			return b
	return null


## Whether a body could be at (x, y, z) clear of every standing building: the walls off, or not inside one.
static func openAt(S: SimState, x: float, y: float, z: float) -> bool:
	return not S.wallsOn or S.depthOn or inside(S, x, y, z) == null
