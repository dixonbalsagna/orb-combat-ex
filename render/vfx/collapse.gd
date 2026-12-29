class_name VfxCollapse
extends RefCounted
## A building's fall that reads as one (Orb's playtest of 19 December: a tower sank in half a second and read as culled): the debris and dust of a collapse. The fall itself is Rendering's to draw;
## this lays facade chunks breaking off each tier as it breaks, and dust rolling out at the base as the tiers land, on the same schedule (`plan`). Nothing fades and nothing dissolves: a chunk flies, lands,
## lies a moment and is gone in one step; a dust puff is a solid cel disc that grows, rolls out and shrinks to nothing. Presentation only: it reads the sim's `building_fall` event and writes nothing.
## Behind the hub's `collapse_on` (off: nothing here runs and the old skirt of dust draws). Numbers: data/vfx/collapse.json.

## The gravity of the fall, world units a second each second: the schedule's tiers and the chunks drop by it (a named constant here because Rendering's fall reads the same plan; their ROOF_FALL_G is 1000 too).
const G: float = 1000.0

const DEFAULTS: Dictionary = {
	"plan": {"dur_min": 1.5, "dur_max": 2.0, "dur_h0": 600.0, "dur_h1": 3000.0, "tier_h": 700.0, "tiers_min": 2, "tiers_max": 6, "break_share": 0.55, "lean_top": 0.2, "lean_base": 0.06, "hit_first": false, "hit_wait_s": 0.12, "hit_push": 420.0},
	"cap": {"falls": 8, "chunks": 360, "dust": 150},
	"wall_pieces": {"on": false, "face_k": 0.75, "piece_k": 0.84, "min_lum": 0.08, "slab_lit": 0.91, "slab_shade": 0.45, "slab_edge": 0.22},
	"chunk": {"per_tier": 7, "size_min": 26.0, "size_max": 74.0, "side_speed": 260.0, "up_speed": 180.0, "spin": 7.0, "rest_s": 1.4, "dark": 0.35},
	"dust": {"per_tier": 9, "r_min": 22.0, "r_max": 66.0, "flat": 0.62, "grow_s": 0.45, "hold_s": 0.35, "shrink_s": 0.7, "speed": 520.0, "drag": 0.93, "front_r_max": 46.0, "front_z": -20.0},
	"meet": {"enabled": true, "count_base": 0.4, "count_max": 1.2, "chain_k": 0.65, "chain_floor": 0.3, "embed_k": 2.0, "ratio_min": 0.7, "ratio_max": 2.4, "tier_step": 1.4, "size_step": 1.1, "plates_min": 3.0, "plates_max": 8.0, "house_k": 0.4, "low_k": 0.7, "tall_k": 1.0, "plate_len_min": 60.0, "plate_len_max": 105.0, "plate_thin": 0.14, "slab_thin": 0.4, "heap_r_w": 0.75, "z_clear": 60.0, "chain_s": 1.5, "gap_s": 0.17, "gap_reduced_s": 0.33, "let_go_s": 0.25, "slide_dust_s": 0.15, "crown_every": 0.2, "glance_k": 0.06, "hit_plate_k": 1.5, "hit_fly_k": 1.7, "graze_speed": 900.0},
	"into_hole": {"on": false, "falls": 32, "ceiling": 540, "dust_min": 40, "hole_min": 75.0, "break_s": 0.15, "reach": 6000.0},
}

class Fall:
	var bi: int = -1
	var x: float = 0.0            # the building's place (wrapped x), its front face depth, the ground under it
	var z: float = 0.0
	var g: float = 0.0
	var w: float = 300.0
	var h: float = 800.0
	var k: float = 1.0            # a struck fall: the share of h it was still standing at (VfxHub._struck_fall); its chunks break off that
	var t0: float = 0.0           # the sim time the fall starts
	var plan: Dictionary = {}
	var broke: int = 0            # tiers that have broken, and landed
	var landed: int = 0
	var cols: Array = []          # facade tones for the chunks: the wall, the dark
	var biome: String = "plains"
	var live: bool = false        # into_hole: its pieces and dust read the ground under them as they arrive

class Chunk:
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0
	var vx: float = 0.0
	var vy: float = 0.0
	var rot: float = 0.0
	var spin: float = 0.0
	var sx: float = 40.0
	var sy: float = 24.0
	var col: Color = Color.GRAY
	var floor_y: float = 0.0      # where it comes to rest
	var rest: float = 0.0         # seconds lain there
	var lying: bool = false
	var live: bool = false        # into_hole: rests on the ground under it, whatever that is when it gets there (floor_y is not read)
	var bi: int = -1              # the building it broke off

class Puff:
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0
	var vx: float = 0.0
	var age: float = 0.0
	var r_max: float = 90.0
	var lift: float = 0.0         # the bank's second tone stands a little higher
	var biome: String = "plains"
	var live: bool = false        # into_hole: follows the ground as it rolls

var falls: Array = []
var chunks: Array = []
var dust: Array = []
var made: Dictionary = {}          # counters, for the tests
var _rng: SimRng

static var _data: Dictionary = {}
static var _loaded: bool = false


static func warm() -> void:
	if _loaded:
		return
	_loaded = true
	var path := "res://data/vfx/collapse.json"
	if FileAccess.file_exists(path):
		var v = JSON.parse_string(FileAccess.get_file_as_string(path))
		if v is Dictionary:
			_data = v


## The word for trying it (`--collapse=1` or `?collapse=1`; `=0` off), only where the game honours its bypass words (UiHud.bypass_allowed). "" when there is no word. Rendering's switch is the real one.
static func word() -> String:
	if not UiHud.bypass_allowed():
		return ""
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('collapse') || ''", true))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--collapse="):
			return a.substr(11)
	return ""


## Pieces off a house in its wall's tone (data/vfx/collapse.json wall_pieces; off in the data on main).
static func wall_pieces_on() -> bool:
	return p("wall_pieces", "on") > 0.5


static func p(group: String, key: String) -> float:
	warm()
	var g = _data.get(group)
	if g is Dictionary and g.has(key):
		return float(g[key])
	return float(DEFAULTS[group][key])


## The fall's schedule, a pure function of the building's height and width, its ripple delay and which side is away from the blast (+1 or -1). Times are seconds after the fall starts
## (the tick's sim time plus the event's delay); heights are above the base. Tiers are listed top first: each breaks, drops under gravity onto the heap and lands, and tips toward `lean_dir`.
## This is the one both the building's own fall and these effects read (docs/vfx/collapse.md).
## `drop`: how far the ground under the building now lies below the floor it stood on (hole_under), `way`: the side it lies deeper (+1, -1, 0). With a drop of into_hole.hole_min or more the tiers break
## into_hole.break_s apart (never later than usual), fall on past the floor line to the bottom, the fall lasts until the last one gets there, and it leans toward the hole. Left out, the plan is as it was.
static func plan(h: float, w: float, delay: float, away: float, drop: float = 0.0, way: float = 0.0) -> Dictionary:
	var k: float = clampf((h - p("plan", "dur_h0")) / maxf(p("plan", "dur_h1") - p("plan", "dur_h0"), 1.0), 0.0, 1.0)
	var dur: float = lerpf(p("plan", "dur_min"), p("plan", "dur_max"), k)
	var n: int = clampi(int(round(h / p("plan", "tier_h"))) + 1, int(p("plan", "tiers_min")), int(p("plan", "tiers_max")))
	var tiers: Array = []
	var th: float = h / float(n)
	var holed: bool = drop >= p("into_hole", "hole_min")
	var last: float = 0.0
	for i in range(n):
		var y1: float = h - th * float(i)
		var y0: float = y1 - th
		var br: float = p("plan", "break_share") * dur * float(i) / float(n)
		var land: float = minf(br + sqrt(2.0 * maxf(y0 + 0.5 * th, th * 0.5) / G), dur - 0.1)
		if holed:
			br = minf(br, p("into_hole", "break_s") * float(i))
			land = br + sqrt(2.0 * maxf(y0 + 0.5 * th + drop, th * 0.5) / G)
		land = maxf(land, br + 0.1)
		last = maxf(last, land)
		tiers.append({"y0": y0, "y1": y1, "brk": br, "land": land, "lean": lerpf(p("plan", "lean_top"), p("plan", "lean_base"), float(i) / float(maxi(n - 1, 1)))})
	var lean: float = 1.0 if away >= 0.0 else -1.0
	if holed:
		dur = maxf(dur, last + 0.1)
		if way != 0.0:
			lean = way
	return {"dur": dur, "lean_dir": lean, "delay": delay, "w": w, "h": h, "tiers": tiers, "drop": drop if holed else 0.0}


## The data's switch for a fall that knows the ground under it (docs/vfx/fall-into-hole.md). Off, everything here is as it was.
static func into_hole_on() -> bool:
	return p("into_hole", "on") > 0.5


## The floor line a falling building stood on: `floorY` from its fall event or from the building (World's: the height before the blow dug anything), else the floor line as it is now, which has followed the dig.
static func floor_of(S: SimState, e, b) -> float:
	for src in [e, b]:
		var v = src.get("floorY") if src != null else null
		if v != null and not is_nan(float(v)):
			return float(v)
	return WorldStructures.baseY(S, b)


## x: how far the ground under a building at (bx, bz), w wide, lies below floor_y (the mean of its two sides and middle; never under 0). y: the side that is deeper (+1 or -1; 0: level).
static func hole_under(S: SimState, bx: float, bz: float, w: float, floor_y: float) -> Vector2:
	var left: float = WorldTerrain.groundY(S, SimWrap.wrap(bx - 0.5 * w), bz)
	var mid: float = WorldTerrain.groundY(S, bx, bz)
	var right: float = WorldTerrain.groundY(S, SimWrap.wrap(bx + 0.5 * w), bz)
	var way: float = 0.0
	if absf(left - right) > 1.0:
		way = -1.0 if left < right else 1.0
	return Vector2(maxf(0.0, floor_y - (left + mid + right) / 3.0), way)


## The ripple's delay, none for a building whose ground is gone: it does not hang over the hole.
static func wait_of(delay: float, drop: float) -> float:
	return 0.0 if drop >= p("into_hole", "hole_min") else delay


func reset(seed: int) -> void:
	falls.clear()
	chunks.clear()
	dust.clear()
	made = {}
	_rng = SimRng.new(SimRng.deriveSeed(seed, "vfx.collapse"))
	warm()


## The one switch: a building a body meets and brings down falls in tiers, broken at the hit first. Off, it goes in one frame as it did (the sim sends such a fall as "burst", which has no tiers of its own).
static func hit_first() -> bool:
	return p("plan", "hit_first") > 0.5


## The fall of a building a body has just gone through (Orb's playtest of copy 779a173d: only a puff of glass showed; the top came down first, too late to see). With `plan.hit_first` on: everything from the tier
## at the hit up comes off at once and is shoved the way the body went (`push`, units a second), the tiers below follow after `hit_wait_s` at the usual pace. hit_h: the hit's height over the building's base.
## way: +1 or -1 along the line, 0 when the body did not go along it (no shove, the lean as it was). Off, the plan given is the plan returned. Rendering's fall reads the same plan.
static func struck(plan_in: Dictionary, hit_h: float, way: float) -> Dictionary:
	var tiers: Array = plan_in.get("tiers", [])
	var n: int = tiers.size()
	if not hit_first() or n == 0:
		return plan_in
	var h: float = float(plan_in["h"])
	var dur: float = float(plan_in["dur"])
	var th: float = h / float(n)
	var hi: int = clampi(int(floor((h - clampf(hit_h, 0.0, maxf(h - 1.0, 0.0))) / th)), 0, n - 1)   # tiers run from the top: 0 is the top one
	var out: Array = []
	var drop: float = float(plan_in.get("drop", 0.0))
	var last: float = 0.0
	for i in range(n):
		var t: Dictionary = (tiers[i] as Dictionary).duplicate()
		var br: float = 0.0 if i <= hi else p("plan", "hit_wait_s") + p("plan", "break_share") * dur * float(i - hi - 1) / float(n)
		var fall: float = sqrt(2.0 * maxf(float(t["y0"]) + 0.5 * th + drop, th * 0.5) / G)
		t["brk"] = br
		t["land"] = maxf(br + fall if drop > 0.0 else minf(br + fall, dur - 0.1), br + 0.1)
		last = maxf(last, float(t["land"]))
		t["push"] = way * p("plan", "hit_push") * (0.5 + 0.5 * float(i + 1) / float(hi + 1)) if i <= hi else 0.0   # the tier struck goes hardest
		out.append(t)
	var q: Dictionary = plan_in.duplicate()
	q["tiers"] = out
	if drop > 0.0:
		q["dur"] = maxf(dur, last + 0.1)
	if way != 0.0:
		q["lean_dir"] = way
	return q


## Which way a meeting's body went along the line, from its `building_hit`: into an end face the face says it (from the hit toward the building's middle, bx); through a front or back face, 0.
static func way_of(hit, bx: float) -> float:
	if String(hit.side) != "end":
		return 0.0
	return 1.0 if SimWrap.sdx(float(hit.x), bx) >= 0.0 else -1.0


## A building_fall (implode). `z` is its front face, `ground` the ground under it (with into_hole on: the floor line it stood on), `cols` two tones of its wall. `drop`, `way`: the hole under it (hole_under).
func add(S: SimState, bi: int, x: float, z: float, ground: float, w: float, h: float, delay: float, cx: float, cols: Array, drop: float = 0.0, way: float = 0.0) -> void:
	var live: bool = into_hole_on()
	while falls.size() >= int(p("into_hole" if live else "cap", "falls")):      # the oldest gives way
		falls.remove_at(0)
		made["given_way"] = int(made.get("given_way", 0)) + 1
	var f := Fall.new()
	f.bi = bi
	f.x = x
	f.z = z
	f.g = ground
	f.w = w
	f.h = h
	f.live = live
	f.t0 = S.T + (wait_of(delay, drop) if live else delay)
	f.plan = plan(h, w, delay, SimWrap.sdx(cx, x), drop, way)
	f.cols = cols
	f.biome = VfxPalette.biome_key(x)
	falls.append(f)
	made["falls"] = int(made.get("falls", 0)) + 1


## One unfrozen tick. `q` scales the counts (quality, and half with reduced motion).
func step(S: SimState, dt: float, q: float = 1.0) -> void:
	var i: int = 0
	while i < falls.size():
		var f: Fall = falls[i]
		var t: float = S.T - f.t0
		var tiers: Array = f.plan["tiers"]
		while f.broke < tiers.size() and t >= float(tiers[f.broke]["brk"]):
			_break(f, tiers[f.broke], q)
			f.broke += 1
		while f.landed < tiers.size() and t >= float(tiers[f.landed]["land"]):
			_land(S, f, tiers[f.landed], f.landed, q)
			f.landed += 1
		if t > float(f.plan["dur"]) and f.landed >= tiers.size():
			falls.remove_at(i)
		else:
			i += 1
	_move_chunks(S, dt)
	_move_dust(S, dt)


## into_hole's ceiling on what a blast puts up, in pieces and puffs together (each is two quads).
static func _room() -> int:
	return int(p("into_hole", "ceiling")) / 2


## Past the ceiling the dust goes first: the oldest puffs, which are the ones shrinking, down to what the pieces leave (never under into_hole.dust_min).
func _shed_dust() -> void:
	var most: int = maxi(_room() - chunks.size(), int(p("into_hole", "dust_min")))
	while dust.size() > most:
		dust.remove_at(0)
		made["shed_dust"] = int(made.get("shed_dust", 0)) + 1


## Pieces a tier throws when every fall standing now is to have its share of the ceiling.
func _share() -> int:
	var tiers_all: int = 0
	for f: Fall in falls:
		tiers_all += (f.plan["tiers"] as Array).size()
	return maxi(1, (_room() - int(p("into_hole", "dust_min"))) / maxi(tiers_all, 1))


## Chunks break off a tier: across its width, out to the sides and to the side it leans to, spinning.
func _break(f: Fall, tier: Dictionary, q: float) -> void:
	var n: int = int(round(p("chunk", "per_tier") * q))
	var dir: float = float(f.plan["lean_dir"])
	var y0: float = float(tier["y0"])
	var y1: float = float(tier["y1"])
	var made_now: Array = []
	for k in range(n):
		var c := Chunk.new()
		var u: float = _rng.range_(-0.5, 0.5)
		c.x = SimWrap.wrap(f.x + u * f.w)
		c.y = f.g + lerpf(y0, y1, _rng.next()) * f.k
		c.z = f.z + _rng.range_(-10.0, 6.0)
		c.vx = (signf(u) if absf(u) > 0.1 else dir) * _rng.range_(0.25, 1.0) * p("chunk", "side_speed") + dir * _rng.range_(0.2, 0.7) * p("chunk", "side_speed")
		c.vy = _rng.range_(-0.3, 1.0) * p("chunk", "up_speed")
		c.rot = _rng.range_(0.0, TAU)
		c.spin = _rng.range_(-1.0, 1.0) * p("chunk", "spin")
		c.sx = _rng.range_(p("chunk", "size_min"), p("chunk", "size_max"))
		c.sy = c.sx * _rng.range_(0.45, 0.8)
		var cols: Array = f.cols
		c.col = cols[0] if _rng.next() < 0.7 else cols[1]
		c.bi = f.bi
		c.live = f.live
		if not f.live:
			c.floor_y = f.g + _rng.range_(0.0, minf(f.h * 0.08, 90.0))
		made_now.append(c)
	var most: int = int(p("cap", "chunks"))
	if f.live:
		most = mini(most, _room() - int(p("into_hole", "dust_min")))
		var share: int = _share()
		if made_now.size() > share:      # the smallest pieces are the ones not thrown
			made_now.sort_custom(func(a, b): return a.sx * a.sy > b.sx * b.sy)
			made["shed_chunks"] = int(made.get("shed_chunks", 0)) + made_now.size() - share
			made_now.resize(share)
	for c: Chunk in made_now:
		while chunks.size() >= most:
			chunks.remove_at(0)
		chunks.append(c)
	if f.live:
		_shed_dust()
	made["chunks"] = int(made.get("chunks", 0)) + made_now.size()


## Dust rolls out at the base as a tier lands: solid puffs both ways along the ground, more with a higher tier and more to the side it leans to.
func _land(S: SimState, f: Fall, tier: Dictionary, index: int, q: float) -> void:
	var tiers: int = (f.plan["tiers"] as Array).size()
	var n: int = int(round(p("dust", "per_tier") * q * (1.0 + 0.5 * float(tiers - 1 - index) / float(maxi(tiers - 1, 1)))))
	var dir: float = float(f.plan["lean_dir"])
	var front: bool = f.z > p("dust", "front_z")          # a building in front of the fighters' line: keep its dust small, so it covers no one
	for k in range(n):
		var d := Puff.new()
		var side: float = dir if k % 3 != 2 else -dir
		d.x = SimWrap.wrap(f.x + side * _rng.range_(0.3, 0.6) * f.w)
		d.z = f.z + _rng.range_(2.0, 14.0)
		d.live = f.live
		d.y = WorldTerrain.groundY(S, d.x, d.z) if f.live else f.g      # up from where the pieces arrive
		d.vx = side * _rng.range_(0.35, 1.0) * p("dust", "speed")
		d.r_max = _rng.range_(p("dust", "r_min"), p("dust", "r_max")) * clampf(0.7 + f.h / 2400.0, 0.7, 1.6)
		if front:
			d.r_max = minf(d.r_max, p("dust", "front_r_max"))
		d.lift = _rng.range_(0.0, 0.5)
		d.biome = f.biome
		while dust.size() >= int(p("cap", "dust")):
			dust.remove_at(0)
		dust.append(d)
	if f.live:
		_shed_dust()
	made["dust"] = int(made.get("dust", 0)) + n


## Where a live piece rests: on the ground at its own spot, as that ground is now.
static func rest_y(S: SimState, c: Chunk) -> float:
	return WorldTerrain.groundY(S, c.x, c.z) + c.sy * 0.4


func _move_chunks(S: SimState, dt: float) -> void:
	var g: float = G
	var rest_s: float = p("chunk", "rest_s")
	var i: int = 0
	while i < chunks.size():
		var c: Chunk = chunks[i]
		if c.lying:
			c.rest += dt
			if c.rest >= rest_s:
				chunks.remove_at(i)
				continue
			if c.live:
				c.y = rest_y(S, c)      # dug again under it, it goes down with the ground
		else:
			c.vy -= g * dt
			c.x = SimWrap.wrap(c.x + c.vx * dt)
			c.y += c.vy * dt
			c.rot += c.spin * dt
			var down: bool = false
			var at: float = c.floor_y
			if c.live:
				at = rest_y(S, c)
				down = c.y <= at and (c.vy < 0.0 or c.y < at - c.sy * 0.4)      # falling onto it, or flown into a crater's wall
			else:
				down = c.y <= at and c.vy < 0.0
			if down:
				c.y = at
				c.lying = true
				c.rot = 0.0 if absf(cos(c.rot)) > 0.5 else PI * 0.5 * 0.15    # lies flat, or nearly
		i += 1


func _move_dust(S: SimState, dt: float) -> void:
	var life: float = p("dust", "grow_s") + p("dust", "hold_s") + p("dust", "shrink_s")
	var drag: float = pow(p("dust", "drag"), dt * 60.0)
	var i: int = 0
	while i < dust.size():
		var d: Puff = dust[i]
		d.age += dt
		if d.age >= life:
			dust.remove_at(i)
			continue
		d.vx *= drag
		d.x = SimWrap.wrap(d.x + d.vx * dt)
		if d.live:
			d.y = WorldTerrain.groundY(S, d.x, d.z)
		i += 1


## A puff's radius at its age: out from a third as it grows, held, then shrunk to nothing (never faded).
static func radius(d: Puff) -> float:
	var grow: float = p("dust", "grow_s")
	var hold: float = p("dust", "hold_s")
	var shrink: float = p("dust", "shrink_s")
	if d.age < grow:
		var u: float = d.age / grow
		return d.r_max * (0.3 + 0.7 * (1.0 - (1.0 - u) * (1.0 - u)))
	if d.age < grow + hold:
		return d.r_max
	var v: float = clampf((d.age - grow - hold) / maxf(shrink, 0.01), 0.0, 1.0)
	return d.r_max * (1.0 - v * v)
