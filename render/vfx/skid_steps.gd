class_name VfxSkidSteps
extends RefCounted
## The one step list of a skid that tears a trench, for eye and ear (docs/vfx/ground-breaks.md, "A skid that tears a trench";
## Audio's spacing, docs/audio/ground-breaks.md section 9). It follows the journey itself, the touch point (fighter.slideX0) and where the
## body is now, so nothing waits for World's cut. Pure: the same calls give the same steps. Presentation only: reads, never writes.
## Audio can use it as it is: one object per sliding body, `begin` at the touch, `advance` once a tick, a Step per thing that comes up.
## Each Step says what stands there (`stands`), decided here once for eye and ear from the ground's look class and the thrower's tier, and the
## gaps are uneven (gap_min to gap_max of the usual), drawn from the touch point, so every player and both users see the same row.

const BH := 75.0                     # the game's body height (the numbers in data are in these)
const PATH := "res://data/vfx/skid.json"
const DEFAULTS: Dictionary = {
	"enabled": false, "full_speed": 3600.0, "close_k": 0.55, "min_gap_ticks": 6, "max_steps": 24,
	"base_bh": {"rock": 4.0, "soil": 4.0, "sand": 4.0, "mud": 4.0, "ice": 4.0, "paving": 4.0},
	"gap_min": 0.6, "gap_max": 1.4,
	"near_from_bh": 10.0, "near_high_bh": [0.8, 0.8, 1.1, 1.5],
	# what stands beside the trench by the ground's look class, tiers 1 to 4 (Game Design, docs/design/ground-that-breaks.md 1.9); a class not listed: nothing
	"stands": {
		"rock": ["none", "slab", "slab", "slab"], "frost": ["none", "slab", "slab", "slab"], "crust": ["none", "slab", "slab", "slab"],
		"paving": ["slab", "slab", "slab", "slab"], "turf": ["sod", "sod", "sod", "sod"], "litter": ["sod", "sod", "sod", "sod"],
		"soil": ["sod", "sod", "sod", "sod"], "ice": ["none", "none", "plate", "plate"],
	},
	"own_max": 2.0,      # a slide with a trench size of its own has slabs at most this much larger (VfxSkid.own_size)
}

class Step:
	var k: int = 0          # 0, 1, 2 ... along the slide (a step skipped for the minimum gap keeps its number)
	var x: float = 0.0      # where along the line
	var s: float = 0.0      # distance from the touch point, units
	var u: float = 0.0      # speed as a share of full_speed
	var tick: int = 0
	var ground: String = ""   # the family the spacing is read from
	var stands: String = "none"   # what stands there: "slab", "sod", "plate" or "none"

static var _cfg: Dictionary = {}
static var _loaded: bool = false

var x0: float = 0.0
var next_s: float = 0.0
var k: int = 0
var last_tick: int = -1000000
var made: int = 0
var tier: int = 1
var _gaps: SimRng = null


static func cfg() -> Dictionary:
	if not _loaded:
		_loaded = true
		_cfg = DEFAULTS.duplicate(true)
		var v = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		if v is Dictionary:
			for key in v:
				_cfg[key] = v[key]
	return _cfg


static func on() -> bool:
	return bool(cfg().get("enabled", false))


## The family a ground class's spacing is read from.
static func family(cls: String) -> String:
	if cls == "rock" or cls == "rubble" or cls == "crust" or cls == "shingle":
		return "rock"
	if cls == "sand" or cls == "ash" or cls == "snow":
		return "sand"
	if cls == "mud":
		return "mud"
	if cls == "ice":
		return "ice"
	if cls == "paving":
		return "paving"
	return "soil"


## What stands beside the trench at a step, by the ground's look class and the thrower's tier.
static func stands_for(look: String, tier_: int) -> String:
	var row = (cfg()["stands"] as Dictionary).get(look)
	return String(row[clampi(tier_, 1, 4) - 1]) if row is Array and (row as Array).size() == 4 else "none"


## Distance to the next step, in units: the ground's base spacing, closing to a little over half as the body slows.
static func step_len(ground: String, u: float) -> float:
	var c: Dictionary = cfg()
	var base: float = float((c["base_bh"] as Dictionary).get(ground, 4.0))
	var close: float = float(c["close_k"])
	return base * BH * (close + (1.0 - close) * clampf(u, 0.0, 1.0))


## look: the ground's class where he touched (WorldContact.lookAt); tier_: the thrower's tier at the send.
func begin(touch_x: float, look: String, tier_: int = 1) -> void:
	x0 = touch_x
	k = 0
	made = 0
	tier = clampi(tier_, 1, 4)
	last_tick = -1000000
	_gaps = SimRng.new(SimRng.deriveSeed(int(touch_x * 4.0), "vfx.skid.gap"))
	next_s = _gap(family(look), 1.0)
	if family(look) == "soil":      # soil's steps are long; the first still comes near the touch
		next_s = minf(next_s, 4.0 * BH)


## The next gap: uneven about the usual one.
func _gap(ground: String, u: float) -> float:
	var c: Dictionary = cfg()
	return maxf(step_len(ground, u) * _gaps.range_(float(c["gap_min"]), float(c["gap_max"])), BH)


## The steps the body has passed by this tick. d: distance slid so far (fighter.slideD), dir: +1 or -1 along the line, look: the ground's
## class under the body now. A step that falls inside the minimum time waits for its first allowed tick.
func advance(d: float, dir: float, speed: float, tick: int, look: String) -> Array:
	var out: Array = []
	var c: Dictionary = cfg()
	var u: float = speed / maxf(float(c["full_speed"]), 1.0)
	var ground: String = family(look)
	while d >= next_s and made < int(c["max_steps"]) and tick - last_tick >= int(c["min_gap_ticks"]):
		var st := Step.new()
		st.k = k
		st.s = next_s
		st.x = SimWrap.wrap(x0 + dir * next_s)
		st.u = clampf(u, 0.0, 1.5)
		st.tick = tick
		st.ground = ground
		st.stands = stands_for(look, tier)
		out.append(st)
		last_tick = tick
		made += 1
		k += 1
		next_s += _gap(ground, u)
	return out
