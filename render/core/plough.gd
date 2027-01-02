class_name RenderPlough
extends RefCounted
## The body ploughs (Orb, 2026-12-22: the trench "should be getting dug up in front of the fighter so it looks like the body is ploughing up the terrain"; docs/design/ground-that-breaks.md 1.9).
## World cuts a sliding body's trench a few body heights behind it, so the ground he slides over stays as it was: cut any nearer, he would ride down into his own hole. This draws what's between:
## in every frame, the ground open from the trench World has cut up to the body's front edge AS IT IS DRAWN in that frame, in the shape World's next pieces will have (its own widths and
## depths, WorldTrench and WorldContact), so nothing moves when they come. Worked out again each frame from the match as it stands; nothing here is a record, and the match never reads it:
## a hop, a catch or a rollback leaves none of it. RenderTileField.plough_on puts it into the tiles' points, so his feet, the near ground's rule, what stands there and VFX's
## PaneWorld.ground_drawn all have it. On with data/render/plough.json's enabled and World's trench.

const PATH: String = "res://data/render/plough.json"
const FAR: float = 1.0e9
const EVEN: float = 0.12        # through a hole his depth in the ground changes by no more than this a unit of the way
const NEAR_END: float = 900.0   # this near the stop, the ground on the way is looked at for the guess of it
const FAR_EVERY: int = 8         # ticks between two guesses, further away than that

static var on: bool = false   # the data's enabled; --plough, ?plough=1 on a local page; --noplough
static var late: bool = false   # a check's control: the opening a tick behind the body
static var _data: Dictionary = {}

## A body on the ground at one tick. Lengths in units, places as distances along the slide from where it first touched.
class Slide:
	var evt: float = 0.0         # the match's own number of the slide
	var x0: float = 0.0          # where it first touched, strip x
	var dir: float = 1.0
	var z: float = 0.0
	var start: float = 0.0       # where it last came down (WorldContact._downAt)
	var s: float = 0.0           # where it is
	var tier: float = 1.0
	var force: float = 0.0       # what it landed with, and its speed
	var v: float = 0.0
	var tumble: bool = false
	var thrown: bool = false
	var scoop := PackedFloat32Array()   # the open scoop where it touched: s0, s1, half width, depth
	var skid0: float = 0.0              # where the trench the skid itself cuts goes on from it
	var floors: Dictionary = {}  # a piece's own width and depth by the place of its end (_floor_at)
	# what the pictures of the tick that ended here draw (_shape)
	var segs := PackedFloat32Array()   # s0, s1, half width, depth, four to a piece
	var low := PackedFloat32Array()    # the pieces World cuts shallower, through a hole: s0, s1, depth (lie_at)
	var lo: float = 0.0          # behind this World's trench is in the ground drawn
	var half: float = 0.0        # the widest piece's half width
	var end: float = FAR         # where the trench will end: where it will stop, or leave the ground for a real hop
	var stop: float = FAR        # where it will stop, by the guess (_run_out)
	var hop: float = FAR         # where it will leave the ground for longer than World's trench goes on through (_hop)
	var y: float = 0.0           # how high it is
	var notch: float = 0.0       # how deep a trench has to be to reach his line where that runs under the ground, out of a hole's side
	var up: float = FAR          # ... if it's a skid, whose trench World doesn't slope up to there: he comes up to level himself (lie_at)
	var step: float = 0.0        # how far it went in the tick
	var tum: float = FAR         # where the skid will turn to a tumble, by that guess
	var guessed: int = -1        # the tick it was made
	var tick: int = -1
	var store_n: int = 0         # how many marks the match had
	var level: Dictionary = {}   # the ground on his way, by World's columns: its height, and that of the ground around where it's a hole (_high)
	var grip: Dictionary = {}    # ... and how it brakes (_grip), and how deep a hole there is (_hole)
	var holes: Dictionary = {}
	var looks: Dictionary = {}   # ... and what kind of ground it is, by World's columns (_look_at)
	var went := PackedFloat32Array()   # where the ticks since the touch ended and how fast he was, until the first whole piece is cut (_skid)
	var first: float = FAR       # where he is as World cuts that piece: before it the opening is the scoop's alone
	var things: Array = []       # what stands there: [how far along he takes it, the thing] (RenderTileField._plough_things)

	## How deep the trench is to be x along the slide and w to the side of it, as far as this draws it.
	func depth_at(x: float, w: float) -> float:
		var deep: float = 0.0
		for k in range(0, segs.size(), 4):
			var du: float = x - clampf(x, segs[k], segs[k + 1])
			var iv: float = 1.0 - (du * du + w * w) / (segs[k + 2] * segs[k + 2])
			if iv > 0.0:
				deep = maxf(deep, segs[k + 3] * iv * iv)
		return deep * clampf(1.0 + (x - start) / RenderPlough.shape().behind, 0.0, 1.0)

	## How deep a body lies x along the slide: the data's lie, less where the trench through a hole is shallower than that, evenly up to it and from it, or he'd be thrown up and down on its edge, and less and less up to where a skid leaves the ground.
	func lie_at(x: float, most: float) -> float:
		if up < FAR:
			most *= clampf((up - x) / RenderPlough.shape().over, 0.0, 1.0)
		for k in range(0, low.size(), 3):
			most = minf(most, low[k + 2] + EVEN * absf(x - clampf(x, low[k], low[k + 1])))
		return most

## The opening's own shape (the data's front, back, lead, lip, uneven, corner, lie, fall, and what saves time: redraw, level), in units.
class Shape:
	var front: float
	var back: float
	var lead: float
	var over: float
	var lip: float
	var lie: float
	var fall: float
	var fall_fast: float
	var slow: float   # the speeds between which it goes from the one to the other
	var fast: float
	var uneven: float
	var corner: float
	var redraw: float
	var level: int
	var behind: float
	var ease_t: int

	## How far ahead of a body's middle the ground is open, with that far still to go to where the trench ends.
	func edge_at(left: float) -> float:
		return front + lead * clampf(left / over, 0.0, 1.0)

	## How long the fall behind a body at this speed is.
	func fall_at(v: float) -> float:
		return lerpf(fall, fall_fast, clampf((v - slow) / maxf(1.0, fast - slow), 0.0, 1.0))

static var _shape_of: Shape = null

static func shape() -> Shape:
	if _shape_of == null:
		var d: Dictionary = data()
		_shape_of = Shape.new()
		_shape_of.front = float(d.get("front", 0.5)) * WorldTrench.BH
		_shape_of.back = float(d.get("back", 0.5)) * WorldTrench.BH
		_shape_of.lead = float(d.get("lead", 0.5)) * WorldTrench.BH
		_shape_of.over = maxf(1.0, float(d.get("leadOver", 3.0)) * WorldTrench.BH)
		_shape_of.lip = maxf(1.0, float(d.get("lip", 0.2)) * WorldTrench.BH)
		_shape_of.lie = float(d.get("lie", 0.3)) * WorldTrench.BH
		_shape_of.fall = maxf(1.0, float(d.get("fall", 1.0)) * WorldTrench.BH)
		_shape_of.fall_fast = maxf(1.0, float(d.get("fallFast", d.get("fall", 1.0))) * WorldTrench.BH)
		var sp: Array = d.get("fast", [600.0, 1500.0])
		_shape_of.slow = float(sp[0])
		_shape_of.fast = float(sp[1])
		_shape_of.uneven = float(d.get("uneven", 0.35)) * WorldTrench.BH
		_shape_of.corner = float(d.get("corner", 0.6)) * WorldTrench.BH
		_shape_of.redraw = float(d.get("redraw", 0.0))
		_shape_of.level = int(d.get("level", 3))
		_shape_of.ease_t = maxi(1, int(d.get("ease", 6)))
		_shape_of.behind = maxf(1.0, float(d.get("behind", 0.5)) * WorldTrench.BH)
	return _shape_of


var closing: Array = []  # slides that ended off the ground's own end (a hop, a catch): [the Slide as it was, what World ended it with or null, the tick, the body while he may still come down within hopBH, else -1]; the ground eases from the one to the other
var cuts: Array = []     # by body (SimHost: the fighters, then the other fights' bodies): the Slide the frames up to the next tick draw, or null
const LATELY: int = 20   # ticks a slide's line is still a body's own after its last one: the end's pieces, and a frame that ran several ticks
static var down_again: bool = false  # a body that comes down again after a hop opens the ground from there on (data downAgain; main.gd)
static var ground_ahead: bool = false  # the skid's own trench goes by the ground he'll be on as World cuts each piece, not by the ground under him now (data groundAhead; main.gd)
static var cut_first: bool = false   # the match's own trench along a slide goes into the ground before every other groove that waits (data cutFirst; main.gd)
var _lately: Dictionary = {}   # by body: [the tick, evt, x0, dir, z, from, to], units along the slide
var _now: Array = []     # by body: where each is at this tick, null when it isn't sliding


static func data() -> Dictionary:
	if _data.is_empty():
		var t: String = FileAccess.get_file_as_string(PATH)
		var d = JSON.parse_string(t) if t != "" else null
		_data = d if d is Dictionary else {}
	return _data


## A new match (SimHost._started): nothing of the one before is drawn. Its first picture is made before its first tick, so before tick() lets go of anything.
func reset() -> void:
	cuts = []
	closing = []
	_now = []
	_lately.clear()


## A tick has been run (SimHost): what the frames between the last tick and this one draw. new_from: how many marks the store had before it.
func tick(S: SimState, bodies: Array, new_from: int) -> void:
	var was: Array = _now if _now.size() == bodies.size() else []
	_now = []
	cuts = []
	if not on or S.frame == null or not WorldTrench.on():
		closing = []
		_lately.clear()
		return
	for e in closing:   # up for a short hop World's trench goes on through (_thrownLands): the ground waits for him
		if int(e[3]) < 0:
			continue
		var c: Slide = e[0]
		var f = bodies[e[3]] if int(e[3]) < bodies.size() else null
		if f != null and S.tick == int(e[2]) + 1 and f.state == "launched" and float(f.slide) <= 0.0 and SimWrap.sdx(c.x0, f.x) * c.dir - (e[1] as Slide).end <= float(WorldTrench.data().thrown.hopBH) * WorldTrench.BH:
			e[2] = S.tick
		else:
			e[3] = -1
	var easing: int = shape().ease_t
	closing = closing.filter(func(e: Array) -> bool: return S.tick >= int(e[2]) and S.tick - int(e[2]) < easing and int(S.storeN) >= (e[0] as Slide).store_n)   # (a rollback: it never was)
	for i in range(bodies.size()):
		var f = bodies[i]
		var a: Slide = was[i] if i < was.size() else null
		if a != null and (S.tick < a.tick or S.tick > a.tick + 1):
			a = null   # (another time: a rollback, a new match)
		var b: Slide = _read(S, f, a)
		_now.append(b)
		var ends: bool = a != null and not a.segs.is_empty() and (b == null or b.evt != a.evt) and int(S.storeN) >= a.store_n
		if b == null and a == null:
			cuts.append(null)
		elif b == null and not _ended(S, new_from):   # caught, or it never was
			cuts.append(null)
			if ends:
				closing.append([a, null, S.tick, -1])
		elif b == null:   # he stopped or left the ground in this tick: the trench ends there, as World ends it (a column short of a take-off)
			var c := _copy(a)
			var up: bool = f.state == "launched"
			c.end = a.s - (SimConst.COL if a.thrown else 0.0) if up else SimWrap.sdx(a.x0, f.x) * a.dir
			c.tick = S.tick
			_shape(S, c, a, c.end)
			cuts.append(c)
			if ends and up:
				closing.append([a, c, S.tick, i if a.thrown else -1])
		else:
			if ends:
				closing.append([a, null, S.tick, -1])
			var same: bool = a != null and a.evt == b.evt and a.start == b.start
			if same and a.tumble == b.tumble and a.stop - b.s > NEAR_END and a.guessed > S.tick - FAR_EVERY:   # still far from it: the last guess stands
				b.stop = a.stop
				b.tum = a.tum
				b.guessed = a.guessed
			else:
				var near: bool = same and a.stop - b.s < NEAR_END
				var out: Array = _run_out(S, f, b, near)
				if not near and out[1] - b.s < NEAR_END:   # near enough for the ground on the way to be looked at
					out = _run_out(S, f, b, true)
				b.tum = out[0]
				b.stop = out[1]
				b.guessed = S.tick
			b.hop = _hop(S, f, b)
			b.end = minf(b.stop, b.hop - (SimConst.COL if b.thrown else 0.0))   # (World ends a thrown body's trench a column short of the take-off)
			b.up = b.hop if (not b.thrown or ground_ahead) and b.hop < b.stop else FAR   # (a thrown body too: with only the trench's end to follow he came up 16 units in the last tick before he left the ground)
			if ground_ahead and (not same or a.s < a.first):
				_run_out(S, f, b, true, 12)   # (the ticks ahead by the hills he's on: how wide the round opening gets hangs on half a unit)
			_shape(S, b, a if same else null, b.tum)
			cuts.append(b)
		if cut_first:
			_line_of(S, i, cuts[i])


## Body i's line, kept up while it slides and let go LATELY ticks after (or as a rollback goes back before it).
func _line_of(S: SimState, i: int, c: Slide) -> void:
	var l = _lately.get(i)
	if l != null and (S.tick < int(l[0]) or S.tick - int(l[0]) >= LATELY):
		_lately.erase(i)
		l = null
	if c == null:
		return
	var from: float = c.start
	if l != null and l[1] == c.evt and l[2] == c.x0:
		from = minf(from, float(l[5]))   # (down again after a short hop: that stretch's pieces come in one go)
	_lately[i] = [S.tick, c.evt, c.x0, c.dir, c.z, from, c.s]


## The lines bodies have just ploughed along, for the ground's queue (RenderTileField.own_lines): [the planet direction each begins at, the normal of its great circle, its length in units].
func lines(field: RenderTileField, S: SimState) -> Array:
	var out: Array = []
	for i in _lately:
		var l: Array = _lately[i]
		var pad: float = 3.0 * WorldTrench.BH   # (a piece can begin behind where he came down, and end a step past him)
		var p: Vector3 = field.dir_at(SimWrap.wrap(float(l[2]) + float(l[3]) * (float(l[5]) - pad)), float(l[4]), S.frame)
		var q: Vector3 = field.dir_at(SimWrap.wrap(float(l[2]) + float(l[3]) * (float(l[6]) + pad)), float(l[4]), S.frame)
		out.append([p, p.cross(q).normalized(), p.angle_to(q) * field.R])
	return out


## Has World cut a trench in this tick? It finishes one where a body stops or leaves the ground.
func _ended(S: SimState, new_from: int) -> bool:
	for k in range(new_from, int(S.storeN)):
		if int(S.store[k * WorldStore.STRIDE]) == WorldStore.KIND_TRENCH:
			return true
	return false


func _copy(a: Slide) -> Slide:
	var c := Slide.new()
	for k in ["evt", "x0", "dir", "z", "start", "s", "tier", "force", "v", "tumble", "thrown", "scoop", "skid0", "floors", "level", "holes", "looks", "went", "first", "y", "notch", "step", "tick"]:
		c.set(k, a.get(k))
	return c


## The body's slide as the match has it, null when it isn't on the ground in one, or it's a push back on the feet.
func _read(S: SimState, f, was: Slide) -> Slide:
	if f == null or float(f.slide) <= 0.0 or f.slideFeet or f.slideEvt == 0.0 or WorldTerrain.seaAt(S, f.x):
		return null
	var b := Slide.new()
	b.evt = f.slideEvt
	b.x0 = f.slideX0
	b.dir = 1.0 if f.vx >= 0.0 else -1.0
	b.z = f.z
	b.thrown = f.splashed.has(WorldBrunt.MARK_THROWN) and WorldTrench.thrownOn()
	b.tumble = f.tumbleT >= 0
	if b.tumble and not b.thrown:
		return null   # (only a thin furrow is left there)
	b.start = WorldContact._downAt(f) if b.thrown else (was.start if was != null and was.evt == b.evt else 0.0)
	b.s = SimWrap.sdx(b.x0, f.x) * b.dir
	if down_again and not b.thrown and was == null and b.s > 2.0 * absf(f.vx) * SimConst.DT + SimConst.COL:
		b.start = b.s   # down again further on (a hop): what he flew over, and what he cut before, isn't his to open. From his first touch on, 281 units of ground opened at once, for one frame (29 December)
	b.tier = WorldBrunt._sender(S, f).tier
	b.force = f.slideE
	b.v = f.slide
	b.y = f.y
	if b.thrown and WorldContact.plowOn():
		var under: float = WorldTerrain.groundY(S, f.x, f.z) - f.y
		if under > WorldContact.UNDER:
			b.notch = under + WorldContact._grooveAt(S, f.x)
	b.tick = S.tick
	b.store_n = int(S.storeN)
	if was != null and was.evt == b.evt and was.start == b.start:
		b.floors = was.floors
		b.level = was.level
		b.grip = was.grip
		b.holes = was.holes
		b.looks = was.looks
		b.went = was.went
		b.first = was.first
		b.scoop = was.scoop
		b.skid0 = was.skid0
		b.step = b.s - was.s
	else:
		b.step = absf(f.vx) * SimConst.DT
	return b


var _path := PackedFloat32Array()   # ... the next ticks of it: how far along, how fast


## The ground s along the slide: its height, and where that's a hole the height of the ground around it (else the same).
func _high(S: SimState, b: Slide, s: float) -> Vector2:
	var at: float = SimWrap.wrap(b.x0 + b.dir * s) / SimConst.COL
	var i: int = int(floor(at))
	for q in [i, i + 1]:
		if not b.level.has(q):
			var x: float = SimWrap.wrap(float(q) * SimConst.COL)
			var y: float = WorldTerrain.groundY(S, x, b.z)
			b.level[q] = Vector2(y, WorldContact.aroundY(S, x, b.z) if b.thrown and WorldContact.plowOn() and WorldContact._holeAt(S, x) > 0.0 else y)
	return (b.level[i] as Vector2).lerp(b.level[i + 1], at - float(i))


## How the ground brakes there (WorldContact._brake), by World's columns.
func _grip(S: SimState, b: Slide, s: float) -> float:
	var x: float = SimWrap.wrap(b.x0 + b.dir * s)
	var i: int = int(floor(x / SimConst.COL))
	if not b.grip.has(i):
		b.grip[i] = WorldContact._brake(S, x)
	return b.grip[i]


## How much his way rises a unit from there, as World's braking has it. Through a hole he climbs only gently (WorldContact._lineY); in one too deep for that (hole 2) he follows the ground.
func _rise(S: SimState, b: Slide, s: float, h: Vector2, hole: int) -> float:
	var n: Vector2 = _high(S, b, s + SimConst.COL)
	var rise: float = (n.x - h.x) / SimConst.COL
	if hole != 2 and (h.x < h.y - 1.0 or n.x < n.y - 1.0):
		rise = minf(rise, float(WorldTrench.data().plow.rise) + maxf(0.0, n.y - h.y) / SimConst.COL)
	return rise


## Where he'll leave the ground, if that's within the next few body heights and for a longer hop than World's trench goes on through; else FAR. World's own leave test (WorldContact.stepContact,
## _staysDown), over the ground as it lies.
func _hop(S: SimState, f, b: Slide) -> float:
	if f.jContacts >= WorldContact._maxC(S) or f.jT >= WorldContact.K_MAXT:
		return FAR
	var dt: float = SimConst.DT
	var tv: float = f.launchT
	var mu: float = WorldSlide.MU * _grip(S, b, b.s)
	var next: float = tv * SimDetMath.pow(0.55, dt) * dt
	var v: float = f.slide
	var s: float = b.s
	var tum: bool = f.tumbleT >= 0
	var to: float = s + shape().over + WorldTrench.BH
	for i in range(40):
		var h: Vector2 = _high(S, b, s)
		var hole: int = _hole(S, b, s, v, v * tv * dt)
		var sl: float = _rise(S, b, s, h, hole)
		mu = WorldSlide.MU * _grip(S, b, s)
		var v2: float = maxf(0.0, v - (mu + WorldSlide.KV * v + WorldSlide.GRAV * sl) * (WorldContact.K_TUMBRAKE if tum else 1.0) * dt)
		var vy: float = sl * v2 * WorldContact.K_LIFT
		if hole == 2:   # out of it he flies on, not up
			vy = minf(vy, sqrt(2.0 * 1000.0 * WorldContact.K_GMUL * float(WorldTrench.data().plow.liftBH) * WorldTrench.BH))
		if (hole == 2 or hole == 0 and h.x >= h.y - 1.0) and h.x + (vy - 1000.0 * dt) * dt - _high(S, b, s + v2 * next).x > WorldContact.K_CLEAR and _flies(S, b, s, h.x, v, v2 * tv, vy, tum):
			return s
		s += 0.5 * (v + v2) * tv * dt
		v = v2
		tum = tum or v < WorldContact.K_SK2TU
		if s > to or v <= WorldContact.K_STOP:
			break
	return FAR


## The hole at s, or where he is a tick later (WorldContact._holeKind): 1 one a throw goes through, and he stays on the ground there; 2 one too deep for that, and he may fly out of it; 0 none.
func _hole(S: SimState, b: Slide, s: float, v: float, run: float) -> int:
	if not b.thrown or b.force <= 0.0 or not WorldContact.plowOn():
		return 0
	var hole: float = 0.0
	for at in [s, s + maxf(SimConst.COL, run)]:
		var x: float = SimWrap.wrap(b.x0 + b.dir * at)
		var i: int = int(floor(x / SimConst.COL))
		if not b.holes.has(i):
			b.holes[i] = WorldContact._holeAt(S, x)
		hole = maxf(hole, b.holes[i])
	if hole <= 0.0:
		return 0
	return 1 if hole <= float(WorldTrench.data().plow.holeShare) * WorldTrench.depth(b.force, v / maxf(1.0, sqrt(b.force) * WorldTrench.SPEED_REF), WorldContact.lookAt(S, SimWrap.wrap(b.x0 + b.dir * s))) else 2


## Off the ground at s, does he come down further on than hopBH? (A skid that would never rise higher than its trench is deep stays down.)
func _flies(S: SimState, b: Slide, s: float, y: float, v: float, vx: float, vy: float, tum: bool) -> bool:
	var dt: float = SimConst.DT
	var deep: float = 0.0
	if not tum and b.force > 0.0 and bool(WorldTrench.data().get("stayDown", false)):
		deep = WorldTrench.depth(b.force, v / maxf(1.0, sqrt(b.force) * WorldTrench.SPEED_REF), WorldContact.lookAt(S, SimWrap.wrap(b.x0 + b.dir * s)))
	var far: float = float(WorldTrench.data().thrown.hopBH) * WorldTrench.BH
	var up: bool = deep == 0.0
	var x: float = s
	var drag: float = SimDetMath.pow(WorldContact.K_AIRDRAG, dt)
	for i in WorldContact.STAY_TICKS:
		vy -= 1000.0 * dt * WorldContact.K_GMUL
		vx *= drag
		x += vx * dt
		y += vy * dt
		var gap: float = y - _high(S, b, x).x
		if gap <= 0.0:
			return false
		up = up or gap > deep
		if up and x - s > far:
			return true
	return false


## How far he goes from here: [where the skid turns to a tumble, where he stops], by World's own braking (WorldContact.stepContact), on level ground, or with hills
## on the ground as it lies. A guess, made again each tick: a few units out near the stop.
func _run_out(S: SimState, f, b: Slide, hills: bool, ticks: int = 400) -> Array:
	var dt: float = SimConst.DT
	var mu: float = WorldSlide.MU * _grip(S, b, b.s)
	var v: float = f.slide
	var roll: int = f.tumbleT
	var t: int = f.jT
	var s: float = b.s
	var tum: float = s if roll >= 0 else FAR
	var most: bool = f.jContacts >= WorldContact._maxC(S)
	_path = PackedFloat32Array([s, v])
	for i in range(ticks):
		if hills:
			mu = WorldSlide.MU * _grip(S, b, s)
		var a: float = (mu + WorldSlide.KV * v + (WorldSlide.GRAV * _rise(S, b, s, _high(S, b, s), _hole(S, b, s, v, v * float(f.launchT) * dt)) if hills else 0.0)) * (WorldContact.K_TUMBRAKE if roll >= 0 else 1.0)
		var v2: float = maxf(0.0, v - a * dt)
		s += 0.5 * (v + v2) * float(f.launchT) * dt
		v = v2
		t += 1
		if i < 12:
			_path.append_array(PackedFloat32Array([s, v]))
		if roll < 0 and v < WorldContact.K_SK2TU:
			roll = 0
			tum = s
		var may: bool = v < WorldContact.K_ENDBELOW or t >= WorldContact.K_MAXT + WorldContact.K_HOLDT
		if roll >= 0:
			roll += 1
			if roll >= WorldContact.K_TUMT and may:
				break
		if v <= WorldContact.K_STOP:
			break
		if (most or t >= WorldContact.K_MAXT) and may:
			if roll < 0:
				tum = s
			roll = maxi(maxi(roll, 0), WorldContact.K_TUMT - WorldContact.K_TAILT)
	return [minf(tum, s), s]


## The pieces the trench will have from where World's own stands in the pictures of this tick up to past the body: World's (WorldContact._thrownCut, _thrownTail; _skidEffects' own cut while he skids).
func _shape(S: SimState, c: Slide, was: Slide, tum: float) -> void:
	c.segs = PackedFloat32Array()
	c.low = PackedFloat32Array()
	c.half = 0.0
	var ahead: float = c.s + 3.0 * WorldTrench.BH
	c.lo = -FAR
	if c.thrown:
		var t: Dictionary = WorldTrench.data().thrown
		var lag: float = float(t.tailBH) * WorldTrench.BH
		var step_: float = float(t.pieceBH) * WorldTrench.BH
		var full: float = c.end - lag   # full deep up to here, then World's even slope up to level at the end
		var from: float = c.start
		if was != null:
			from = c.start + maxf(0.0, floor((was.s - lag - c.start) / step_)) * step_
		else:   # (down again after a short hop: that stretch's pieces come in one go)
			from = c.start + maxf(0.0, floor((c.s - 2.0 * lag - float(t.hopBH) * WorldTrench.BH - c.start) / step_)) * step_
		c.lo = from
		var d0: float = from
		while d0 < minf(full, ahead):
			_piece(S, c, d0, minf(d0 + step_, full), 1.0)
			d0 += step_
		if full < ahead:
			var n: int = int(t.steps)
			for k in range(1, n):
				var e0: float = maxf(c.start, c.end - lag * (1.0 - float(k - 1) / float(n)))
				var e1: float = maxf(c.start, c.end - lag * (1.0 - float(k) / float(n)))
				if e1 > from and e0 < ahead:
					_piece(S, c, e0, e1, 1.0 - float(k) / float(n))
	if not c.tumble:
		_skid(S, c, was, tum)
	c.lo = maxf(c.lo, c.start - shape().behind)


## A piece of a thrown body's trench as WorldContact._thrownPiece cuts it.
func _piece(S: SimState, c: Slide, d0: float, d1: float, share: float) -> void:
	if d1 - d0 < 1.0:
		return
	var fl: Array = _floor_at(S, c, d1)
	var least: float = float(WorldTrench.data().body.minHalfWidth)
	var td: float = float(fl[1]) * share
	var hw: float = maxf(least, float(fl[0]) * share)
	if c.start > 0.0 and d0 - c.start < hw:
		hw = maxf(least, d0 - c.start)
		td = minf(td, hw * WorldTrench.maxSide() / WorldTrench.SIDE)
	_add(c, d0, d1, hw, td)
	if fl.size() > 2 and share == 1.0 and td < shape().lie:
		c.low.append_array(PackedFloat32Array([d0, d1, td]))


## The width and depth World gives a piece that ends d along the slide: by the ground there, and through a hole that deep under the ground around it, not under the hole. In one too deep to go through (_hole 2) World cuts it
## at its full depth, as anywhere (WorldContact._thrownPiece).
func _floor_at(S: SimState, c: Slide, d: float) -> Array:
	var key: int = int(round(d))
	if c.floors.has(key):
		return c.floors[key]
	var x: float = SimWrap.wrap(c.x0 + c.dir * d)
	var fl: Array = WorldTrench.thrownFloor(c.tier, WorldContact.lookAt(S, x)).duplicate()
	if _hole(S, c, d, c.v, 0.0) == 1:
		fl.append(true)
		fl[1] = maxf(0.15 * float(fl[1]), float(fl[1]) + minf(0.0, WorldTerrain.groundY(S, x, c.z) - WorldContact.aroundY(S, x, c.z)))
	c.floors[key] = fl
	return fl


## What the skid itself cuts, by the force it landed with and its speed now: the scoop where it touched, then a trench whose pieces World keeps a whole half width behind him.
func _skid(S: SimState, c: Slide, was: Slide, tum: float) -> void:
	var body: Dictionary = WorldTrench.data().body
	var look: String = WorldContact.lookAt(S, SimWrap.wrap(c.x0 + c.dir * c.s))
	var ratio: float = c.v / maxf(1.0, sqrt(c.force) * WorldTrench.SPEED_REF)
	var tw: float = WorldTrench.halfWidth(c.force, ratio, look)
	var td: float = WorldTrench.depth(c.force, ratio, look)
	if td <= 0.0:
		return
	var stop: float = minf(tum, c.end) if not ground_ahead else minf(tum, minf(c.stop, c.hop))   # (a thrown body's own trench ends a column short of the take-off, the skid's goes on up to it)
	var set_: Array = WorldGlobe.settleGroove(td, tw)
	var tail: float = float(set_[1]) + SimConst.COL
	var way := PackedFloat32Array()   # where he'll be as the next ticks end, and how fast, while the opening on the touch still grows
	if ground_ahead and (was == null or was.s < was.first):
		way = _path
		while not c.went.is_empty() and c.went[c.went.size() - 2] >= c.s - 0.01:   # (a tick played again)
			c.went.resize(c.went.size() - 2)
	if c.scoop.is_empty() or not way.is_empty():
		c.scoop = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
		c.first = FAR
		c.skid0 = c.start
		var was_s: float = c.start
		# A round opening on the touch widens a tick at a time as he leaves it (WorldCrater's nose): for scoopLengths of its width twice as wide as the trench (only where he first touched), then until a piece of
		# the trench fits behind him. The trench goes on from the tick before that one. As World will have it then: it isn't there yet at the touch.
		var all: PackedFloat32Array = c.went + _path if ground_ahead else _path   # (made again each tick till then, by where he really was)
		for k in range(0, all.size(), 2):
			var far_r: float = all[k + 1] / maxf(1.0, sqrt(c.force) * WorldTrench.SPEED_REF)
			if ground_ahead:
				look = _look_at(S, c, all[k])
			var wide: float = WorldTrench.halfWidth(c.force, far_r, look)
			var first: bool = c.start == 0.0 and all[k] < float(body.scoopLengths) * 2.0 * wide
			var far: Array = WorldGlobe.settleGroove(WorldTrench.depth(c.force, far_r, look), wide * (float(body.scoopWide) if first else 1.0))
			var room: float = all[k] - c.start - SimConst.COL
			if ground_ahead and all[k] > stop + 1.0:
				c.skid0 = stop   # he leaves the ground, or stops, before a whole piece fits
				break
			if (not first and room >= float(far[1])) or (not ground_ahead and all[k] > stop):
				c.first = all[k]
				c.skid0 = maxf(c.start, was_s - float(far[1]) - SimConst.COL)
				break
			was_s = all[k]
			room = minf(room, float(far[1]))
			if room >= SimConst.COL and room > c.scoop[2]:
				c.scoop = PackedFloat32Array([c.start, c.start, room, float(far[0]) * room / float(far[1])])
	if not way.is_empty():
		c.went = c.went + PackedFloat32Array([c.s, c.v])
	var last: float = was.s - tail if was != null else c.start - c.half   # World's own is there behind this
	if c.scoop[2] > 0.0 and last < c.start + c.scoop[2]:
		_add(c, c.scoop[0], c.scoop[1], c.scoop[2], c.scoop[3])
	var upto: float = minf(stop - tail, c.s + 2.0 * WorldTrench.BH)
	var skid_on: float = maxf(c.skid0, last)
	var at: float = c.s - tail   # World's pieces end this far behind him, one a tick
	var run: float = maxf(SimConst.COL, c.step)
	var y: float = c.y
	var notch: float = c.notch
	# World cuts a piece as wide and deep as the ground HE is on just then takes it, and lays it that far behind him (WorldContact._skidEffects). So with ground_ahead each piece ahead is asked of the place he'll
	# be at: where mud followed crust the trench was 88.7 deep a body height behind him, and 109.6 a tick later (planet 7, x 32000, 29 December 2026).
	# But not before a whole piece fits behind him (c.first): till then World only widens the round opening, and a whole piece laid there was 158.7 deep for 124.6 (tier 4, the same place).
	var by: float = c.s   # where he is as World cuts the piece in hand
	var prev: float = was.s if was != null else c.start   # ... and the tick before
	var fast: float = ratio
	var n: int = 0
	var here: float = td
	var back: float = FAR   # where the first piece deeper than today's begins to open
	var done: bool = false
	while (skid_on < upto) if not ground_ahead else not done:
		if ground_ahead:
			var whole: bool = by >= c.first - 0.5 * run
			if by > c.s:
				var on_: String = _look_at(S, c, minf(by, stop))
				tw = WorldTrench.halfWidth(c.force, fast, on_)
				td = WorldTrench.depth(c.force, fast, on_)
				tail = float(WorldGlobe.settleGroove(td, tw)[1]) + SimConst.COL
				if whole:
					skid_on = minf(skid_on, maxf(c.start, prev - tail))
					if td > here + 0.5:
						back = minf(back, skid_on - tail)
			if whole and not way.is_empty():
				back = minf(back, skid_on - tail)   # (the first whole piece's round end lies over the opening on the touch)
			at = minf(by, stop) - tail
			upto = c.s + 2.0 * WorldTrench.BH if whole else -FAR
			done = by >= stop or at >= c.s + 2.0 * WorldTrench.BH
			prev = by
			n += 2
			if n < way.size():
				by = way[n]
				fast = way[n + 1] / maxf(1.0, sqrt(c.force) * WorldTrench.SPEED_REF)
				done = done or by <= prev
			else:
				by += run
		var to: float = minf(upto, at)
		if to > skid_on:
			var h: Vector2 = _high(S, c, to) if c.thrown and _hole(S, c, to, c.v, 0.0) == 1 else Vector2.ZERO   # through a hole it keeps its depth under the ground around
			_add(c, skid_on, to, tw, maxf(maxf(0.15 * td, td + minf(0.0, h.x - h.y)), notch))
			skid_on = to
		if c.thrown and WorldContact.plowOn():   # his line a tick on, down to the trench's floor through a hole and up out of its side no steeper than World lets him (WorldContact._lineY)
			var a0: Vector2 = _high(S, c, at + tail)
			var a1: Vector2 = _high(S, c, at + tail + run)
			var hole: int = _hole(S, c, at + tail, c.v, run)
			if hole == 1 or y < a0.x - WorldContact.UNDER:
				y = clampf(clampf(a1.x, a1.y - td, a1.y) if hole == 1 else a1.x, y - 0.5 * run, y + float(WorldTrench.data().plow.rise) * run + maxf(0.0, a1.y - a0.y))
			else:
				y = a1.x
			notch = a1.x - y + WorldContact._grooveAt(S, SimWrap.wrap(c.x0 + c.dir * (at + tail + run))) if a1.x - y > WorldContact.UNDER else 0.0
		at += run
	last = minf(last, back)   # (its round end lies over ground World has been at already)
	c.lo = maxf(c.start - c.half, last) if c.lo == -FAR else minf(c.lo, maxf(c.start - c.half, last))


## What kind of ground he'll be on s along: read once for each of World's columns on his way.
func _look_at(S: SimState, c: Slide, s: float) -> String:
	var x: float = SimWrap.wrap(c.x0 + c.dir * s)
	var col: int = int(floor(x / SimConst.COL))
	if not c.looks.has(col):
		c.looks[col] = WorldContact.lookAt(S, x)
	return c.looks[col]


func _add(c: Slide, s0: float, s1: float, hw: float, td: float) -> void:
	if td <= 0.0 or hw <= 0.0:
		return
	var e: Array = WorldGlobe.settleGroove(td, hw)
	var n: int = c.segs.size()
	c.half = maxf(c.half, float(e[1]))
	if n > 0 and absf(c.segs[n - 2] - float(e[1])) < 0.01 and absf(c.segs[n - 1] - float(e[0])) < 0.01 and absf(c.segs[n - 3] - s0) < 0.5:
		c.segs[n - 3] = s1   # the same trench goes on
		return
	c.segs.append_array(PackedFloat32Array([s0, s1, float(e[1]), float(e[0])]))


## What the ground is to be open for in a frame: [the Slide, where its body is drawn along it, strip x, depth z], one for each body that ploughs in it; and one for each that has just stopped doing so off
## the ground's own end, with how much of it is left and what it goes to.
func shown(host: SimHost, a: float) -> Array:
	var out: Array = []
	var n: int = host.S.fighters.size()
	for i in range(mini(cuts.size(), n + host.other_count())):   # (never a body the host doesn't know)
		var c: Slide = cuts[i]
		if c == null or c.segs.is_empty() or (i < n and host.away(i)):
			continue
		var x: float = host.fighter_x(i, a) if i < n else host.other_x(i - n, a)
		if late:
			x = SimWrap.wrap(x - c.dir * c.step)
		out.append([c, SimWrap.sdx(c.x0, x) * c.dir, x, host.fighter_z(i, a) if i < n else host.other_z(i - n, a)])
	for e in closing:
		var c: Slide = e[0]
		var share: float = 1.0 - (float(host.S.tick - int(e[2])) + a) / float(shape().ease_t)
		if share > 0.0:
			out.append([c, c.s, SimWrap.wrap(c.x0 + c.dir * c.s), c.z, share, e[1]])
	return out


## Where the ground opens in front of body i as it is drawn (VFX's pile and flying earth; PaneWorld.plough_edge): {"x": strip x of the open edge on his line, "z", "dir": the way he goes, "half": the
## trench's half width there, "deep": the depth it will have there, "run": how far he has ploughed since he came down, "left": how far he still goes, by a guess that is good near the stop}, units. Empty: he isn't ploughing.
func edge(host: SimHost, i: int, a: float) -> Dictionary:
	var n: int = host.S.fighters.size()
	var c: Slide = cuts[i] if i < mini(cuts.size(), n + host.other_count()) else null
	if c == null or c.segs.is_empty():
		return {}
	var x: float = host.fighter_x(i, a) if i < n else host.other_x(i - n, a)
	var s: float = SimWrap.sdx(c.x0, x) * c.dir
	var f: float = shape().edge_at(c.end - s)
	var half: float = 0.0
	for k in range(0, c.segs.size(), 4):
		if s + f >= c.segs[k] - c.segs[k + 2] and s + f <= c.segs[k + 1] + c.segs[k + 2]:
			half = maxf(half, c.segs[k + 2])
	return {"x": SimWrap.wrap(x + c.dir * f), "z": host.fighter_z(i, a) if i < n else host.other_z(i - n, a), "dir": c.dir, "half": half, "deep": c.depth_at(s + f, 0.0),
			"run": maxf(0.0, s - c.start), "left": maxf(0.0, c.end - s)}
