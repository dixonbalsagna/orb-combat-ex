class_name SimJuggle
extends RefCounted
## The pack's juggle, the core's side (Game Design's rulings-2026-12-20.md section 2; docs/architecture/juggle.md): a broken body's
## flight, its catches, its hang, its rebound off walls and its slam. The director (Encounter's DirHorde) decides every send, catch,
## bounce, slam and when a body is down; nothing here starts a juggle by itself, draws from S.rng or names a director class.
##
## The tumble (Animation's rot; nothing in gameplay reads it): each send sets f.spin, the way it flies times SPIN_LO to SPIN_HI by its
## speed; in the air and in a slam rot turns by it (SimFighter.spin SPIN_AIR; with World's contact model on, spin also halves every
## K_HALF); a rebound turns it back at reboundKeep; a plain stop or a landing ends it, and a lying body eases upright (SPIN_FREE),
## so rot never jumps. Animation keeps 0.35 of rot for the pose in the air.
## A juggled body is in state "juggled", stepped here (SimFighter.stepFighter). Its record is f.jug (SimState.JugState), null for a
## body that has never been juggled. Phases:
##   AIR      it flies an arc from where the send found it, under hangGrav of the launched step's gravity, with no drag. The arc's
##            landing is read once at the send: if it would land in under hangTicks, its clock slows so it takes hangTicks, but
##            never below paceFloor of real pace. The pace changes time, never the path: it lands where its arc lands.
##            With the body hit on (S.bodyHitOn), a send whose own speed is fullPaceFrom or more is never slowed: it's a
##            projectile, and the speed it shows is the speed that hits (Game Design, rulings section 2, "Into the pack").
##   GROUND   it lies still where it landed, live and hittable, until the director sends it again or puts it down (its _away).
##   SLAM     it's driven straight down at slam.speed to the ground or a roof, however high.
##   SLAMMED  it lies in the crater its slam dug, until the director puts it down.
## Off the walls (rulings section 2): below ricochet.json's line (the arc's real speed), a body in the air that meets a standing
## building's face, or ground sloped minSlope or more, rebounds mirrored at reboundKeep, at most maxInRow in a row (a send starts
## the count again); the next is a plain stop: at a face it stops dead and falls, on a slope it lands. At or above the line a face
## is a plain stop (the glance and the ladder are a launched body's). A body coming down onto a roof lands on it. A rebound isn't
## a blow. A barred landmark (RL-243) is passed, as a launch passes it.
##
## The switch is data/fight/horde.json juggle.enabled, or the setup's "juggle", in a horde match: S.jugOn. Off, nothing here runs
## (send and slam refuse), no body is ever "juggled", nothing more is hashed, and a match is the same to the bit.

const NONE: int = 0      # not juggled (never yet, or another system took it out: SimJuggle.ended)
const AIR: int = 1
const GROUND: int = 2
const SLAM: int = 3
const SLAMMED: int = 4
const G_BASE: float = 1000.0   # the launched step's gravity, units a second squared (SimFighter.stepLaunched)
const LAND_EPS: float = 2.0   # units: a descending arc this near its surface lands (a backstop: an arc that grazes a falling slope lands, a tick early at most)
const MARCH_MAX: int = 600     # the landing's read: at most this many real ticks (10 s) of arc
const SPIN_LO: float = 8.0      # radians a second: a send's tumble, for a pop ...
const SPIN_HI: float = 16.0     # ... up to this at SPIN_AT (a launch's 8 to 16, with no draw)
const SPIN_AT: float = 400.0    # units a second: about the top of the juggle's sends (Combat's 150 to 400, docs/combat/pending/pile-sends), so a light and a heavy tumble apart
const HASHED: Array = ["phase", "x0", "y0", "z0", "vx", "vy", "vz", "tau", "k", "g", "left", "sends", "lands", "landT", "rebounds", "bounce", "way", "byKeys"]

static var steps: int = 0   # bodies stepped here, for tools; never a sim input
static var blind: int = 0   # tests only (juggle_check --negative-control): 1, no hang (every arc at real pace)

const LIST_STEPS: int = 32   # the landing forecast's steps that one short list of buildings serves (_under): only its cost turns on this
static var wholeTest: bool = false   # tests only: the forecast tests every building near at each step, with no short list
static var audit: bool = false       # tests only: every forecast is made again that way and compared
static var audited: int = 0          # tests only: forecasts compared
static var auditBad: int = 0         # tests only: forecasts that differed
static var listDrop: int = -1        # tests only (juggle_check --negative-control): a building the short list leaves off


## horde.json's juggle block ({} when it has none).
static func data() -> Dictionary:
	var d: Dictionary = SimHorde.data()
	return d.get("juggle", {})


static func num(k: String, dflt: float) -> float:
	return float(data().get(k, dflt))


## The data's switch. A horde match's setup may set its own ("juggle": true or false).
static func enabled() -> bool:
	return data().get("enabled", false) == true


## For a match about to start (SimCore._mSetupsA, after S.hordeOn).
static func onFor(S: SimState, setup: Dictionary) -> bool:
	return S.hordeOn and setup.get("juggle", enabled()) == true


# --------------------------------------------------------------------------------------------------------- the calls

## A send or a catch: f flies an arc from where it is at (vx, vy) units a second (vz, the send's depth part, with depth on), and the
## hang starts again. o: {"bounce": units} makes its first landing hop that far along the arc's way (the director's 1.5 bh), once.
## The director applies its own rules first (the 0.85 of the last send, no rise after a rise). False for a body that's out, a seat,
## or with the switch off.
static func send(S: SimState, f, vx: float, vy: float, vz: float = 0.0, o: Dictionary = {}) -> bool:
	if not S.jugOn or f.out or (f.hd != null and f.hd.kind == 0):
		return false
	if f.jug == null:
		f.jug = SimState.JugState.new()
	var j = f.jug
	f.state = "juggled"
	f.rush = null
	f.launchBy = null
	f.hitBits = 0   # a new flight has struck nothing (sim/core/bodyhit.gd)
	f.stateT = 0.0
	f.embedT = 0
	j.phase = AIR
	j.sends += 1
	j.rebounds = 0
	j.bounce = maxf(0.0, float(o.get("bounce", 0.0)))
	j.byKeys = ""
	if S.meetOn and o.get("by") != null:
		j.byKeys = String(o.by.keys)   # the projectile meeting: who sent it, whose tier a building it meets reads (Encounter's ask; off, as before)
	if S.meetOn:   # the projectile meeting: a new flight, its own run and its own buildings passed
		j.hold = 0
		j.passed = PackedInt32Array()
		f.meetRun = 0
		f.meetB = -1   # ... and no face held: a new flight's contact with the same wall is a new meeting
		f.meetFace = 0
	if vx != 0.0:
		j.way = 1.0 if vx > 0.0 else -1.0
	elif j.sends == 1:
		j.way = 1.0 if f.face >= 0.0 else -1.0
	_arc(S, f, j, vx, vy, vz if S.depthOn else 0.0, true)
	_tumble(f, j, vx, vy)
	SimFx.cue(S, f, "juggle_send", str(j.sends), "")
	return true


## A body hit took some of its speed (sim/core/bodyhit.gd): the arc is drawn again from where it is, at the same pace, with
## `factor` of the speed it shows. A slam is driven straight down and keeps its own.
static func slow(S: SimState, f, factor: float) -> void:
	var j = f.jug
	if j == null or j.phase != AIR or j.k <= 0.0:
		return
	_arc(S, f, j, f.vx * factor / j.k, f.vy * factor / j.k, j.vz, false)


## A catch is a send on a body already in the air: the same call, so the two never drift apart.
static func catch(S: SimState, f, vx: float, vy: float, vz: float = 0.0) -> bool:
	return send(S, f, vx, vy, vz)


## The send for a hop of `units` along the way (1 or -1; 0: the way it last flew): a 45-degree arc of that length on level ground
## under the hang's gravity (GD's ground window: a blow bounces it 0.5 bh into a fresh juggle).
static func hop(S: SimState, f, units: float, way: float = 0.0) -> bool:
	if f.jug == null and way == 0.0:
		way = 1.0 if f.face >= 0.0 else -1.0
	elif way == 0.0:
		way = f.jug.way
	var v: float = sqrt(maxf(0.0, units) * G_BASE * num("hangGrav", 0.6))
	var c: float = sqrt(0.5)
	return send(S, f, way * v * c, v * c)


## The slam: f is driven straight down at slam.speed to the ground or a roof, however high, and digs a crater by `by`'s tier there
## (the slammer: the crater's cause). Then it lies in its crater (SLAMMED) until the director puts it down. False for a body that
## isn't juggled.
static func slam(S: SimState, f, by) -> bool:
	if not S.jugOn or f.out or f.jug == null or f.state != "juggled":
		return false
	var j = f.jug
	j.phase = SLAM
	j.byKeys = by.keys if by != null else ""
	j.rebounds = 0
	j.bounce = 0.0
	f.stateT = 0.0
	f.vx = 0.0
	f.vy = -_slamSpeed()
	SimFx.cue(S, f, "juggle_slam", j.byKeys, "")
	return true


static func _slamSpeed() -> float:
	var s = data().get("slam", {})
	return float(s.get("speed", 2000.0)) if s is Dictionary else 2000.0


# ricochet.json's line, row and least slope (its own numbers, read whatever its glance switch says)
static func _ricLine() -> float:
	SimRicochet._ensure()
	return SimRicochet.line


static func _ricRow() -> int:
	SimRicochet._ensure()
	return SimRicochet.maxInRow


static func _ricTan() -> float:
	SimRicochet._ensure()
	return SimRicochet.tanMin


## A body another system has taken out of the juggle (a planner's launch, a drop, a reset to free): its juggle is closed, so f.jug.phase
## is never stale (SimFighter.stepFighter, for a body with f.jug in any state but "juggled"). The director reads f.state first.
static func ended(f) -> void:
	if f.jug.phase != NONE:
		f.jug.phase = NONE
		f.jug.left = 0


# ------------------------------------------------------------------------------------------------------------ the step

## One live tick of a juggled body (SimFighter.stepFighter).
static func step(S: SimState, f, dt: float) -> void:
	var j = f.jug
	if j == null:
		f.state = "free"
		return
	steps += 1
	if f.rush != null:
		f.rush = null   # a juggled body takes no rush: its arc is its motion
	f.stateT += dt
	if j.phase == AIR:
		_air(S, f, j, dt)
	elif j.phase == SLAM:
		_slam(S, f, j, dt)
	else:
		f.y = _surface(S, f.x, f.y, f.z)   # lying: on the ground or roof under it, which may sink (a crater) or fall
		f.vx = 0.0
		f.vy = 0.0
		SimFighter.spin(S, f, dt, SimFighter.SPIN_FREE)   # eases upright: rot never jumps


## A new arc from where f is. plan: read its landing and set the pace (a send, a hop); a rebound or a stop keeps the pace.
static func _arc(S: SimState, f, j, vx: float, vy: float, vz: float, plan: bool) -> void:
	j.x0 = f.x
	j.y0 = f.y
	j.z0 = f.z
	j.vx = vx
	j.vy = vy
	j.vz = vz
	j.tau = 0.0
	j.g = G_BASE * num("hangGrav", 0.6)
	if plan:
		var n: int = _landTicks(S, j)
		if audit:
			_auditForecast(S, j, n)
		var hang: float = num("hangTicks", 40.0)
		var full: float = num("fullPaceFrom", 0.0)   # 0: none
		var thrown: bool = S.bodyHitOn and full > 0.0 and SimDetMath.hypot(vx, vy) >= full   # a projectile: never slowed
		j.k = 1.0 if float(n) >= hang or thrown else maxf(float(n) / hang, num("paceFloor", 0.25))
		if blind == 1:
			j.k = 1.0
		j.left = int(ceil(float(n) / j.k))
	f.vx = j.vx * j.k
	f.vy = j.vy * j.k


## The arc's landing, read once: real ticks until it meets the ground or a roof under it (MARCH_MAX at most). The roofs a step is tested
## against come from a short list made once for LIST_STEPS steps (_under), not from every building near at each step. All that standingAt
## could pick in those steps is on the list, so the answer is the same to the bit.
static func _landTicks(S: SimState, j) -> int:
	var under = null
	for m in range(1, MARCH_MAX + 1):
		if (m - 1) % LIST_STEPS == 0 and not wholeTest:
			under = _under(S, j, m, mini(m + LIST_STEPS - 1, MARCH_MAX))
		var t: float = float(m) * SimConst.DT
		var x: float = SimWrap.wrap(j.x0 + j.vx * t)
		var y: float = j.y0 + j.vy * t - 0.5 * j.g * t * t
		if y <= _surface(S, x, y, j.z0 + j.vz * t, under):
			return m
	return MARCH_MAX


## The buildings the arc can be over in its steps a to b: standing, their footprint's box meeting the stretch of x and of z the arc covers in
## those steps, a unit's slack on each. null (every building near, at each step) when that stretch of x is a quarter of the world or more,
## since the query goes the shorter way round.
static func _under(S: SimState, j, a: int, b: int):
	var ta: float = float(a) * SimConst.DT
	var tb: float = float(b) * SimConst.DT
	if absf(j.vx) * (tb - ta) >= SimConst.W * 0.25:
		return null
	var za: float = j.z0 + j.vz * ta
	var zb: float = j.z0 + j.vz * tb
	var out: Array = []
	for i in WorldStructures.along(S, SimWrap.wrap(j.x0 + j.vx * ta), SimWrap.wrap(j.x0 + j.vx * tb), 1.0):
		var bl = S.buildings[i]
		var hz: float = SimBox.halfZ(bl) + 1.0
		if bl.z + hz >= minf(za, zb) and bl.z - hz <= maxf(za, zb) and i != listDrop:
			out.append(i)
	return out


static func _auditForecast(S: SimState, j, n: int) -> void:
	var was: bool = wholeTest
	wholeTest = true
	var m: int = _landTicks(S, j)
	wholeTest = was
	audited += 1
	if m != n:
		auditBad += 1


## What a body at (x, y, z) comes down on: the ground, a roof it is above, or the water. among: the only buildings to test (the forecast's
## short list), or null for every building near.
static func _surface(S: SimState, x: float, y: float, z: float, among = null) -> float:
	return maxf(WorldStructures.standingAt(S, x, y, z, 0.0, 6.0, among).y, WorldWater.surfaceAt(S, x))


## Who sent the body (send's o.by, the meeting on; a slam's slammer after it), or null.
static func _sender(S: SimState, j):
	if j.byKeys == "":
		return null
	for g in S.fighters:
		if g.keys == j.byKeys:
			return g
	return null


## The projectile meeting at a face the arc met (S.meetOn): SimMeet decides and applies it, and the arc goes on from the face by
## what it returns. Through: on its way at the speed left, past this building. Embedded: held at the face, then down. Otherwise
## the part in the face's plane at alongMul and away from the face at its speed back; the juggle's own run of rebounds still ends
## at ricochet.json maxInRow (Combat: a broken pack body's), as a stop. The sender's tier: who sent it (send's o.by, kept as byKeys), else 1.
static func _meet(S: SimState, f, j, hr: Dictionary, vx: float, vy: float, vz: float) -> void:
	var nx: float = float(hr.get("nx", 0.0))
	var nz: float = float(hr.get("nz", 0.0))
	var nl: float = sqrt(nx * nx + nz * nz)
	if nl <= 0.0:
		nx = -1.0 if vx > 0.0 else 1.0
		nz = 0.0
	else:
		nx /= nl
		nz /= nl
	var dn: float = vx * nx + vz * nz   # (the face's normal points out of it: into the face is dn < 0)
	var vi: float = maxf(0.0, -dn)
	var px: float = vx - dn * nx
	var pz: float = vz - dn * nz
	var vp: float = sqrt(px * px + vy * vy + pz * pz)
	var b = S.buildings[int(hr.b)]
	var d: Dictionary = SimMeet.meet(S, f, b, f.y, vi, vp, _sender(S, j), String(hr.face), f.x, f.z)
	SimMeet.hold(f, int(hr.b), hr, String(d.outcome))
	match String(d.outcome):
		"through":
			j.passed.append(int(hr.b))
			var m: float = float(d.throughMul)
			_arc(S, f, j, vx * m, vy * m, vz * m, false)
		"embed":
			j.hold = int(ceil(float(d.hold) * 60.0))
			j.rebounds = _ricRow()
			_arc(S, f, j, 0.0, 0.0, 0.0, false)
			f.spin = 0.0
		_:
			var am: float = float(d.alongMul)
			var away: float = float(d.away)
			if away > 0.0:
				j.rebounds += 1
				if j.rebounds > _ricRow():
					away = 0.0   # the run of rebounds ends (ricochet.json maxInRow)
			_arc(S, f, j, px * am + nx * away, vy * am, (pz * am + nz * away) if S.depthOn else 0.0, false)
			if j.vx != 0.0:
				j.way = 1.0 if j.vx > 0.0 else -1.0
			if away > 0.0:
				f.spin = -f.spin * float(SimMeet.byKind("rebound", f, 0.6))   # the tumble turns back


static func _air(S: SimState, f, j, dt: float) -> void:
	if j.hold > 0:   # the projectile meeting: embedded at the face, held there until the hold ends, then down
		j.hold -= 1
		f.vx = 0.0
		f.vy = 0.0
		return
	if j.left <= 0 and j.k < 1.0:
		j.k = 1.0   # the hang is spent: its forecast landing has passed in the air (a rebound or a stop sent it a longer way, off a cliff), so it falls on at real pace; the path is the same, only the clock
	var t1: float = j.tau + dt * j.k
	var nx: float = SimWrap.wrap(j.x0 + j.vx * t1)
	var ny: float = j.y0 + j.vy * t1 - 0.5 * j.g * t1 * t1
	var nz: float = clampf(j.z0 + j.vz * t1, SimDepth.zBack, SimDepth.zFront) if S.depthOn else f.z
	if f.meetB >= 0 and SimMeet.onFace(S, f, f.x, f.y, f.z) and _alongFace(S, f, j, dt, nx, nz):   # on the face it met: it slides along it
		t1 = dt * j.k
		nx = SimWrap.wrap(j.x0 + j.vx * t1)
		ny = j.y0 + j.vy * t1 - 0.5 * j.g * t1 * t1
		nz = clampf(j.z0 + j.vz * t1, SimDepth.zBack, SimDepth.zFront) if S.depthOn else f.z
	if j.left > 0:
		j.left -= 1
	if ny > SimConst.CEILING:   # the ceiling: it comes down from there
		f.x = nx
		f.y = SimConst.CEILING
		f.z = nz
		_arc(S, f, j, j.vx, minf(j.vy - j.g * t1, 0.0), j.vz, false)
		SimFighter.spin(S, f, dt, SimFighter.SPIN_AIR)
		return
	if _walls(S, f, j, t1, nx, ny, nz):
		SimFighter.spin(S, f, dt, SimFighter.SPIN_AIR)
		return
	var surf: float = _surface(S, nx, ny, nz)
	if ny <= surf or (ny <= surf + LAND_EPS and j.vy - j.g * t1 < 0.0):   # (within LAND_EPS on the way down: it lands)
		var vxh: float = j.vx
		var vyh: float = j.vy - j.g * t1
		if not _offSlope(S, f, j, nx, surf, nz, vxh, vyh, dt):
			_land(S, f, j, nx, surf, nz, vxh)
		return
	j.tau = t1
	f.x = nx
	f.y = ny
	f.z = nz
	f.vx = j.vx * j.k
	f.vy = (j.vy - j.g * t1) * j.k
	SimFighter.spin(S, f, dt, SimFighter.SPIN_AIR)


## A body on the face it met whose arc would take it into it: a new arc from here without the speed into the face, so it goes on along
## it at what is left, with no loss. Where depth can't carry the part in z (depth off, or at the depth's limit) the part in x goes too,
## and it goes straight up or down the face. True when it made a new arc.
static func _alongFace(S: SimState, f, j, dt: float, nx: float, nz: float) -> bool:
	SimMeet.faceNormal(S, f)
	var ax: float = SimBox.nx
	var az: float = SimBox.nz
	if SimWrap.sdx(f.x, nx) * ax + (nz - f.z) * az >= -SimMeet.INTO:
		return false
	var vx: float = j.vx
	var vz: float = j.vz
	var vn: float = vx * ax + vz * az
	if vn < 0.0:
		vx -= vn * ax
		vz -= vn * az
	if not S.depthOn:
		vz = 0.0
	var h: float = dt * j.k
	var dz: float = clampf(f.z + vz * h, SimDepth.zBack, SimDepth.zFront) - f.z if S.depthOn else 0.0
	if vx * h * ax + dz * az < -SimMeet.INTO:
		vx = 0.0
		vz = 0.0
	_arc(S, f, j, vx, j.vy - j.g * j.tau, vz, false)
	return true


## A standing building's face or roof on this tick's path: a rebound, a plain stop or a landing on the roof. True when it met one.
static func _walls(S: SimState, f, j, t1: float, nx: float, ny: float, nz: float) -> bool:
	var body: Array = WorldLanes.body()
	var list: Array = WorldStructures.along(S, f.x, nx, body[0] + 64.0)
	list = list.filter(func(i): return not WorldBrunt.passes(S, S.buildings[i]) and not (S.meetOn and (j.passed.has(i) or i == f.meetB)))   # a barred landmark is passed only with the meeting off (RL-519); meeting on, one this send went through, or whose face it's on
	if list.is_empty():
		return false
	var hr: Dictionary = WorldStructures.sweep(S, list, f.x, f.y, f.z, nx, ny, nz, body[0], body[1], body[2], true)
	if S.meetOn:   # World: a send fast enough to go through a front-row house breaks it as it passes in front (WorldBrunt.reachHit; brunt.json reachBH); a lighter one passes
		hr = WorldBrunt.reachHit(S, f, list, hr, f.x, f.y, nx, ny, true, j.vx, j.vy - j.g * t1, _sender(S, j))
	if not hr.hit:
		return false
	var th: float = j.tau + (t1 - j.tau) * float(hr.t)
	var vxh: float = j.vx
	var vyh: float = j.vy - j.g * th
	var vzh: float = j.vz
	f.x = float(hr.x)
	f.y = float(hr.y)
	f.z = float(hr.z) if S.depthOn else f.z
	if String(hr.face) == "top":
		_land(S, f, j, f.x, f.y, f.z, vxh)   # down onto a roof
		return true
	var sfc: float = _surface(S, f.x, f.y, f.z)
	if f.y < sfc:   # the ground came first, before the face: it lands at the face's foot, never a tick under its floor (Animation's find, 2026-12-21)
		_land(S, f, j, f.x, sfc, f.z, vxh)
		return true
	if S.meetOn and String(hr.face) != "bottom":   # the projectile meeting (sim/core/meet.gd): one rule for every sent body
		_meet(S, f, j, hr, vxh, vyh, vzh)
		return true
	var sp: float = sqrt(vxh * vxh + vyh * vyh + vzh * vzh)
	var nxh: float = float(hr.get("nx", 0.0))
	var nzh: float = float(hr.get("nz", 0.0))
	if String(hr.face) != "bottom" and sp < _ricLine() and j.rebounds < _ricRow():
		var keep: float = num("reboundKeep", 0.6)
		var dn: float = vxh * nxh + vzh * nzh
		j.rebounds += 1
		_arc(S, f, j, (vxh - 2.0 * dn * nxh) * keep, vyh * keep, (vzh - 2.0 * dn * nzh) * keep if S.depthOn else 0.0, false)
		if j.vx != 0.0:
			j.way = 1.0 if j.vx > 0.0 else -1.0
		f.spin = -f.spin * keep   # the tumble turns back
		SimFx.cue(S, f, "juggle_rebound", str(j.rebounds), "face")
		return true
	j.rebounds = _ricRow()   # a plain stop: dead at the face, then down along it
	_arc(S, f, j, 0.0, 0.0, 0.0, false)
	f.spin = 0.0
	SimFx.cue(S, f, "juggle_rebound", "0", "stop")
	return true


## Ground sloped minSlope or more under a body coming down below the line: a rebound off it, mirrored about its normal. True when
## it rebounded (else it lands).
static func _offSlope(S: SimState, f, j, x: float, surf: float, z: float, vxh: float, vyh: float, dt: float) -> bool:
	var st: Dictionary = WorldStructures.standingAt(S, x, surf + 1.0, z)
	if String(st.kind) != "ground" or surf > WorldTerrain.groundY(S, x, z):
		return false   # a roof or the water: flat
	var sp: float = sqrt(vxh * vxh + vyh * vyh)
	if sp >= _ricLine() or j.rebounds >= _ricRow():
		return false
	var s: float = (WorldTerrain.groundY(S, SimWrap.wrap(x + SimConst.COL), z) - WorldTerrain.groundY(S, SimWrap.wrap(x - SimConst.COL), z)) / (2.0 * SimConst.COL)
	if absf(s) < _ricTan():
		return false
	var nn: float = sqrt(1.0 + s * s)
	var gx: float = -s / nn   # the ground's normal in the line's plane
	var gy: float = 1.0 / nn
	var dn: float = vxh * gx + vyh * gy
	if dn >= 0.0:
		return false   # leaving it already
	var keep: float = num("reboundKeep", 0.6)
	f.x = x
	f.y = surf
	f.z = z
	j.rebounds += 1
	_arc(S, f, j, (vxh - 2.0 * dn * gx) * keep, (vyh - 2.0 * dn * gy) * keep, 0.0, false)
	if j.vx != 0.0:
		j.way = 1.0 if j.vx > 0.0 else -1.0
	f.spin = -f.spin * keep
	SimFx.cue(S, f, "juggle_rebound", str(j.rebounds), "slope")
	SimFighter.spin(S, f, dt, SimFighter.SPIN_AIR)
	return true


## A landing: the send's bounce if it has one left (a hop along the arc's way, a fresh hang), else it lies there (GROUND).
static func _land(S: SimState, f, j, x: float, y: float, z: float, vx: float) -> void:
	f.x = x
	f.y = y
	f.z = z
	j.lands += 1
	j.landT = S.tick
	j.left = 0
	if j.bounce > 0.0:
		var b: float = j.bounce
		j.bounce = 0.0
		if vx != 0.0:
			j.way = 1.0 if vx > 0.0 else -1.0
		var v: float = sqrt(b * G_BASE * num("hangGrav", 0.6))
		var c: float = sqrt(0.5)
		_arc(S, f, j, j.way * v * c, v * c, 0.0, true)
		_tumble(f, j, j.vx, j.vy)
		SimFx.cue(S, f, "juggle_land", str(j.lands), "bounce")
		return
	j.phase = GROUND
	f.vx = 0.0
	f.vy = 0.0
	f.spin = 0.0
	SimFx.cue(S, f, "juggle_land", str(j.lands), "lie")


## A send's tumble: the way it flies times SPIN_LO to SPIN_HI by its speed (no draw).
static func _tumble(f, j, vx: float, vy: float) -> void:
	var sp: float = sqrt(vx * vx + vy * vy)
	f.spin = j.way * (SPIN_LO + (SPIN_HI - SPIN_LO) * minf(1.0, sp / SPIN_AT))


static func _slam(S: SimState, f, j, dt: float) -> void:
	var sp: float = _slamSpeed()
	var ny: float = f.y - sp * dt
	var surf: float = _surface(S, f.x, ny, f.z)
	if ny > surf:
		f.y = ny
		f.vx = 0.0
		f.vy = -sp
		SimFighter.spin(S, f, dt, SimFighter.SPIN_AIR)
		return
	f.y = surf
	f.vx = 0.0
	f.vy = 0.0
	j.phase = SLAMMED
	f.spin = 0.0
	j.lands += 1
	j.landT = S.tick
	var by = null
	for g in S.fighters:
		if g.keys == j.byKeys:
			by = g
	var st: Dictionary = WorldStructures.standingAt(S, f.x, surf + 1.0, f.z)
	if String(st.kind) == "ground" and by != null:   # a crater by the slammer's tier (on a roof, none: the first cut)
		WorldStructures.holeKept = f.hd != null and f.hd.kind != 0 and WorldBrunt.sendTier(S, by) <= 2   # a felled pack body at tiers 1 and 2 breaks no house by its hole (rulings-2026-12-22.md section 11, condition 1)
		WorldCrater.dig(S, f.x, WorldCrater.impactEnergy(sp, by.tier, S), by, "impact", 0.0, 1.0, false, f.z)
		WorldStructures.holeKept = false
		if WorldTerrain.seaAt(S, f.x):
			SimFx.splash(S, f.x, surf + 10.0, 14, f.z)
		else:
			SimFx.debris(S, f.x, surf + 8.0, 12, "#6d6a66", 500.0, f.z)
			SimFx.dust(S, f.x, surf, 4, "", f.z)
		SimFx.ring(S, f.x, surf + 10.0, 700.0 + sp * 0.2, "#ffffff", 0.45, 10.0, f.z)
		SimFx.shake(S, SimMathx.jmin(30.0, sp * 0.01), f.x, f.z)
	SimFx.cue(S, f, "juggle_land", str(j.lands), "slam")
