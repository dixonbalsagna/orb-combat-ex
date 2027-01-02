class_name VfxPlough
extends RefCounted
## Earth thrown up all round a body as it ploughs along the ground (Orb, 22 December; docs/design/ground-that-breaks.md §1.9). In the
## order that sells it: the pile breaking at the body's front; a long low trail of dust left behind, its length the speed; a few big
## chunks tumbling ahead and to the sides, which land and stay; small bits last and fewest. It runs from the first touch to the stop,
## easing off with the speed, and takes the place of the thin backward spray and the three end puffs (earth.gd). Presentation only:
## reads the sim and never writes it. Its own seeded draws (data/vfx/plough.json).

const PATH := "res://data/vfx/plough.json"
const DEFAULTS: Dictionary = {
	"enabled": false,
	"rate_per_s": [24, 40, 62, 84],       # thrown pieces a second at the touch's speed, by the thrower's tier 1 to 4
	"rate_stop": 0.6,                   # the share of that just before the stop
	"ahead_bh": [0.8, 1.2, 1.6, 2.2],    # the highest it flies ahead, at the touch's speed (§1.9)
	"side_bh": [0.5, 0.8, 1.1, 1.5],     # at the sides and behind
	"stop_bh": [0.2, 0.3, 0.4, 0.55],    # all round, just before the stop
	"shares": [0.62, 0.24, 0.14],        # off the front edge, off the sides by the body, off the drop behind (the small bits)
	"edge_bh": 0.5,                      # the front edge runs this far ahead of the body's front, closing to it over the last close_bh
	"close_bh": 3.0,
	"rise_ticks": 10,                    # the pile comes up out of the ground over this long
	"turf_share": 0.22,                  # pieces that are flaps of turf, grass up
	"grass_face": 0.12,                  # and of the clods, those with grass on a face: about one in three carry grass in all
	"bright": ["forest", "jungle"],      # biomes whose turf takes the brighter grass
	"bright_lift": 0.22,                 # how much brighter than the ground's own green
	"pile_size_bh": [0.36, 0.66],        # a lump of the pile, smallest to biggest
	"crumbs": 0.9,                       # small bits of earth among them, this many to a lump
	"crumb_bh": [0.13, 0.27],
	"size_min": 0.5,                     # a thrown piece is this share of its size at least, so no two are alike
	"tint": 0.14,                        # and each is this much lighter or darker, at most
	"pile_turf_share": 0.32,             # in the pile more are sods, and more carry grass, than of what is thrown
	"pile_grass_face": 0.34,
	"grass_tip": 0.75,                   # a grassed lump lying in the pile leans its grass to the camera by this, radians: it looks level
	"settle_ticks": [6, 45, 40],         # a landed piece reads its height again: every 6 ticks for its first 45, then every 40
	"tip_dim": 0.22,                     # and that grass is the biome's own green, this much darker to sit with the ground round it
	"sand_flat": 0.6,                    # on sand the pile is wider than high: this share of a lump's height
	"sand_size": 1.3,                    # and this much larger
	"touch_dust": [0.5, 0.6, 0.6],       # the touch's own cloud under a plough: its puffs' count, size and life, so the trail has room (earth.gd)
	"size_bh": [0.65, 0.48, 0.28],        # a piece's length at the touch's speed: ahead, sides, behind
	"size_stop": 0.6,                   # and the share of it left by the stop
	"burst": 0.3,                        # seconds' worth thrown at once where it touches down again after a hop
	"gravity": 1800.0,                   # units a second squared
	"cap": 240,                          # thrown pieces, flying and lying; the oldest go first
	"pile": [7, 9, 12, 16],               # clods riding at the front, by tier
	"pile_touch_bh": [0.2, 0.3, 0.4, 0.55],   # how high the pile stands at the touch (§1.9)
	"pile_stop_bh": [0.4, 0.6, 0.8, 1.1],     # and by the stop: the heap on its way
	"dust_every": [11, 10, 9, 8],          # ticks between the trail's puffs, by tier
	"dust_bh": [0.6, 0.75, 0.9, 1.05],     # a puff's size
	"dust_s": 0.9,                       # seconds it lasts
	"cover_over": 0.5,                   # over this share of the touch's speed, debris may cover the sliding body (Orb, 22 December)
	"cover_ticks": 15,                   # at most this long at a time
	"clear_ticks": 30,                   # and then this long without
	# Earth jetting back from the hands of a fighter digging in (a skid with LT down): per_s is pieces a second from each hand by tier;
	# back_bh is how far behind the body a piece comes down, so a stream keeps its shape at any speed; the two streams run apart_bh apart
	# in depth; light lifts their tone off the trench's; near_ground is how close a hand is
	"hands": {"enabled": false, "per_s": [70, 85, 100, 115], "size_bh": [0.11, 0.21], "back_bh": [2.1, 2.7], "up_bh": [0.68, 0.76], "air_s": [0.22, 0.27], "spread_bh": 0.03, "apart_bh": 0.35, "near_low": 0.22, "near_short": 0.55, "light": 0.3, "linger_ticks": 4, "near_ground": 8},
	# A knock back on the feet (docs/vfx/feet-slide.md). Sized by the slide's own force, not the thrower's tier: the mean of its speed's and its length's share of the two ranges gives a level
	# between the two of `level`, read in the arrays above the way a tier is (2 is tier 2, 3 the film's).
	"feet": {"enabled": false, "speed": [600.0, 1450.0], "length_bh": [3.5, 8.0], "level": [2.0, 3.0], "off_bh": 0.45, "half_bh": 0.7, "kick": 10, "slab_every_bh": 1.6, "slab_bh": [0.6, 1.0], "slab_flat": 0.3},
	# The earth in every fighter slot, not only the first four (a Pile-On's third enemy and its felled bodies fly past them). At the cap the thrown pieces
	# nearest the two players stay; a sliding body's pile is apart from the cap.
	"every_slot": false,
	"slide_in": false,      # a slide into water splashes (water.gd)
	"pack_share": 0.5,      # a pack body's thrown earth, front pile and dust against a fighter's (with every_slot)
	# A rolling body (tumbleT): no pile and no stream, a kick where it strikes the ground instead (RollStrikes below). turn: of a whole turn between strikes;
	# speed: under the first no strike, at the second full force.
	"roll": {"enabled": false, "turn": 0.5, "gap_ticks": 6, "speed": [150.0, 1400.0], "clods": [4, 12], "up_bh": [0.25, 0.9], "patch_bh": [0.45, 0.8], "patch_flat": 0.28, "dust": [1, 3]},
}
const AHEAD := 0
const SIDE := 1
const BEHIND := 2
const END_BH := 0.6                  # the body's front and back ends, from its middle


class Piece:
	var born: int
	var air: float                   # seconds it flies
	var x0: float
	var x1: float                    # where it comes down
	var z0: float
	var z1: float
	var up: float                    # its highest, above the ground, units
	var size: float
	var turf: bool                   # a flap with grass on it, not a clod
	var rot: float
	var spin: float                  # radians a second; whole turns or halves, so it lands lying
	var top: Color
	var side: Color
	var y0: float = NAN              # the drawn ground where it leaves and lands, read once by the view
	var y1: float = NAN
	var read_tick: int = 0
	var seen: int = 0          # VfxGround.serial when its height was last read
	var late: bool = false     # its one late look is done
	var lift: float = 0.0      # a lump of the pile at rest sits this far up the heap
	var flat: float = 1.0      # its height against its width
	var tip: float = 0.0       # how far it leans its grass to the camera, radians
	var on_line: bool = false        # it comes down where the body has yet to go: the body takes it up again
	var soft: PackedColorArray       # its side and top as drawn under Reduce flashing, worked out once by the view
	var stone: bool = false           # a chip of rock or road: it is calmed further (keep_rock)
	var jet: bool = false            # from a digging hand: short-lived, it shrinks away once down
	var slot: int


class Heap:
	var ahead: float                 # how far past the body's front, units
	var z: float                     # from the body's line
	var up: float                    # its share of the pile's height
	var size: float
	var turf: bool
	var rot: float
	var soft: PackedColorArray       # as Piece.soft
	var stone: bool = false           # as Piece.stone
	var flat: float = 1.0
	var tip: float = 0.0
	var top: Color
	var side: Color


class Run:
	var v0: float = 0.0              # the touch's speed
	var acc: float = 0.0
	var down: bool = false           # sliding on the last tick
	var pile: Array = []             # Heap
	var front: float = 0.0           # the body's front end, x
	var dir: float = 1.0
	var line: float = 0.0
	var high: float = 0.0            # the pile's height now, units
	var edge: float = NAN            # the ground's own open edge, x (PaneWorld.plough_edge, when Rendering's plough is on; set by the view)
	var edge_tick: int = -10
	var off: float = 0.0             # the front edge, units ahead of the body's middle, worked out from the body
	var born: int = 0                # the tick the pile broke up
	var covered: int = 0             # ticks it has been covered without a break
	var clear: int = 0               # ticks left that it may not be
	var cover_tick: int = -1
	var feet: bool = false           # a knock back on the feet: sized by `level`, and it never covers him
	var level: float = 2.0
	var half: float = -1.0           # half the width it is thrown across, units (-1: the trench's)
	var slab_d: float = 0.0          # units travelled since the last slab
	var was_x: float = NAN
	var share: float = 1.0           # a pack body's is less than a fighter's


## When a rolling body strikes the ground. The match sends no event for it, only the roll's spin and angle, so this is the one rule picture and sound share: a
## strike as the roll starts, then at each half turn of it (data `roll.turn`), no closer than `gap_ticks`. Keep one of your own and call step once a sim tick.
## Reads the match, writes nothing.
class RollStrikes:
	var _turned: Dictionary = {}      # slot -> [rot on the last tick, turns since the last strike, tick of the last strike]

	static func rolling(f) -> bool:
		return f.state == "launched" and f.tumbleT >= 0 and f.slide > 0.0 and not f.slideFeet

	## [{slot, x, z, speed (units a second), force (0 to 1, by speed), first (the roll has just started)}], mostly empty.
	func step(S: SimState) -> Array:
		var c: Dictionary = VfxPlough.cfg()["roll"]
		var out: Array = []
		for i in range(S.fighters.size()):
			var f = S.fighters[i]
			if not rolling(f):
				_turned.erase(i)
				continue
			var first: bool = not _turned.has(i)
			if first:
				_turned[i] = [float(f.rot), 0.0, S.tick]
			var was: Array = _turned[i]
			was[1] += absf(wrapf(float(f.rot) - float(was[0]), -PI, PI)) / TAU
			was[0] = float(f.rot)
			var turned: bool = was[1] >= float(c["turn"]) and S.tick - int(was[2]) >= int(c["gap_ticks"])
			if turned:
				was[1] = minf(was[1] - float(c["turn"]), float(c["turn"]))
				was[2] = S.tick
			if not (first or turned) or float(f.slide) < float(c["speed"][0]):
				continue
			var force: float = clampf((float(f.slide) - float(c["speed"][0])) / maxf(float(c["speed"][1]) - float(c["speed"][0]), 1.0), 0.0, 1.0)
			out.append({"slot": i, "x": f.x, "z": f.z, "speed": float(f.slide), "force": force, "first": first})
		return out


static var _cfg: Dictionary = {}

var pieces: Array = []
var runs: Array = [null, null, null, null]
var ran: Array = [false, false, false, false]      # this journey has had the new earth: earth.gd's old clouds at its end stand aside (a new launch clears it)
var _flying: Array = [false, false, false, false]
var _idle: Array = [0, 0, 0, 0]                    # ticks neither launched nor down: the journey's last events come on the first, so it is kept through that one
var _knock: Array = [null, null, null, null]       # the knock back in hand by slot (knock): {until, dist, rush: the end of its carry, or NAN}
var rolls := RollStrikes.new()
var tick: int = 0
var made: int = 0                    # the tests
var puffs: int = 0
var jets_made: int = 0
var _jet_acc: Dictionary = {}        # slot * 2 + hand -> the part of a piece owed
var own_fight: bool = true           # the hub's: false for another fight's, whose poses Animation holds apart
var hands_over: Callable = Callable()      # the tests: a body's hands on the ground, [[x, z], ...]
var field = null                     # the planet's ground (set by the view), for a piece's biome
var look_over: String = ""           # the tests: a ground class
var seed_: int = 0
var pin := VfxPin.new()              # what lies keeps its place on the planet when the line turns


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = DEFAULTS.duplicate(true)
		var v = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		if v is Dictionary:
			for key in v:
				_cfg[key] = v[key]
	return _cfg


static func on() -> bool:
	return bool(cfg().get("enabled", false))


## A knock back on the feet throws earth too (data `feet.enabled`).
static func feet_on() -> bool:
	return on() and bool(cfg()["feet"].get("enabled", false))


## A rolling body kicks up earth where it strikes (data `roll.enabled`).
static func roll_on() -> bool:
	return on() and bool(cfg()["roll"].get("enabled", false))


## A slide into water splashes (data `slide_in`; water.gd).
static func slide_in_on() -> bool:
	return on() and bool(cfg()["slide_in"])


## Earth in every fighter slot (data `every_slot`; skid.gd and lips.gd read it too).
static func every_slot() -> bool:
	return on() and bool(cfg()["every_slot"])


## This body's thrown earth against a fighter's: a pack body's is less, with every slot served.
static func share_of(f) -> float:
	return float(cfg()["pack_share"]) if every_slot() and VfxSkid.is_pack(f) else 1.0


## How many of the match's fighter slots get earth.
static func slots(S: SimState) -> int:
	return S.fighters.size() if every_slot() else mini(4, S.fighters.size())


## The list cut to `cap`, keeping the pieces nearest the two players (by `key`, the piece's x), in their order; among the farthest the oldest go first.
## Counted in bands of four fighter heights, so it costs one pass, not a sort.
static func nearest(list: Array, cap: int, S: SimState, key: StringName) -> Array:
	var over: int = list.size() - cap
	if over <= 0:
		return list
	var players := PackedFloat64Array()
	for k in range(mini(2, S.fighters.size())):      # the seats are the first slots in every mode
		players.append(S.fighters[k].x)
	var wide: float = VfxSkidSteps.BH * 4.0
	var band := PackedInt32Array()
	var count := PackedInt32Array()
	band.resize(list.size())
	count.resize(16)
	for i in range(list.size()):
		var x: float = list[i].get(key)
		var away: float = INF
		for px: float in players:
			away = minf(away, absf(SimWrap.sdx(px, x)))
		var d: int = mini(int(away / wide), 15)
		band[i] = d
		count[d] += 1
	var cut: int = 15      # everything farther than this band goes, and `over` of this one
	while cut > 0 and count[cut] < over:
		over -= count[cut]
		cut -= 1
	var out: Array = []
	for i in range(list.size()):
		if band[i] > cut:
			continue
		if band[i] == cut and over > 0:
			over -= 1
			continue
		out.append(list[i])
	return out


## Does this body plough? A thrown or launched one does; one pushed back on its feet only with feet_on.
static func ploughs(f) -> bool:
	return not f.slideFeet or feet_on()


## An array by tier read at a level between tiers (1 is tier 1, 2.5 halfway from tier 2 to 3). A whole level is that tier's own number.
static func _at(arr: Array, level: float) -> float:
	var l: float = clampf(level - 1.0, 0.0, float(arr.size() - 1))
	var a: int = int(floor(l))
	var b: int = mini(a + 1, arr.size() - 1)
	return lerpf(float(arr[a]), float(arr[b]), l - float(a))


## The level of a feet slide of this speed (units a second) and length (units).
static func force_level(speed: float, length: float) -> float:
	var c: Dictionary = cfg()["feet"]
	var v: float = clampf((speed - float(c["speed"][0])) / maxf(float(c["speed"][1]) - float(c["speed"][0]), 1.0), 0.0, 1.0)
	var d: float = clampf((length / VfxSkidSteps.BH - float(c["length_bh"][0])) / maxf(float(c["length_bh"][1]) - float(c["length_bh"][0]), 0.1), 0.0, 1.0)
	return lerpf(float(c["level"][0]), float(c["level"][1]), 0.5 * (v + d))


## The sim's `knockback`: the short ones are carried along the ground with no slide of their own (kind slideShort, or bump where something stops it), the long ones skid on the feet (slideLong).
func knock(S: SimState, e) -> void:
	var i: int = int(e.victim)
	if not feet_on() or i < 0 or i >= slots(S) or not ["slideShort", "slideLong", "bump"].has(String(e.kind)):
		return
	_grow(slots(S))
	var f = S.fighters[i]
	var carried: bool = String(e.kind) != "slideLong"
	if carried and f.rush == null:
		return
	_knock[i] = {"until": int(e.n), "dist": float(e.amount), "rush": float(f.rush.end) if carried else NAN, "x": float(e.x), "ticks": maxi(int(e.n) - S.tick, 1)}


func reset(seed: int) -> void:
	ran = [false, false, false, false]
	_flying = [false, false, false, false]
	_idle = [0, 0, 0, 0]
	seed_ = seed
	pieces = []
	runs = [null, null, null, null]
	_knock = [null, null, null, null]
	rolls = RollStrikes.new()
	tick = 0
	made = 0
	puffs = 0
	jets_made = 0
	_jet_acc = {}
	pin = VfxPin.new()


## The line has turned: put every piece back where it lies on the planet.
func keep(S: SimState) -> void:
	if not pin.due(S):
		return
	for p: Piece in pieces:
		var a: PackedFloat64Array = pin.move(p.x0, p.z0)
		var b: PackedFloat64Array = pin.move(p.x1, p.z1)
		p.x0 = a[0]
		p.z0 = a[1]
		p.x1 = b[0]
		p.z1 = b[1]
		p.rot -= b[2]      # turned with the line (about the upright, x toward z is the negative way)


func step(S: SimState, debris = null) -> void:
	keep(S)
	tick += 1
	var c: Dictionary = cfg()
	var served: int = slots(S)
	_grow(served)
	var struck: Array = rolls.step(S) if roll_on() else []
	for i in range(served):
		var f = S.fighters[i]
		var run: Run = runs[i]
		var flying: bool = f.state == "launched"
		if flying and not _flying[i]:
			ran[i] = false
		_flying[i] = flying
		_idle[i] = 0 if flying or f.state == "down" else _idle[i] + 1
		if _idle[i] > 1:
			ran[i] = false
		if roll_on() and RollStrikes.rolling(f):      # it rolls: what it had piled lies where it is, and the strikes below take over
			if run != null:
				_rest(run)
			runs[i] = null
			continue
		if feet_on() and _feet(S, f, i, debris):
			continue
		if (f.state != "launched" and f.state != "down") or not ploughs(f) or f.slideFeet:
			if run != null:
				_rest(run)
			runs[i] = null
			continue
		if f.slide <= 0.0:
			if run != null and run.down:
				run.down = false
				if absf(f.vx) > 300.0:
					_scatter(run, f, i)      # a hop: the pile flies apart forward; a new one starts at the landing
				else:
					_rest(run)
			continue
		if f.state != "launched":
			continue
		if run == null:
			run = Run.new()
			runs[i] = run
		var tier: int = clampi(int(floor(f.launchTier + 0.001)), 1, 4)
		var again: bool = run.v0 > 0.0 and not run.down
		run.share = share_of(f)
		run.down = true
		ran[i] = true
		run.v0 = maxf(run.v0, f.slide)
		var u: float = clampf(f.slide / run.v0, 0.0, 1.0)
		run.dir = signf(f.vx) if absf(f.vx) > 1.0 else run.dir
		run.line = f.z
		var left: float = VfxSkid.still_to_slide(S, f, run.dir)
		run.off = VfxSkidSteps.BH * (END_BH + float(c["edge_bh"]) * clampf(left / maxf(float(c["close_bh"]) * VfxSkidSteps.BH, 1.0), 0.0, 1.0))
		run.front = SimWrap.wrap(f.x + run.dir * run.off)
		run.high = VfxSkidSteps.BH * lerpf(float(c["pile_stop_bh"][tier - 1]), float(c["pile_touch_bh"][tier - 1]), u)
		if run.pile.is_empty():
			run.born = tick
			_heap(S, f, i, run, tier)
		var rate: float = float(c["rate_per_s"][tier - 1]) * lerpf(float(c["rate_stop"]), 1.0, u) * run.share
		run.acc += rate / 60.0
		if again:
			run.acc += rate * float(c["burst"])
		while run.acc >= 1.0:
			run.acc -= 1.0
			_throw(S, f, i, float(tier), u)
		if debris != null and not (VfxVapour.dust_on() and i < 4) and tick % int(round(float(c["dust_every"][tier - 1]) / maxf(run.share, 0.05))) == 0:      # with the dust trail on (vapour.gd) the plough's own puffs stand aside
			_trail(S, f, run, float(tier), u, debris)
		if bool(c["hands"]["enabled"]) and digging(f):
			_jets(S, f, i, tier, run.dir)
	_drop_taken(S)
	for s: Dictionary in struck:
		if int(s["slot"]) < served:
			_strike(S, S.fighters[int(s["slot"])], s, debris)
	if every_slot():
		pieces = nearest(pieces, int(c["cap"]), S, &"x1")


## The per-slot lists, long enough for n fighters.
func _grow(n: int) -> void:
	while runs.size() < n:
		runs.append(null)
		ran.append(false)
		_flying.append(false)
		_idle.append(0)
		_knock.append(null)


## One tick of a knock back on the feet, when this fighter is in one. The long skid is the sim's slide (slideFeet); the short one is a carry, read from how far he moved since the last tick.
func _feet(S: SimState, f, i: int, debris) -> bool:
	var k = _knock[i]
	var skid: bool = f.slideFeet and f.state == "launched"
	var carry: bool = k != null and not is_nan(float(k["rush"])) and f.rush != null and absf(float(f.rush.end) - float(k["rush"])) < 0.001 and S.tick <= int(k["until"])
	var run: Run = runs[i]
	if not skid and not carry:
		if run != null and run.feet:      # he has stopped: the pile lies where it is
			_rest(run)
			runs[i] = null
		if k != null and (S.tick > int(k["until"]) + 30 or (not is_nan(float(k["rush"])) and not carry)):
			_knock[i] = null
		return false
	if run == null or not run.feet:
		if run != null:
			_rest(run)
		run = Run.new()
		run.feet = true
		runs[i] = run
		run.was_x = float(k["x"]) if k != null else f.x
	var moved: float = SimWrap.sdx(run.was_x, f.x)
	run.was_x = f.x
	var speed: float = float(f.slide) if skid else absf(moved) * 60.0
	if speed <= 1.0:      # in the hop before the skid, or not yet moving
		return true
	var way: float = signf(f.vx) if skid and absf(f.vx) > 1.0 else signf(moved)
	if way != 0.0:
		run.dir = way
	var c: Dictionary = cfg()
	var fc: Dictionary = c["feet"]
	var bh: float = VfxSkidSteps.BH
	var first: bool = run.v0 <= 0.0
	run.share = share_of(f)
	run.v0 = maxf(run.v0, speed)
	if first:
		var length: float = float(k["dist"]) if k != null else VfxSkid.still_to_slide(S, f, run.dir)
		run.level = force_level(float(k["dist"]) / (float(k["ticks"]) / 60.0) if carry else speed, length)
		run.half = bh * float(fc["half_bh"])
		run.born = tick
	var u: float = clampf(speed / run.v0, 0.0, 1.0)
	run.down = true
	ran[i] = true
	run.line = f.z
	run.off = bh * float(fc["off_bh"])
	run.front = SimWrap.wrap(f.x + run.dir * run.off)
	run.high = bh * lerpf(_at(c["pile_stop_bh"], run.level), _at(c["pile_touch_bh"], run.level), u)
	if run.pile.is_empty():
		_heap(S, f, i, run, clampi(int(round(run.level)), 1, 4))
	var rate: float = _at(c["rate_per_s"], run.level) * lerpf(float(c["rate_stop"]), 1.0, u) * run.share
	run.acc += rate / 60.0
	if first:
		run.acc += float(fc["kick"]) * run.share      # the heels bite: a handful at once
	while run.acc >= 1.0:
		run.acc -= 1.0
		_throw(S, f, i, run.level, u, speed, run.half)
	run.slab_d += absf(moved)
	if first or run.slab_d >= bh * float(fc["slab_every_bh"]):
		run.slab_d = 0.0
		_slabs(S, f, i, run)
	if debris != null and not (VfxVapour.dust_on() and i < 4) and (first or tick % maxi(int(round(_at(c["dust_every"], run.level) / maxf(run.share, 0.05))), 1) == 0):
		_trail(S, f, run, run.level, u, debris)
	return true


## A rolling body's strike: a kick of clods by its force, one short torn patch where it struck, a puff or two. No pile and no long slabs.
func _strike(S: SimState, f, s: Dictionary, debris) -> void:
	var g: Array = _ground_kind(S, f)
	var kind: String = g[2]
	if kind == "":
		return
	var c: Dictionary = cfg()
	var rc: Dictionary = c["roll"]
	var bh: float = VfxSkidSteps.BH
	var slot: int = int(s["slot"])
	var force: float = float(s["force"])
	var dir: float = -1.0 if f.vx < 0.0 else 1.0
	var share: float = share_of(f)
	ran[slot] = true
	var n: int = 0 if kind == "sand" else maxi(2, int(round(lerpf(float(rc["clods"][0]), float(rc["clods"][1]), force) * share)))
	for k in range(n):
		made += 1
		var rng := SimRng.new(SimRng.deriveSeed(seed_ + made * 7919 + slot * 131071 + tick, "vfx.plough"))
		var p := _new(slot)
		var near: float = 1.0 if k % 2 == 0 else -1.0
		p.up = bh * lerpf(float(rc["up_bh"][0]), float(rc["up_bh"][1]), force) * rng.range_(0.5, 1.0)
		p.air = 2.0 * sqrt(2.0 * p.up / float(c["gravity"]))
		p.size = bh * rng.range_(0.08, 0.2) * lerpf(0.8, 1.15, force)
		p.x0 = SimWrap.wrap(f.x + dir * bh * rng.range_(-0.3, 0.3))
		p.x1 = SimWrap.wrap(p.x0 + dir * (float(f.slide) * p.air * 0.5 + bh * rng.range_(-0.3, 0.9)))
		p.z0 = f.z + near * bh * rng.range_(0.1, 0.5)
		p.z1 = p.z0 + near * bh * rng.range_(0.2, 1.0)
		p.stone = kind == "chip"
		p.turf = kind == "clod" and rng.range_(0.0, 1.0) < float(c["turf_share"])
		p.rot = rng.range_(-0.7, 0.7)
		p.spin = near * PI * float(1 + int(rng.range_(0.0, 2.999))) / maxf(p.air, 0.05)
		var cols: Array = _vary(rng, colours(rng, kind, g[1], p.turf))
		p.top = cols[0]
		p.side = cols[1]
		_add(p)
	if ["chip", "plate", "clod"].has(kind):      # the patch: torn up, turned over once, left where it struck
		made += 1
		var rng := SimRng.new(SimRng.deriveSeed(seed_ + made * 7919 + slot * 131071 + tick, "vfx.plough"))
		var p := _new(slot)
		p.up = bh * rng.range_(0.1, 0.25)
		p.air = 2.0 * sqrt(2.0 * p.up / float(c["gravity"]))
		p.size = bh * lerpf(float(rc["patch_bh"][0]), float(rc["patch_bh"][1]), force) * rng.range_(0.85, 1.15) * lerpf(0.75, 1.0, share)
		p.flat = float(rc["patch_flat"])
		p.x0 = SimWrap.wrap(f.x + dir * bh * rng.range_(-0.15, 0.15))
		p.x1 = SimWrap.wrap(p.x0 + dir * bh * rng.range_(0.05, 0.25))
		p.z0 = f.z + bh * rng.range_(-0.25, 0.25)
		p.z1 = p.z0
		p.stone = kind == "chip"
		p.turf = kind == "clod"
		p.rot = rng.range_(-0.5, 0.5)
		p.spin = PI / maxf(p.air, 0.05)
		var cols: Array = _vary(rng, colours(rng, kind, g[1], p.turf))
		p.top = cols[0]
		p.side = cols[1]
		_add(p)
	if debris == null:
		return
	for k in range(maxi(1, int(round(lerpf(float(rc["dust"][0]), float(rc["dust"][1]), force) * share)))):      # behind it, on its line: it covers nobody
		puffs += 1
		var rng := SimRng.new(SimRng.deriveSeed(seed_ + 90001 + puffs * 7919 + tick, "vfx.plough"))
		var size: float = bh * _at(c["dust_bh"], lerpf(1.0, 3.0, force)) * rng.range_(0.7, 1.0)
		var x: float = SimWrap.wrap(f.x - dir * bh * rng.range_(0.6, 1.4))
		debris.dust_puff(VfxPalette.biome_key(x), x, WorldTerrain.groundY(S, x) + size * 0.35, f.z + rng.range_(-0.2, 0.3) * bh, -dir * rng.range_(10.0, 80.0), rng.range_(15.0, 45.0), size * 0.6, size * 1.2, float(c["dust_s"]) * rng.range_(0.6, 0.9), puffs % 3)


## Two torn pieces lifted at the heels and laid tilted beside them, one each side: slabs off a road or rock, sods off turf. Sand and snow tear none.
func _slabs(S: SimState, f, slot: int, run: Run) -> void:
	var g: Array = _ground_kind(S, f)
	if not ["chip", "plate", "clod"].has(g[2]):
		return
	var fc: Dictionary = cfg()["feet"]
	var bh: float = VfxSkidSteps.BH
	for side: float in [-1.0, 1.0]:
		made += 1
		var rng := SimRng.new(SimRng.deriveSeed(seed_ + made * 7919 + slot * 131071 + tick, "vfx.plough"))
		var p := _new(slot)
		p.up = bh * rng.range_(0.25, 0.5)
		p.air = 2.0 * sqrt(2.0 * p.up / float(cfg()["gravity"]))
		p.size = bh * rng.range_(float(fc["slab_bh"][0]), float(fc["slab_bh"][1]))
		p.flat = float(fc["slab_flat"])
		p.x0 = SimWrap.wrap(f.x + run.dir * bh * rng.range_(0.1, 0.5))
		p.x1 = SimWrap.wrap(p.x0 + run.dir * bh * rng.range_(0.2, 0.7))
		p.z0 = f.z + side * run.half * rng.range_(0.5, 0.8)
		p.z1 = p.z0 + side * bh * rng.range_(0.2, 0.55)
		p.stone = g[2] == "chip"
		p.turf = g[2] == "clod"
		p.rot = rng.range_(-0.5, 0.5)
		p.spin = side * PI / maxf(p.air, 0.05)
		var cols: Array = _vary(rng, colours(rng, g[2], g[1], p.turf))
		p.top = cols[0]
		p.side = cols[1]
		_add(p)


func _ground_kind(S: SimState, f) -> Array:
	var cls: String = look_over if look_over != "" else String(WorldContact.surfaceAt(S, f.x))
	var id: int = RenderBiomeLook.id_of(WorldBiomes.biomeAt(f.x))
	if field != null and field.field_world:
		id = int(field.palette_at(field.dir_at(f.x, f.z, S.frame)))
	var kind: String = kind_of(cls, id)
	# above the biome's rock line the ground is drawn as bare rock, whatever its palette says: chips, not turf
	var biome: String = WorldBiomes.biomeAt(f.x)
	if kind == "clod" and RenderBiomeLook.ROCK_ABOVE.has(biome) and WorldTerrain.groundY(S, f.x) > float(RenderBiomeLook.ROCK_ABOVE[biome]):
		kind = "chip"
	return [cls, id, kind]


## What the ground gives: turf and clods off soil and grass, chips where the rock shows and off roads, plates off ice, lumps off snow.
## Sand heaps at the front and throws nothing (its own dust does): the heap hides the thin tip of the cut.
static func kind_of(cls: String, id: int) -> String:
	var name: String = RenderBiomeLook.name_of(id)
	if cls == "water":
		return ""
	if cls == "sand" or name == "desert" or name == "beach":
		return "sand"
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


## A piece's two colours, its top and its sides. Where turf tears: the fresh earth of the trench's own wall under it (the biome's subsoil
## tone), grass on some. Where the rock shows: its two rock tones. Ice: grass-lit top, soil sides. Snow: white-to-shadow.
static func colours(rng: SimRng, kind: String, id: int, turf: bool, grass_face: float = -1.0) -> Array:
	var tones: Array = RenderCraterBands.tones_of(id)      # topsoil or paving, subsoil, rock A, rock B
	var grass: Color = VfxSkid.pal_of(id)["top"]
	if RenderBiomeLook.name_of(id) in cfg()["bright"]:
		grass = (grass as Color).lightened(float(cfg()["bright_lift"]))
	var soil: Color = tones[1]
	match kind:
		"sand":
			var surf: Color = tones[2] if RenderBiomeLook.name_of(id) == "desert" else VfxSkid.pal_of(id)["top"]
			return [_lit(surf), surf.lerp(soil, 0.45)]
		"chip":
			var rock: Color = tones[2] if rng.range_(0.0, 1.0) < 0.5 else tones[3]
			return [_lit(rock), rock]
		"plate":
			return [_lit(grass), soil]
		"lump":
			return [grass, grass.lerp(Color("#0d0f18"), 0.3)]
	var side: Color = soil if rng.range_(0.0, 1.0) < 0.8 else soil.lerp(tones[0], 0.5)
	var top: Color = grass if turf or rng.range_(0.0, 1.0) < (grass_face if grass_face >= 0.0 else float(cfg()["grass_face"])) else _lit(soil)
	return [top, side]


static func _lit(c: Color) -> Color:
	return c.lerp(Color("#fff4dc"), 0.15)


## The same earth, a little lighter or darker from lump to lump: both its faces together.
static func _vary(rng: SimRng, cols: Array) -> Array:
	var t: float = rng.range_(-1.0, 1.0) * float(cfg()["tint"])
	var out: Array = []
	for c: Color in cols:
		out.append(c.lightened(t) if t > 0.0 else c.darkened(-t))
	return out


## The pile at the front: broken earth, highest against the body, lower ahead, mostly on the far side of the line.
func _heap(S: SimState, f, slot: int, run: Run, tier: int) -> void:
	var g: Array = _ground_kind(S, f)
	if g[2] == "":
		return
	var bh: float = VfxSkidSteps.BH
	var half: float = run.half if run.feet else VfxSkid.width_of(S, f, g[0])
	var n: int = maxi(1, int(round(float(cfg()["pile"][tier - 1]) * run.share)))
	var rng := SimRng.new(SimRng.deriveSeed(seed_ + 50021 + slot * 131071 + tick, "vfx.plough"))
	var big: Array = cfg()["pile_size_bh"]
	var small: Array = cfg()["crumb_bh"]
	var crumbs: int = int(round(float(n) * float(cfg()["crumbs"])))
	for k in range(n + crumbs):      # the lumps, then the small earth among them
		var crumb: bool = k >= n
		var h := Heap.new()
		var a: float = (float(k) + rng.range_(0.0, 0.8)) / float(n) if not crumb else rng.range_(0.0, 1.0)
		h.ahead = bh * lerpf(-0.15, 0.7, a)
		if k % 4 == 3:      # and some rolls back into the strip between the edge and him
			h.ahead = -bh * rng.range_(0.2, 0.45)
		h.z = half * (rng.range_(-0.9, 0.8) if h.ahead >= 0.0 else rng.range_(-0.9, -0.2))      # what rolls back beside him keeps to the far side
		h.up = (1.0 - 0.75 * a) * rng.range_(0.35, 1.0)
		h.size = bh * rng.range_(float(big[0]), float(big[1])) * (1.0 - 0.3 * a)
		if crumb:
			h.size = bh * rng.range_(float(small[0]), float(small[1]))
			h.up *= 0.4
		h.stone = g[2] == "chip"
		h.turf = g[2] == "clod" and not crumb and rng.range_(0.0, 1.0) < float(cfg()["pile_turf_share"])
		h.rot = rng.range_(-0.7, 0.7)
		if g[2] == "sand":
			h.flat = float(cfg()["sand_flat"])
			h.size *= float(cfg()["sand_size"])
			h.rot *= 0.3
			h.ahead = bh * lerpf(-0.3, 0.25, (float((k * 7) % n) + 0.5) / float(n))      # across the edge and evenly along it, the near side too: that is where the tip shows
			h.z = half * lerpf(-0.45, 0.9, (float((k * 5) % n) + 0.5) / float(n))
			if crumb:
				h.z = half * rng.range_(-0.45, 0.9)
		var cols: Array = colours(rng, g[2], g[1], h.turf, float(cfg()["pile_grass_face"]))
		if g[2] == "clod" and (cols[0] as Color).g > (cols[0] as Color).r:      # grass on its upper face
			h.tip = float(cfg()["grass_tip"])
			cols[0] = (VfxSkid.pal_of(g[1])["top"] as Color).darkened(float(cfg()["tip_dim"]))
		cols = _vary(rng, cols)
		h.top = cols[0]
		h.side = cols[1]
		run.pile.append(h)


## A long low trail hanging behind: puffs of the ground's dust along his line, well behind him, drifting back.
func _trail(S: SimState, f, run: Run, level: float, u: float, debris) -> void:
	var c: Dictionary = cfg()
	var bh: float = VfxSkidSteps.BH
	puffs += 1
	var rng := SimRng.new(SimRng.deriveSeed(seed_ + 90001 + puffs * 7919 + tick, "vfx.plough"))
	var size: float = bh * _at(c["dust_bh"], level) * lerpf(0.75, 1.0, u) * rng.range_(0.85, 1.15)
	var x: float = SimWrap.wrap(f.x - run.dir * bh * rng.range_(1.2, 2.2))      # behind him, on his line: it covers nobody
	debris.dust_puff(VfxPalette.biome_key(x), x, WorldTerrain.groundY(S, x) + size * 0.55, f.z + rng.range_(-0.2, 0.3) * bh, -run.dir * rng.range_(30.0, 110.0), rng.range_(8.0, 30.0), size * 0.8, size * 1.3, float(c["dust_s"]) * rng.range_(0.8, 1.1), puffs % 3)


## `level`: the tier, or a feet slide's force level. `speed`, `width`: a feet slide's own (-1: the slide's and the trench's).
func _throw(S: SimState, f, slot: int, level: float, u: float, speed: float = -1.0, width: float = -1.0) -> void:
	var c: Dictionary = cfg()
	var g: Array = _ground_kind(S, f)
	var kind: String = g[2]
	if kind == "" or kind == "sand":
		return
	var bh: float = VfxSkidSteps.BH
	made += 1
	var rng := SimRng.new(SimRng.deriveSeed(seed_ + made * 7919 + slot * 131071 + tick, "vfx.plough"))
	var run: Run = runs[slot]
	var dir: float = run.dir
	var half: float = width if width >= 0.0 else VfxSkid.width_of(S, f, g[0])
	var share: Array = c["shares"]
	var pick: float = rng.range_(0.0, float(share[0]) + float(share[1]) + float(share[2]))
	var where: int = AHEAD if pick < float(share[0]) else (SIDE if pick < float(share[0]) + float(share[1]) else BEHIND)
	var high_bh: float = _at(c["ahead_bh" if where == AHEAD else "side_bh"], level)
	var p := _new(slot)
	p.up = bh * lerpf(_at(c["stop_bh"], level), high_bh, u) * rng.range_(0.55, 1.0)
	p.air = 2.0 * sqrt(2.0 * p.up / float(c["gravity"]))
	p.size = bh * float(c["size_bh"][where]) * lerpf(float(c["size_stop"]), 1.0, u) * rng.range_(float(c["size_min"]), 1.0)
	var near: float = 1.0 if rng.range_(0.0, 1.0) < 0.5 else -1.0      # the camera's side, or the far one
	var run_on: float = (speed if speed >= 0.0 else float(f.slide)) * p.air * 0.9                           # about how far the body gets while it flies
	var start: float = 0.0
	var go: float = 0.0
	var z0: float = 0.0
	var z1: float = 0.0
	match where:      # all of it off ground that is breaking (ground-that-breaks.md §1.9): nothing comes from nowhere
		AHEAD:      # off the cut's front edge, its whole width: up, forward and out to both sides
			start = run.off + bh * rng.range_(-0.1, 0.15)
			if tick - run.edge_tick <= 2:      # where the ground is opening, when Rendering's plough says
				start = SimWrap.sdx(f.x, run.edge) * dir + bh * rng.range_(-0.1, 0.15)
			go = run_on + bh * rng.range_(0.2, 1.3) * lerpf(0.4, 1.0, u)
			z0 = near * rng.range_(0.0, 0.95) * half
			z1 = z0 + near * rng.range_(0.2, 1.1) * bh
		SIDE:      # off the cut's two sides, next to the body
			start = bh * rng.range_(-END_BH, END_BH)
			go = run_on * rng.range_(0.35, 0.85)
			z0 = near * half * rng.range_(0.9, 1.05)
			z1 = z0 + near * rng.range_(0.3, 1.3) * bh
		BEHIND:      # off the drop right behind it, low, falling back
			start = -bh * rng.range_(END_BH + 0.05, END_BH + 0.5)
			go = run_on * rng.range_(0.0, 0.2)
			z0 = near * rng.range_(0.3, 0.9) * half
			z1 = z0 + near * rng.range_(0.0, 0.7) * bh
			p.up *= 0.6
			p.air *= sqrt(0.6)
	p.x0 = SimWrap.wrap(f.x + dir * start)
	p.x1 = SimWrap.wrap(p.x0 + dir * go)
	p.z0 = f.z + z0
	p.z1 = f.z + z1
	p.on_line = where == AHEAD and absf(z1) < half + 0.3 * bh      # it may come down where he has yet to go
	p.stone = kind == "chip"
	p.turf = kind == "clod" and rng.range_(0.0, 1.0) < float(c["turf_share"])
	p.rot = rng.range_(-0.7, 0.7)
	p.spin = (1.0 if rng.range_(0.0, 1.0) < 0.5 else -1.0) * PI * float(1 + int(rng.range_(0.0, 2.999))) / maxf(p.air, 0.05)
	var cols: Array = _vary(rng, colours(rng, kind, g[1], p.turf))
	p.top = cols[0]
	p.side = cols[1]
	_add(p)


func _new(slot: int) -> Piece:
	var p := Piece.new()
	p.slot = slot
	p.born = tick
	return p


func _add(p: Piece) -> void:
	pieces.append(p)
	while not every_slot() and pieces.size() > int(cfg()["cap"]):      # with every slot served the step trims, by nearness
		pieces.pop_front()


## The stop: the pile comes to rest where it is, as the heap. Each of its clods becomes a lying piece.
func _rest(run: Run) -> void:
	for h: Heap in run.pile:
		var p := _lying(run, h)
		p.air = 0.001
		p.x1 = p.x0
		p.z1 = p.z0
		p.up = 0.0
		p.spin = 0.0
		p.born = tick - 1
		p.lift = minf(run.high * h.up, h.size * 0.45)      # the pile keeps its shape where it comes to rest, never clear of the ground
		_add(p)
	run.pile = []


## A hop's take-off: the pile flies apart forward.
func _scatter(run: Run, f, slot: int) -> void:
	var c: Dictionary = cfg()
	var bh: float = VfxSkidSteps.BH
	var k: int = 0
	for h: Heap in run.pile:
		var p := _lying(run, h)
		p.slot = slot
		p.up = bh * (0.4 + 0.5 * h.up)
		p.air = 2.0 * sqrt(2.0 * p.up / float(c["gravity"]))
		p.x1 = SimWrap.wrap(p.x0 + run.dir * (absf(f.vx) * p.air * 0.4 + bh * float(k % 4) * 0.5))
		p.z1 = p.z0 + (h.z * 0.8)
		p.spin = TAU / maxf(p.air, 0.05)
		p.born = tick
		_add(p)
		k += 1
	run.pile = []


func _lying(run: Run, h: Heap) -> Piece:
	var p := _new(0)
	p.x0 = SimWrap.wrap(run.front + run.dir * h.ahead)
	p.z0 = run.line + h.z
	p.size = h.size
	p.turf = h.turf
	p.stone = h.stone
	p.rot = h.rot
	p.flat = h.flat
	p.tip = h.tip
	p.top = h.top
	p.side = h.side
	return p


## One that came down on the way ahead goes when the body gets there: it is taken up into the ploughing.
func _drop_taken(S: SimState) -> void:
	var keep: Array = []
	for p: Piece in pieces:
		if p.jet and float(tick - p.born) / 60.0 >= p.air + float(cfg()["hands"]["linger_ticks"]) / 60.0:
			continue
		if p.on_line and float(tick - p.born) / 60.0 >= p.air:
			var f = S.fighters[p.slot]
			var run: Run = runs[p.slot]
			if run != null and (f.state == "launched" or run.feet) and SimWrap.sdx(f.x, p.x1) * run.dir < END_BH * VfxSkidSteps.BH:
				continue
		keep.append(p)
	pieces = keep


## Is this body digging its hands in (the skid's LT, Simulation's state; a match with no skid ways has none)?
static func digging(f) -> bool:
	var k = f.get("skd")
	return k != null and k.dig and f.slide > 0.0


## Where a digging body's hands are on the ground, as Animation draws them (docs/animation/pending/skid-dig-read): x and depth of each
## hand near enough the ground. A broken arm is not placed, so it gives none.
func hands(S: SimState, f) -> Array:
	if hands_over.is_valid():
		return hands_over.call(S, f)
	if not own_fight:
		return []
	var a = RenderAnim.fighter(S, f)
	var m: float = 1.0 if a.vface >= 0.0 else -1.0
	var near: float = float(cfg()["hands"]["near_ground"])
	var out: Array = []
	for n: String in ["hand_r", "hand_l"]:
		var p: Vector3 = a.socket(n)
		var v: Vector2 = Vector2(m * p.x, p.y - FighterView.PIVOT_Y).rotated(-float(f.rot)) + Vector2(0.0, FighterView.PIVOT_Y)
		var x: float = SimWrap.wrap(f.x + v.x)
		if f.y + v.y - WorldTerrain.groundY(S, x, f.z) <= near:
			out.append([x, f.z + clampf(p.z, -30.0, 30.0)])
	return out


## Two jets of earth from the hands, back along the slide and low. They come out of the plough's own pool and never push anything out of it.
func _jets(S: SimState, f, slot: int, tier: int, dir: float) -> void:
	var g: Array = _ground_kind(S, f)
	if g[2] == "":
		return
	var at: Array = hands(S, f)
	for h in range(at.size()):
		var key: int = slot * 2 + h
		var owed: float = float(_jet_acc.get(key, 0.0)) + float(cfg()["hands"]["per_s"][tier - 1]) / 60.0
		while owed >= 1.0:
			owed -= 1.0
			_jet(f, slot, tier, dir, g, at[h], 1.0 if h == 0 else -1.0)
		_jet_acc[key] = owed


func _jet(f, slot: int, tier: int, dir: float, g: Array, hand: Array, side: float) -> void:
	var c: Dictionary = cfg()["hands"]
	var bh: float = VfxSkidSteps.BH
	jets_made += 1
	var rng := SimRng.new(SimRng.deriveSeed(seed_ + 70001 + jets_made * 7919 + slot * 131071 + tick, "vfx.plough"))
	var p := _new(slot)
	p.jet = true
	p.size = bh * rng.range_(float(c["size_bh"][0]), float(c["size_bh"][1])) * (0.85 + 0.1 * float(tier))
	p.up = bh * rng.range_(float(c["up_bh"][0]), float(c["up_bh"][1])) * (float(c["near_low"]) if side > 0.0 else 1.0)      # one skims, one arcs: two streams to the eye
	p.air = rng.range_(float(c["air_s"][0]), float(c["air_s"][1]))
	p.x0 = SimWrap.wrap(float(hand[0]) - dir * f.slide / 60.0 * rng.range_(0.0, 1.0))      # all along what the hand swept this tick
	p.x1 = SimWrap.wrap(p.x0 + dir * (f.slide * p.air - bh * rng.range_(float(c["back_bh"][0]), float(c["back_bh"][1])) * (float(c["near_short"]) if side > 0.0 else 1.0)))      # it falls back from a body that goes on
	p.z0 = float(hand[1]) + rng.range_(-4.0, 4.0)
	p.z1 = p.z0 + bh * (side * float(c["apart_bh"]) + rng.range_(-float(c["spread_bh"]), float(c["spread_bh"])))      # the two streams part as they go
	p.rot = rng.range_(-0.7, 0.7)
	p.spin = (1.0 if rng.range_(0.0, 1.0) < 0.5 else -1.0) * TAU / maxf(p.air, 0.05)
	var cols: Array = _vary(rng, colours(rng, g[2], g[1], false, 0.0))
	p.top = (cols[0] as Color).lerp(Color("#fff4dc"), float(c["light"]))      # fresh and light, to stand off the trench and the lumps
	p.side = (cols[1] as Color).lerp(Color("#fff4dc"), float(c["light"]) * 0.6)
	_add(p)


## The pile's height a share of the way along the slide: the touch's, growing to the heap's.
func height(i: int, S: SimState, way: float) -> float:
	var c: Dictionary = cfg()
	var tier: int = clampi(int(floor(S.fighters[i].launchTier + 0.001)), 1, 4)
	return VfxSkidSteps.BH * lerpf(float(c["pile_touch_bh"][tier - 1]), float(c["pile_stop_bh"][tier - 1]), clampf(way, 0.0, 1.0))


## May debris cover this fighter on this tick? Only a body still sliding over half the touch's speed, so one that can't act, and not
## for longer than cover_ticks at a time, then clear_ticks without (docs/design/ground-that-breaks.md §1.9).
func may_cover(i: int, S: SimState) -> bool:
	var run: Run = runs[i] if i < runs.size() else null
	if run == null or run.feet or not run.down or run.clear > 0:
		return false
	return S.fighters[i].state == "launched" and S.fighters[i].slide > run.v0 * float(cfg()["cover_over"])


## The view says it has covered him on this tick (or hasn't): counts the run of ticks.
func count_cover(i: int, covered: bool) -> void:
	var run: Run = runs[i] if i < runs.size() else null
	if run == null or run.cover_tick == tick:
		return
	run.cover_tick = tick
	if run.clear > 0:
		run.clear -= 1
	elif covered:
		run.covered += 1
		if run.covered >= int(cfg()["cover_ticks"]):
			run.covered = 0
			run.clear = int(cfg()["clear_ticks"])
	else:
		run.covered = 0


## Where a thrown piece is now: its x, how high above the straight line from the ground it left to the ground it lands on, its z, and
## how far through its flight it is (1 once it lies).
func at(p: Piece) -> Dictionary:
	var t: float = minf(float(tick - p.born) / 60.0, p.air)
	var k: float = t / maxf(p.air, 0.001)
	return {"k": k, "x": SimWrap.wrap(p.x0 + SimWrap.sdx(p.x0, p.x1) * k), "h": 4.0 * p.up * k * (1.0 - k), "z": lerpf(p.z0, p.z1, k)}
