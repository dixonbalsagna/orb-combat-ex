class_name SimRings
extends RefCounted
## Two rings on one planet (Game Design's rulings-2026-12-19.md section 9.7; docs/architecture/rings.md), step 1: in a match of
## two fights (SimStage) on a field world, each fight may run on a line of its own. Each player's ring is the loop round the
## planet through them and their enemy. While the rings are split, the fields of S that belong to a line (the frame, the swing,
## the buildings' poses and index, the strip's marks and water) are a fight's own, swapped with S's as the fight is
## (SimStage._swap), and each fight's swing turns its own line in its own tick, answering to its own pair. The planet, its store,
## the buildings' records and what they've taken stay shared, so a crater made on one ring is there when the other comes near.
##
## Each body lives on its own ring and has a true place on the planet. The other ring's bodies are met where they truly are:
## standIn puts a body of another fight into the line of the fight in S, as strip x and depth (its distance off this line), and
## SimCross's shots, beams and mines test them there, depth and all, by the friend rule (a hit lands only on the thrower's
## enemies). Blows and aimed shots stay on one ring. No body changes rings but at a merge, when the lines coincide.
##
## The switch is data/fight/rings.json "enabled" (off), or the setup's "rings"; S.ringsOn for the match. Off, nothing here runs,
## nothing more is hashed, and a match is the same to the bit. No draw from S.rng.

const FILE: String = "res://data/fight/rings.json"

static var _d = null
static var _hash: String = ""
static var _errors: Array = []
static var _on: bool = false
static var sx: float = 0.0   # standIn, into, at: a place in a line, strip x
static var sz: float = 0.0   # ... and depth: its distance off that line (above 0, toward the camera)
static var along: float = 1.0   # carry: how a speed along the line it left reads along the line it's met in (-1 to 1)


static func _ensure() -> void:
	if _d != null:
		return
	_errors = []
	var j = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not (j is Dictionary):
		_err("data/fight/rings.json is missing or not valid JSON")
		j = {}
	_d = j
	var h := SimHash.Hasher.new()
	h.text("rings")
	FighterData._canon(h, j)
	_hash = h.hex()
	if j.get("schema", "") != "fight.rings/1":
		_err("schema: expected fight.rings/1, got " + str(j.get("schema", "")))
	var on = j.get("enabled", false)
	if not (on is bool):
		_err("enabled: must be true or false, got " + str(on))
	_on = on is bool and on


static func _err(msg: String) -> void:
	_errors.append(msg)
	push_error("SimRings: " + msg)


## The data's switch. A match's setup may set its own ("rings": true or false).
static func enabled() -> bool:
	_ensure()
	return _on


static func dataHash() -> String:
	_ensure()
	return _hash


static func errors() -> Array:
	_ensure()
	return _errors


## For a match about to start (SimStage.open): the switch, held only in a match of two fights on a field world.
static func setup(S: SimState, setup_: Dictionary) -> void:
	S.ringsOn = setup_.get("rings", enabled()) == true and S.stage != null and S.frame != null


## Are the fights of S's stage on lines of their own?
static func split(S: SimState) -> bool:
	return S.stage != null and S.stage.split


# ------------------------------------------------------------------------------------------------- a line's own fields

## The fields of S that belong to a line, exchanged with a Line's (SimStage._swap, while split). The buildings' records read
## their pose through the hold, so it's pointed at S's arrays again.
static func swapLine(S: SimState, ln) -> void:
	var t = S.frame; S.frame = ln.frame; ln.frame = t
	t = S.swing; S.swing = ln.swing; ln.swing = t
	var p: PackedFloat64Array = S.bX; S.bX = ln.bX; ln.bX = p
	p = S.bZ; S.bZ = ln.bZ; ln.bZ = p
	p = S.bJ; S.bJ = ln.bJ; ln.bJ = p
	var a: Array = S.bIdx; S.bIdx = ln.bIdx; ln.bIdx = a
	var l: PackedInt32Array = S.bList; S.bList = ln.bList; ln.bList = l
	var n: int = S.bListKey; S.bListKey = ln.bListKey; ln.bListKey = n
	n = S.bListN; S.bListN = ln.bListN; ln.bListN = n
	var f: PackedFloat32Array = S.deform; S.deform = ln.deform; ln.deform = f
	f = S.water; S.water = ln.water; ln.water = f
	f = S.scorch; S.scorch = ln.scorch; ln.scorch = f
	f = S.crack; S.crack = ln.crack; ln.crack = f
	f = S.rubble; S.rubble = ln.rubble; ln.rubble = f
	f = S.low; S.low = ln.low; ln.low = f
	var by: PackedByteArray = S.aftermath; S.aftermath = ln.aftermath; ln.aftermath = by
	l = S.aftermathT; S.aftermathT = ln.aftermathT; ln.aftermathT = l
	a = S.deformZ; S.deformZ = ln.deformZ; ln.deformZ = a
	a = S.rubbleZ; S.rubbleZ = ln.rubbleZ; ln.rubbleZ = a
	a = S.craters; S.craters = ln.craters; ln.craters = a
	a = S.slides; S.slides = ln.slides; ln.slides = a
	if S.hold != null:
		S.hold.bX = S.bX
		S.hold.bZ = S.bZ
		S.hold.bJ = S.bJ


## A copy of S's line, a Line of its own: the second ring is born as a copy of the first.
static func _lineOf(S: SimState):
	var ln := SimState.Line.new()
	ln.frame = S.frame.copy()
	ln.swing = SimStage._copy(S.swing)
	ln.bX = S.bX.duplicate()
	ln.bZ = S.bZ.duplicate()
	ln.bJ = S.bJ.duplicate()
	ln.bIdx = S.bIdx.duplicate()   # the outer array: a bucket is copied before it's written (SimSwing._rebucket)
	ln.bList = S.bList.duplicate()
	ln.bListKey = S.bListKey
	ln.bListN = S.bListN
	ln.deform = S.deform.duplicate()
	ln.water = S.water.duplicate()
	ln.scorch = S.scorch.duplicate()
	ln.crack = S.crack.duplicate()
	ln.rubble = S.rubble.duplicate()
	ln.low = S.low.duplicate()
	ln.aftermath = S.aftermath.duplicate()
	ln.aftermathT = S.aftermathT.duplicate()
	for r in S.deformZ:
		ln.deformZ.append(r.duplicate())
	for r in S.rubbleZ:
		ln.rubbleZ.append(r.duplicate())
	for c in S.craters:
		ln.craters.append(SimStage._copy(c))
	for c in S.slides:
		ln.slides.append(SimStage._copy(c))
	return ln


# ----------------------------------------------------------------------------------------------------- part and merge

## The rings part: each fight not in S takes a copy of S's line, and the fight in S keeps it (its record holds the blanks). The
## lines are the same at the parting, so nothing moves. False when it can't: the switch off, no stage, no field world, or split.
static func part(S: SimState) -> bool:
	if not S.ringsOn or S.stage == null or S.frame == null or S.stage.split:
		return false
	var st = S.stage
	for i in range(st.fights.size()):
		st.fights[i].line = SimState.Line.new() if i == st.cur else _lineOf(S)
	st.split = true
	st.parted += 1
	return true


## Every fight back on fight k's line. Each body and shot of the others keeps its true place on the planet: its strip x and
## depth in fight k's line, from its planet point (the lines coincide at a merge, so its depth there is a residual the plane's
## ease takes out); its speed and facing along the line, and its speed in depth, turn with the line if the two run opposite
## ways. A juggled body's arc goes on from there in fight k's terms (_carryArc). Refused (false) while a beam is in flight, a
## body is in a launch or a rush, or a swing is turning a line that goes.
static func merge(S: SimState, k: int) -> bool:
	if not split(S):
		return false
	var st = S.stage
	var was: int = st.cur
	for i in range(st.fights.size()):
		var r = st.fights[i]
		var beams: Array = S.beams if i == st.cur else r.beams
		var bodies: Array = S.fighters if i == st.cur else r.fighters
		var sw = S.swing if i == st.cur else r.line.swing
		if beams.size() > 0 or (i != k and sw != null and sw.active):
			return false
		for f in bodies:
			if f.state == "launched" or f.rush != null:
				return false
	SimStage.enter(S, k)
	for i in range(st.fights.size()):
		if i == k:
			continue
		var r = st.fights[i]
		var fr = r.line.frame
		for f in r.fighters:
			var z0: float = f.z
			_at(S.frame, fr, f.slideX0, z0)
			f.slideX0 = sx
			_at(S.frame, fr, f.aimX0, z0)
			f.aimX0 = sx
			_carryFrom(S, fr, f.x, z0)
			var turn: bool = along < 0.0
			if turn:
				f.vx = -f.vx
				f.vz = -f.vz   # (the lines run opposite ways: depth's way turns with them)
				f.face = -f.face
			f.x = sx
			f.z = sz if S.depthOn else 0.0   # the residual off the line: the plane's ease takes it out, and with depth off there's none to keep
			f.zT = 0.0
			if f.jug != null and f.state == "juggled" and blind != 1:
				_carryArc(f, turn)
		for sh in r.shots:
			_at(S.frame, fr, sh.x0, sh.z)
			sh.x0 = sx
			_at(S.frame, fr, sh.px, sh.z)
			sh.px = sx
			_carryFrom(S, fr, sh.x, sh.z)
			if along < 0.0:
				sh.vx = -sh.vx
			sh.x = sx
			sh.z = sz if S.depthOn else 0.0
	for i in range(st.fights.size()):
		st.fights[i].line = null
	st.split = false
	st.merged += 1
	SimStage.enter(S, was)
	return true


## A juggled body carried at a join (rings step 2: Game Design's bound on 9.7, before the rings and the juggle are on together;
## in two-seat Pile-On a juggle is nearly always in the air). In the air, its arc starts again where it now is on the joined
## line, flying as it was: its height and its speed at this point of the arc kept, the parts along the line and in depth turned
## if the lines run opposite ways. The hang's pace, its forecast landing and its counts run on, since the path is the same.
## Lying, or in a slam's straight fall, its place is all it has.
static func _carryArc(f, turn: bool) -> void:
	var j = f.jug
	if j.phase != SimJuggle.AIR:
		return
	var s: float = -1.0 if turn else 1.0
	j.vy = j.vy - j.g * j.tau
	j.vx = j.vx * s
	j.vz = j.vz * s
	j.x0 = f.x
	j.y0 = f.y
	j.z0 = f.z
	j.tau = 0.0
	j.way = j.way * s
	f.spin = f.spin * s   # (its tumble turns with its way)


# ---------------------------------------------------------------------------------------------------- the stand-ins

## Where body f, of any fight, truly stands in the line of the fight in S: sx (strip x) and sz (depth, his distance off this
## line). His own fight's body, or any body while the rings are one, stands where he is. Writes nothing.
static var blind: int = 0   # tests only (rings_check --negative-control): 1, a stand-in is the body's own line's numbers, and a join leaves a juggled body's arc in them


static func standIn(S: SimState, f) -> void:
	sx = f.x
	sz = f.z
	if not split(S) or blind == 1:
		return
	var j: int = SimStage.fightOf(S, f)
	if j < 0 or j == S.stage.cur:
		return
	_at(S.frame, S.stage.fights[j].line.frame, f.x, f.z)


## A place (x, z) in the line of the fight in S, in fight i's line: sx, sz. The same while the rings are one.
static func into(S: SimState, i: int, x: float, z: float) -> void:
	sx = x
	sz = z
	if not split(S) or i == S.stage.cur:
		return
	_at(S.stage.fights[i].line.frame, S.frame, x, z)


## A place (x, z) on line `from`, in line `to`: sx, sz.
static func _at(to, from, x: float, z: float) -> void:
	SimField.placeIn(from, x, z)
	SimField.stripIn(to, SimField.ox, SimField.oy, SimField.oz)
	sx = SimField.sx
	sz = SimField.sz


## A place (x, z) on line `from`, in the line of the fight in S (sx, sz), and how a unit of speed along `from` there reads along
## S's line (along: the cosine of the angle between them, signed).
static func _carryFrom(S: SimState, from, x: float, z: float) -> void:
	_at(S.frame, from, SimWrap.wrap(x + 1.0), z)
	var x1: float = sx
	_at(S.frame, from, x, z)
	along = clampf(SimWrap.sdx(sx, x1), -1.0, 1.0)


## A shot of the fight in S carried into fight j's line where it met a body there (SimCross._over): its place, and its speed
## along that line (the part across it is left: with depth off nothing flies across a line).
static func carryShot(S: SimState, sh, j: int) -> void:
	if not split(S) or j == S.stage.cur:
		return
	var to = S.stage.fights[j].line.frame
	_at(to, S.frame, sh.x0, sh.z)
	sh.x0 = sx
	_at(to, S.frame, sh.px, sh.z)
	sh.px = sx
	_at(to, S.frame, SimWrap.wrap(sh.x + 1.0), sh.z)
	var x1: float = sx
	_at(to, S.frame, sh.x, sh.z)
	along = clampf(SimWrap.sdx(sx, x1), -1.0, 1.0)
	sh.x = sx
	sh.z = sz
	sh.vx *= along


# ---------------------------------------------------------------------------------------------- the rules, a tick

static var asking: bool = false   # a ring's own swing is being asked (SimSwing.ask lets it past a rejoin's hold)


## The data's number by name.
static func num(k: String, dflt: float) -> float:
	_ensure()
	return float(_d.get(k, dflt))


## Fight i's lock: on, its ring runs through its partner too (the match starts with every lock on: one shared ring, today's
## game). Turned off, nothing changes at once; turned on while the rings are split, the ring eases onto its partner.
static func lock(S: SimState, i: int, on: bool) -> void:
	var st = S.stage
	if not S.ringsOn or st == null or i < 0 or i >= st.locks.size() or bool(st.locks[i]) == on:
		return
	st.locks[i] = on
	if not on:
		st.unlockT[i] = S.tick


## A tap of Up for fight i's player: his ring turns about him until his partner is on it, once. While the rings are one it
## does nothing. If the partner's ring is locked to him, his ring eases onto it as a rejoin does (about the crossing next to
## him, aimed again each time a turn ends, the other ring holding still) and the rings join once the lines coincide. One
## turn at the partner's place would miss by however far the bodies moved while it turned.
static func tap(S: SimState, i: int) -> void:
	var st = S.stage
	if not split(S) or i < 0 or i >= st.fights.size() or st.rejoining >= 0:
		return
	if bool(st.locks[1 - i]):
		st.rejoining = i   # (the tapped-to ring stays: SimRings.tick merges onto 1 - rejoining)
		st.tapping[0] = false
		st.tapping[1] = false
		return
	st.tapping[i] = true
	var was: int = st.cur
	SimStage.enter(S, i)
	_aimAt(S, _partner(S, i))
	SimStage.enter(S, was)


## The rings' tick, once a tick before the line's (SimCore._stepFights), with fight 0 in S: part, follow, rejoin, join.
## The partners' true distance decides (rulings 9.7, and 12-20 section 8: online and on LAN there's no split, so the rings part where a local
## split would open and rejoin before it would merge): part at partGap; rejoin from rejoinGap plus what the partners close during the ease.
static func tick(S: SimState) -> void:
	var st = S.stage
	var pd: float = _partnersTrue(S)
	var closing: float = maxf(0.0, (st.partnersLast - pd) / SimConst.DT) if st.partnersLast >= 0.0 else 0.0   # units a second; none while they fly apart
	st.partnersLast = pd
	if not st.split:
		if (not bool(st.locks[0]) or not bool(st.locks[1])) and S.swing != null and S.swing.motion != "off" \
				and pd >= num("partGap", 4000.0):
			part(S)
		return
	if st.rejoining < 0 and not (bool(st.locks[0]) and bool(st.locks[1])) \
			and pd <= minf(num("partGap", 4000.0), num("rejoinGap", 3000.0) + closing * _easeSecs(S)):   # never from farther than the parting: a finished join can't part at once
		st.rejoining = 0 if int(st.unlockT[0]) > int(st.unlockT[1]) else 1   # the ring of the player who unlocked last eases onto the other's
		st.rejoinStarts += 1
		st.tapping[0] = false
		st.tapping[1] = false
	var was: int = st.cur
	var asked: bool = false
	for i in range(st.fights.size()):
		SimStage.enter(S, i)
		if S.swing == null or S.swing.active:
			continue
		if i == st.rejoining:
			if not _coincide(S):
				asked = _aimOnto(S, st.fights[1 - i].line.frame) or asked
		elif st.rejoining < 0 and bool(st.locks[i]):   # a locked ring follows its partner, under the swing law
			var g = _partner(S, i)
			standIn(S, g)
			if absf(sz) > num("followZ", 60.0):
				asked = _aimAt(S, g) or asked
	SimStage.enter(S, 0)
	if _coincide(S) and (st.rejoining >= 0 or (bool(st.locks[0]) and bool(st.locks[1])) or bool(st.tapping[0]) or bool(st.tapping[1])):
		var k: int = 0
		if st.rejoining >= 0:
			k = 1 - st.rejoining
		elif bool(st.tapping[0]) != bool(st.tapping[1]):
			k = 1 if bool(st.tapping[0]) else 0   # the tapped-to ring stays
		var fromRejoin: bool = st.rejoining >= 0
		if merge(S, k):
			if fromRejoin:
				st.rejoinJoins += 1
				if pd < num("rejoinGap", 3000.0):
					st.lateJoins += 1   # the partners passed the merge distance before the lines met (online: accepted; local: the picture waits)
			st.rejoining = -1
			st.tapping[0] = false
			st.tapping[1] = false
	elif not asked:
		var still: bool = true
		for i in range(st.fights.size()):
			var sw = S.swing if i == st.cur else st.fights[i].line.swing
			still = still and (sw == null or not sw.active)
		if still:   # a tap that didn't bring the lines together (the partner isn't locked to him) is spent
			st.tapping[0] = false
			st.tapping[1] = false
	SimStage.enter(S, was)


## The player of fight i's partner: the first body of the other fight.
static func _partner(S: SimState, i: int):
	var j: int = 1 - i
	return S.fighters[0] if j == S.stage.cur else S.stage.fights[j].fighters[0]


## The partners' true distance (fight 0 in S): each fight's player (its first body), the other's where he truly stands. Units, depth and all.
static func _partnersTrue(S: SimState) -> float:
	var a = _partner(S, 1)   # fight 0's player (the partner of fight 1's)
	standIn(S, _partner(S, 0))   # ... and fight 1's, where he truly stands
	var dx: float = SimWrap.sdx(a.x, sx)
	var dz: float = sz - a.z
	return sqrt(dx * dx + dz * dz)


## The rejoin's ease for the angle between the two lines (fight 0 in S), seconds: the angle at the ring's rate, plus its ramps in and out
## (the cause's, which falls back to the launch's), as SimSwing plans it. At most about 3.3 s (90 degrees).
static func _easeSecs(S: SimState) -> float:
	var st = S.stage
	_normal(S.frame if st.cur == 0 else st.fights[0].line.frame)
	var ax: float = nx
	var ay: float = ny
	var az: float = nz
	_normal(S.frame if st.cur == 1 else st.fights[1].line.frame)
	var d: float = absf(ax * nx + ay * ny + az * nz)
	var cx: float = ay * nz - az * ny
	var cy: float = az * nx - ax * nz
	var cz: float = ax * ny - ay * nx
	var deg: float = WorldPlanet.atan2f(sqrt(cx * cx + cy * cy + cz * cz), d) * 180.0 / SimMathx.PI
	var sd: Dictionary = SimSwing.data()
	var c: Dictionary = sd.causes.get("ring", sd.causes.launch)
	return deg / maxf(num("rate", 30.0), 1.0) + (float(c.get("in", 20.0)) + float(c.get("out", 10.0))) * 0.5 * SimConst.DT


## The nearest two bodies of the two fights, where they truly are (fight 0 in S): units.
static func _gapTrue(S: SimState) -> float:
	var near: float = 1.0e18
	for g in S.stage.fights[1].fighters:
		standIn(S, g)
		for f in S.fighters:
			var dx: float = SimWrap.sdx(f.x, sx)
			var dz: float = sz - f.z
			near = minf(near, sqrt(dx * dx + dz * dz))
	return near


## Do the two fights' lines coincide, within joinDeg (fight 0 in S)?
static func _coincide(S: SimState) -> bool:
	var st = S.stage
	var a = S.frame if st.cur == 0 else st.fights[0].line.frame
	var b = S.frame if st.cur == 1 else st.fights[1].line.frame
	_normal(a)
	var ax: float = nx
	var ay: float = ny
	var az: float = nz
	_normal(b)
	return absf(ax * nx + ay * ny + az * nz) >= SimDetMath.cos(num("joinDeg", 0.25) * SimMathx.PI / 180.0)


static var nx: float = 0.0   # _normal: a line's axis (heading x point at any x: depth's way)
static var ny: float = 0.0
static var nz: float = 0.0


static func _normal(fr) -> void:
	nx = fr.ty * fr.pz - fr.tz * fr.py
	ny = fr.tz * fr.px - fr.tx * fr.pz
	nz = fr.tx * fr.py - fr.ty * fr.px


## The fight in S's line turns about its player until body g is on it: the angle from where g truly is, folded to the
## nearer of the two ways the line can run (never more than 90 degrees).
static func _aimAt(S: SimState, g) -> bool:
	var f = S.fighters[0]
	standIn(S, g)
	if absf(sz) <= 1.0:
		return false   # he's on this ring already (at the antipode, on every ring through him)
	var a: float = SimWrap.sdx(f.x, sx) / SimField.R
	var b: float = sz / SimField.R
	var th: float = WorldPlanet.atan2f(SimDetMath.sin(b), SimDetMath.cos(b) * SimDetMath.sin(a)) * 180.0 / SimMathx.PI
	return _ask(S, _fold(th), f.x)


## The fight in S's line turns onto line `to`: about the crossing of the two nearer its player, by the angle between them.
static func _aimOnto(S: SimState, to) -> bool:
	var fr = S.frame
	_normal(fr)
	var ax: float = nx
	var ay: float = ny
	var az: float = nz
	_normal(to)
	var bx: float = nx
	var by: float = ny
	var bz: float = nz
	var cx: float = ay * bz - az * by
	var cy: float = az * bx - ax * bz
	var cz: float = ax * by - ay * bx
	var cn: float = sqrt(cx * cx + cy * cy + cz * cz)
	if cn < 1.0e-12:
		return false
	cx /= cn; cy /= cn; cz /= cn
	SimField.stripIn(fr, cx, cy, cz)
	var px: float = SimField.sx
	var f = S.fighters[0]
	if absf(SimWrap.sdx(f.x, px)) > SimField.R * SimMathx.PI * 0.5:   # the other crossing, half the ring on
		cx = -cx; cy = -cy; cz = -cz
		px = SimWrap.wrap(px + SimField.R * SimMathx.PI)
	var hx: float = cy * az - cz * ay   # the heading at the crossing: point x axis
	var hy: float = cz * ax - cx * az
	var hz: float = cx * ay - cy * ax
	var th: float = WorldPlanet.atan2f(-(hx * bx + hy * by + hz * bz), ax * bx + ay * by + az * bz) * 180.0 / SimMathx.PI
	return _ask(S, _fold(th), px)


static func _fold(th: float) -> float:
	if th > 90.0:
		return th - 180.0
	if th <= -90.0:
		return th + 180.0
	return th


static func _ask(S: SimState, deg: float, px: float) -> bool:
	if absf(deg) < num("joinDeg", 0.25) * 0.5:
		return false
	asking = true
	var ok: bool = SimSwing.ask(S, {"deg": deg, "cause": "ring", "rate": num("rate", 30.0), "pivotX": px})
	asking = false
	return ok


## While a rejoin runs, its ring takes no swing but its own (SimSwing.ask).
static func holds(S: SimState) -> bool:
	return S.ringsOn and S.stage != null and S.stage.split and S.stage.rejoining >= 0 and S.stage.cur == S.stage.rejoining and not asking


const CMD_TAP: int = 6    # SimIntent.targetCmd: Up tapped (Controls' values, docs/controls/ask-simulation-record.md item 2; the names are theirs to give)
const CMD_LOCK: int = 7   # ... Up held past the hold line: the lock toggles


## Each fight's player's Up, this tick (slot 2i, the first of the fight's two): a tap, or the lock toggled.
static func read(S: SimState, inputs) -> void:
	if inputs == null:
		return
	for i in range(S.stage.fights.size()):
		var k: int = i * 2
		if k >= inputs.size() or inputs[k] == null:
			continue
		var c: int = int(inputs[k].targetCmd)
		if c == CMD_TAP:
			tap(S, i)
		elif c == CMD_LOCK:
			lock(S, i, not bool(S.stage.locks[i]))
