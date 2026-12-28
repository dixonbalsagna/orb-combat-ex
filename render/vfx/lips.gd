class_name VfxLips
extends RefCounted
## Torn turf and clods along both lips of a sliding body's trench (docs/vfx/ground-breaks.md, "Lips"): small low pieces that lie where the
## ground was torn, trailing the way it was thrown, few just past the touch and more toward the stop. Held by the hub, drawn by lips_view.gd.
## Its own switch beside the slabs' (data/vfx/skid.json "lips"). Presentation only: reads the sim and never writes it. Its own seeded draws.

const DEFAULTS: Dictionary = {
	"enabled": false,
	"from_bh": -3.0,                # where they start, from where the slide began (under 0: back round the scoop of the touch)
	"gap_bh": [1.3, 0.4],           # along each lip: at the start, and at the stop
	"long_bh": 0.6,                 # the longest piece; the others are 0.6 and 0.35 of it
	"high_bh": 0.25,                # the tallest
	"out": [-0.25, 0.45],            # about the trench's lip, body heights: under 0 just inside the cut, over 0 out on the ground
	"share": [0.12, 0.2, 0.7, 1.0],        # by the thrower's tier 1 to 4: how many places on a lip give anything
	"start_share": [0.08, 0.15, 0.75, 0.9],  # by tier: a few small ones more round where it began, so the thrower's half is not bare
	"start_bh": 8.0,                # ... up to this far from where the slide began
	"long_share": 0.33,             # this many of them are drawn out longer, along the way it went
	"long_x": 0.75,
	"end_bh": 5.0,                  # short of the stop by this much or less they are the biggest
	"end_big": 1.3,
	"lay_bh": [0.07, 0.12],         # how far a piece may follow the ground up or down from its middle: the far lip, the near lip
	"hang_share": 0.6,              # on the near lip, how often a place's first piece hangs over the edge (the others lie out on the ground)
	"bright": ["forest", "jungle"],  # where the ground's grass is too dark to show on the sods: they take it lightened
	"bright_lift": 0.22,
	"crumbs": [0.15, 0.3, 0.6, 1.0],  # by the thrower's tier: how often a piece has a crumb broken off beside it
	"crumb_size": 0.35,
	"end_clear_bh": 1.5,             # nothing lies this near where the body stops
	"cap": 480,
}
const SIZES: Array = [1.0, 0.6]
const FAR_BACK_BH := 0.25            # the far lip's lie this much farther back: its wall faces the camera, and a piece down it looks stood on end

class Piece:
	var kind: String = "clod"    # "clod", "turf", "chip", "plate" or "lump"
	var x: float = 0.0           # its middle along the line, and its depth
	var z: float = 0.0
	var side: float = 1.0        # which lip: +1 the camera's side
	var line: float = 0.0        # the fighters' line where it was torn
	var base: PackedVector2Array = PackedVector2Array()   # its foot on the ground: (along from x, depth from z)
	var head: PackedVector2Array = PackedVector2Array()   # its upper face, the same points drawn in and pushed the way it went
	var rise: PackedFloat32Array = PackedFloat32Array()   # each upper point's height over the ground
	var top := Color.WHITE       # the upper face
	var front := Color.WHITE     # a face turned to the camera
	var shade := Color.WHITE     # a face turned away or along the line
	var born: int = 0
	var off: float = 0.0         # units out from the trench's lip (under 0: just inside the cut)
	var placed: bool = false     # z has been read off the cut, once, when the trench had passed it
	var slot: int = 0            # whose body tore it
	var half: float = 0.0        # the trench's half width there, about
	var yaw: float = 0.0         # how far the line has turned under it: its shape is turned by this about (x, z)
	var lay: float = 0.0         # units it may follow the ground up or down from its middle (0: all the way, hung over the edge)
	var serial: int = 0          # its number in the order torn: the view's meshes go by it

var pieces: Array = []           # Piece, oldest first
var shared: Dictionary = {}      # Piece -> the shape a pane's view made of it, for the other pane (lips_view.gd; drawing only)
var _serial: int = 0
var field = null                 # the drawing pane's tile ground, read only, for its colours
var look_over: String = ""       # the tests: this ground class everywhere
var seed_: int = 1
var tick: int = 0
var pin := VfxPin.new()          # what lies keeps its place on the planet when the line turns
var _runs: Array = [null, null, null, null]   # per fighter slot: {x0, dir, next, k}
static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = DEFAULTS.duplicate(true)
		var v = VfxSkidSteps.cfg().get("lips", {})
		if v is Dictionary:
			for key in v:
				_cfg[key] = v[key]
	return _cfg


static func on() -> bool:
	return bool(cfg().get("enabled", false))


func reset(seed: int) -> void:
	pin = VfxPin.new()
	seed_ = seed
	pieces = []
	shared = {}
	_serial = 0
	tick = 0
	_runs = [null, null, null, null]


## One unfrozen tick: tear the lips as far as each sliding body has got.
## The line has turned: put every piece back where it lies on the planet. One not yet set on its lip is kept by its place on the
## fighters' line, which it reads the cut from.
func keep(S: SimState) -> void:
	if not pin.due(S):
		return
	for p: Piece in pieces:
		var was: float = p.z if p.placed else p.line
		var a: PackedFloat64Array = pin.move(p.x, was)
		p.x = a[0]
		p.z += a[1] - was
		p.line += a[1] - was
		p.yaw += a[2]


func step(S: SimState) -> void:
	keep(S)
	tick += 1
	var bh: float = VfxSkidSteps.BH
	var c: Dictionary = cfg()
	while _runs.size() < VfxPlough.slots(S):
		_runs.append(null)
	for i in range(mini(_runs.size(), S.fighters.size())):
		var f = S.fighters[i]
		if f.slide <= 0.0 or f.slideFeet:      # in the air or on its feet: no trench, no lips (a body rolling to its stop still cuts one)
			if _runs[i] != null and f.state != "launched" and not bool(_runs[i].get("cleared", false)):
				_runs[i].cleared = true
				_clear_stop(f, i)
			continue
		var run = _runs[i]
		if run == null or absf(SimWrap.sdx(run.x0, f.slideX0)) > 1.0 or f.slideD < run.last - 1.0:
			var way: float = SimWrap.sdx(f.slideX0, f.x)
			run = {"x0": f.slideX0, "dir": signf(f.vx) if absf(f.vx) > 1.0 else (signf(way) if absf(way) > 1.0 else 1.0), "next": float(c["from_bh"]) * bh, "k": 0, "last": f.slideD}
			_runs[i] = run
		run.last = f.slideD
		if int(run.k) > 0 and f.slideD - float(run.next) > 4.0 * bh:      # it went on through the air: nothing was torn under it
			run.next = f.slideD - bh
		var cls: String = look_over if look_over != "" else String(WorldContact.lookAt(S, f.x))
		var left: float = VfxSkid.still_to_slide(S, f, run.dir)
		if not bool(run.get("begun", false)):      # behind the first place, down the scoop of the touch
			run.begun = true
			var at: float = float(c["from_bh"]) * bh - 3.0 * bh
			while at < float(c["from_bh"]) * bh:
				for side: float in [1.0, -1.0]:
					_start(S, f, i, -100 - int(-at / bh), cls, float(run.dir), side, SimWrap.wrap(f.x - float(run.dir) * (f.slideD - at)), bh)
				at += 1.2 * bh
		while float(run.next) <= f.slideD - 0.3 * bh:
			var s: float = run.next
			var done: float = clampf(s / maxf(f.slideD + left, 1.0), 0.0, 1.0)      # how far along the whole trench
			var gap: float = bh * lerpf(float(c["gap_bh"][0]), float(c["gap_bh"][1]), done)
			var tier: int = clampi(int(floor(f.launchTier + 0.001)), 1, 4)
			var left_here: float = f.slideD - s + left      # how far short of the stop this place is, about
			for side: float in [1.0, -1.0]:
				_tear(S, f, i, int(run.k), cls, float(run.dir), side, SimWrap.wrap(f.x - float(run.dir) * (f.slideD - s)), gap, done, tier, left_here)
			if s < float(c["start_bh"]) * bh:
				for side: float in [1.0, -1.0]:
					_start(S, f, i, int(run.k), cls, float(run.dir), side, SimWrap.wrap(f.x - float(run.dir) * (f.slideD - s)), gap)
			run.next = s + gap
			run.k = int(run.k) + 1


## What one place on one lip gets. One rule for every tier and both lips: how many places give anything goes by the thrower's tier; two
## sizes, a third drawn out, the biggest short of the stop; on the near lip some hang over the edge, on the far one they lie back from it.
func _tear(S: SimState, f, slot: int, k: int, cls: String, dir: float, side: float, x: float, gap: float, done: float, tier: int, left: float) -> void:
	var rng := SimRng.new(SimRng.deriveSeed(seed_ + k * 7919 + slot * 131071 + int(side * 17.0) + int(f.slideX0), "vfx.lips"))
	var bh: float = VfxSkidSteps.BH
	var c: Dictionary = cfg()
	if rng.range_(0.0, 1.0) >= float(c["share"][tier - 1]) * (0.75 + 0.25 * done):
		return
	var count: int = 1 + (1 if rng.range_(0.0, 1.0) < 0.5 * done else 0)
	var spread: float = 0.4 if tier >= 3 else 1.3      # a handful lies unevenly
	var first_hangs: bool = rng.range_(0.0, 1.0) < float(c["hang_share"])
	for n in range(count):
		var size: float = SIZES[0] if n == 0 and rng.range_(0.0, 1.0) < 0.35 + 0.3 * done else SIZES[1]
		var px: float = SimWrap.wrap(x + gap * rng.range_(-spread, spread))
		var hangs: bool = side > 0.0 and (first_hangs == (n == 0))
		var big: float = float(c["end_big"]) if left <= float(c["end_bh"]) * bh else 1.0
		_add(S, f, slot, rng, cls, dir, side, px, size, hangs, big)
		_crumb(S, f, slot, k * 4 + n, cls, dir, side, px, gap, tier, hangs)
		if hangs and rng.range_(0.0, 1.0) < done:      # what hangs over the edge is broken: toward the stop, a second piece beside it
			_add(S, f, slot, rng, cls, dir, side, SimWrap.wrap(px + gap * rng.range_(0.3, 0.6) * (1.0 if rng.range_(0.0, 1.0) < 0.5 else -1.0)), SIZES[1], true, big)


## A crumb broken off beside a piece, with its own draws so it moves nothing else.
func _crumb(S: SimState, f, slot: int, k: int, cls: String, dir: float, side: float, x: float, gap: float, tier: int, hangs: bool) -> void:
	var c: Dictionary = cfg()
	var rng := SimRng.new(SimRng.deriveSeed(seed_ + 70001 + k * 7919 + slot * 131071 + int(side * 17.0) + int(f.slideX0), "vfx.lips"))
	if rng.range_(0.0, 1.0) >= float(c["crumbs"][tier - 1]):
		return
	var px: float = SimWrap.wrap(x + gap * rng.range_(0.2, 0.6) * (1.0 if rng.range_(0.0, 1.0) < 0.5 else -1.0))
	_add(S, f, slot, rng, cls, dir, side, px, float(c["crumb_size"]), hangs, 1.0)


## The stop: nothing lies close by it. None of these has been drawn yet (a piece waits until the body is well past).
func _clear_stop(f, slot: int) -> void:
	var near: float = float(cfg()["end_clear_bh"]) * VfxSkidSteps.BH
	pieces = pieces.filter(func(p): return p.slot != slot or absf(SimWrap.sdx(f.x, p.x)) >= near)


## Make one piece at x and keep it: its ground, shape, place about the lip and how far it may follow the slope.
func _add(S: SimState, f, slot: int, rng: SimRng, cls: String, dir: float, side: float, x: float, size: float, hangs: bool, big: float) -> void:
	var bh: float = VfxSkidSteps.BH
	var c: Dictionary = cfg()
	var half: float = VfxSkid.half_width(f, cls)
	var id: int = RenderBiomeLook.id_of(WorldBiomes.biomeAt(x))
	if field != null and field.field_world:
		id = int(field.palette_at(field.dir_at(x, f.z + side * half, S.frame)))
	var kind: String = kind_of(cls, id)
	if kind == "":
		return
	var off: float = bh * (rng.range_(float(c["out"][0]), -0.05) if hangs else rng.range_(0.0, float(c["out"][1])))
	if side < 0.0:
		off += FAR_BACK_BH * bh
	var long_x: float = float(c["long_x"]) if rng.range_(0.0, 1.0) < float(c["long_share"]) and not hangs else 1.0      # the drawn out ones lie on the ground
	var p := shape(rng, kind, id, dir, side, size, hangs, long_x, big)
	p.x = x
	p.z = f.z + side * maxf(half + off, 0.6 * bh)      # until the view reads the lip off the cut
	p.off = off
	p.slot = slot
	p.half = half
	p.line = f.z
	p.side = side
	p.born = tick
	p.lay = 0.0 if hangs else bh * float(c["lay_bh"][0 if side < 0.0 else 1])
	p.serial = _serial
	_serial += 1
	pieces.append(p)
	while pieces.size() > int(c["cap"]):
		pieces.pop_front()      # the oldest trench's go first


## One small piece round where the slide began, some of the time, with its own draws so it moves nothing else.
func _start(S: SimState, f, slot: int, k: int, cls: String, dir: float, side: float, x: float, gap: float) -> void:
	var c: Dictionary = cfg()
	var tier: int = clampi(int(floor(f.launchTier + 0.001)), 1, 4)
	var rng := SimRng.new(SimRng.deriveSeed(seed_ + 99991 + k * 7919 + slot * 131071 + int(side * 17.0) + int(f.slideX0), "vfx.lips"))
	if rng.range_(0.0, 1.0) >= float(c["start_share"][tier - 1]):
		return
	var px: float = SimWrap.wrap(x + gap * rng.range_(-0.8, 0.8))
	_add(S, f, slot, rng, cls, dir, side, px, SIZES[1], side > 0.0 and rng.range_(0.0, 1.0) < 0.5, 1.0)


## What the ground gives at a lip: turf and clods off soil and grass, chips off rock and road, plates off ice, lumps off snow, nothing off sand.
static func kind_of(cls: String, id: int) -> String:
	var name: String = RenderBiomeLook.name_of(id)
	if cls == "sand" or name == "desert" or name == "beach" or cls == "water":
		return ""
	if cls == "ice":
		return "plate"
	if cls == "snow" or name == "snow":
		return "lump"
	if cls == "paving" or cls == "crust" or name == "city" or name == "village":
		return "chip"
	var top: Color = VfxSkid.pal_of(id)["top"]
	if (cls == "rock" or cls == "shingle") and not (top.g > top.r * 1.04 and top.g > top.b):
		return "chip"      # bare rock; where the ground is drawn green over it, turf tears as anywhere
	return "clod"


static func _lit(c: Color) -> Color:
	return c.lerp(Color("#fff4dc"), 0.15)


static func _shade(c: Color) -> Color:
	return c.lerp(Color("#0d0f18"), 0.3)


## One piece's shape and colours, about its own middle: long the way it was thrown and out from the line, its forward end the higher.
static func shape(rng: SimRng, kind: String, id: int, dir: float, side: float, size: float, inner: bool = false, long_x: float = 1.0, big: float = 1.0) -> Piece:
	var bh: float = VfxSkidSteps.BH
	var c: Dictionary = cfg()
	var tones: Array = RenderCraterBands.tones_of(id)      # topsoil or paving, subsoil, rock A, rock B
	var grass: Color = VfxSkid.pal_of(id)["top"]
	for name in c["bright"]:
		if RenderBiomeLook.id_of(str(name)) == id:
			grass = grass.lightened(float(c["bright_lift"]))
	var p := Piece.new()
	p.kind = kind
	var long_: float = bh * float(c["long_bh"]) * size * rng.range_(0.85, 1.0)
	var high: float = bh * float(c["high_bh"]) * lerpf(0.55, 1.0, size) * rng.range_(0.8, 1.0)
	long_ *= big
	var wide: float = long_ * rng.range_(0.5, 0.75)
	if kind == "clod" and (inner or rng.range_(0.0, 1.0) < 0.2):
		p.kind = "turf"      # a sod rolled over: longer and broader than a clod, flatter, its grass up and its soil under it
		long_ *= 1.05
		wide = long_ * rng.range_(0.65, 0.85)
		high *= 0.75
	elif kind == "plate":
		high *= 0.5
	if side < 0.0:
		wide *= 0.75
		high *= 0.7
	long_ *= long_x
	# the drawn-out ones lie nearly along the way it went, and so does anything on the far lip (turned out, it would point up the screen)
	var turn: float = deg_to_rad(rng.range_(6.0, 18.0) if long_x > 1.0 or side < 0.0 else rng.range_(12.0, 40.0))
	var along := Vector2(cos(turn) * dir, sin(turn) * side)
	var across := Vector2(-along.y, along.x)
	# its foot: a torn outline, a point at the tail and a blunt, broken head (along its length, across it)
	var outline: Array = [Vector2(-0.8, 0.02), Vector2(-0.1, 0.5), Vector2(0.38, 0.4), Vector2(0.5, -0.1), Vector2(0.08, -0.48)]
	if p.kind == "chip":
		outline = [Vector2(-0.55, 0.0), Vector2(0.05, 0.45), Vector2(0.48, 0.15), Vector2(0.2, -0.45)]
	elif p.kind == "lump":
		outline = [Vector2(-0.45, 0.0), Vector2(-0.22, 0.45), Vector2(0.25, 0.45), Vector2(0.48, 0.0), Vector2(0.22, -0.45), Vector2(-0.25, -0.45)]
	var draw_in: float = 0.82 if p.kind == "turf" or p.kind == "plate" else 0.58
	for q: Vector2 in outline:
		var u: float = q.x + rng.range_(-0.08, 0.08)
		var v: float = q.y + rng.range_(-0.08, 0.08)
		var foot: Vector2 = along * (u * long_) + across * (v * wide)
		p.base.append(foot)
		p.head.append(foot * draw_in + along * (long_ * 0.16))
		p.rise.append(high * clampf(0.15 + 0.65 * (u + 0.55), 0.1, 1.0))      # higher toward the head, the way it went
	var soil: Color = tones[1]
	match p.kind:
		"turf":
			p.top = _lit(grass) if rng.range_(0.0, 1.0) < 0.3 else grass
			p.front = soil
			p.shade = tones[0]
		"clod":
			# some clods still carry their grass
			p.top = grass if rng.range_(0.0, 1.0) < 0.35 else _lit(soil)
			p.front = soil if rng.range_(0.0, 1.0) < 0.65 else tones[0]
			p.shade = tones[0]
		"chip":
			var rock: Color = tones[2] if rng.range_(0.0, 1.0) < 0.5 else tones[3]
			p.top = _lit(rock)
			p.front = rock
			p.shade = _shade(rock)
		"plate":
			p.top = _lit(grass)
			p.front = soil
			p.shade = _shade(soil)
		_:
			p.top = grass
			p.front = _shade(grass)
			p.shade = _shade(_shade(grass))
	return p
