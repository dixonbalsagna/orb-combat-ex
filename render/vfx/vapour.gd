class_name VfxVapour
extends RefCounted
## Dust behind a skidding body, and steam where a hot body or a beam meets ice, snow or water (Orb, 22 December: "a way to cheaply
## draw debris, dust clouds, steam when appropriate"). Two fixed pools of flat puffs, one draw call for both (vapour_view.gd).
## A puff stays where it was made, drifts a little and thins there: its lobes shrink apart at different times. Presentation only:
## reads the sim and never writes it. Its own seeded draws (data/vfx/vapour.json; each half has its own switch, both off).

const PATH := "res://data/vfx/vapour.json"
const DEFAULTS: Dictionary = {
	"cold": {"ice": ["ice_sheet", "sea_ice"], "snow": ["tundra"]},
	"dust": {"enabled": false, "cap": 96, "min_speed": 250, "step_bh": 0.6, "per_tick": 3, "size_bh": [1.4, 1.7, 2.0, 2.3], "slow_size": 0.55,
		"life_s": [1.3, 2.0], "grow_s": 0.22, "back_bh": [0.6, 1.2], "depth_bh": [0.2, 0.7], "front_share": 0.18, "follow": 0.07,
		"rise": [8, 40], "drag": 3.0, "soil_dry": 0.55, "lift": 0.22, "lift_calm": 0.1, "tone": 0.07, "tone_calm": 0.045, "alpha": 0.86},
	"steam": {"enabled": false, "cap": 48, "per_tick": 4, "slide_per_s": 14, "slide_size_bh": [0.45, 0.65], "burst": [5, 6, 8, 10],
		"burst_size_bh": [0.6, 1.0], "beam_size_bh": [0.5, 0.85], "beam_gap_ticks": 3, "charge_per_s": 7, "life_s": [0.9, 1.5], "grow_s": 0.3,
		"rise": [70, 150], "drag": 1.2, "sway_bh": 0.14, "ground": [0.85, 0.92, 0.97], "lift": 0.28, "lift_calm": 0.12, "lum_max": 0.84, "lum_water": 0.77,
		"tone": 0.08, "tone_calm": 0.045, "alpha": 0.9, "alpha_calm": 0.82},
}
const DUST := 0
const STEAM := 1


class Puff:
	var kind: int = 0
	var age: float = 0.0
	var life: float = 1.0
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0
	var vx: float = 0.0
	var vy: float = 0.0
	var size: float = 0.0           # full grown, units across
	var col: Color = Color.WHITE    # the lit tone, its alpha the puff's
	var shade: float = 0.85         # the shaded tone, as a share of the lit one
	var seed: float = 0.0


class Pool:
	var bits: Array = []
	var next: int = 0
	var cap: int = 0

	func add(p: Puff) -> void:      # full: the oldest goes
		if bits.size() < cap:
			bits.append(p)
		else:
			bits[next] = p
			next = (next + 1) % cap

	## Oldest first, so a newer puff is drawn over an older one.
	func ordered() -> Array:
		if next == 0:
			return bits
		return bits.slice(next) + bits.slice(0, next)


static var _cfg: Dictionary = {}

var dust := Pool.new()
var steam := Pool.new()
var made: Array = [0, 0]             # dust and steam puffs made (the tests)
var calm: bool = true                # Reduce flashing: tones near the ground's own brightness
var still: bool = false              # Reduced motion: fewer, and no sway
var share: float = 1.0               # the quality's share of the puffs
var tick: int = 0
var field = null                     # the planet's ground (set by the view), for a puff's biome
var look_over: String = ""           # the tests: a ground kind
var pin := VfxPin.new()
var _rng := SimRng.new(1)
var _v0: PackedFloat64Array = [0.0, 0.0, 0.0, 0.0]        # a slide's top speed, by slot
var _acc: PackedFloat64Array = [0.0, 0.0, 0.0, 0.0]       # dust owed
var _hot: PackedFloat64Array = [0.0, 0.0, 0.0, 0.0]       # steam owed
var _beam_tick: int = -100
var _left: int = 0                                        # steam puffs still allowed this tick


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = DEFAULTS.duplicate(true)
		var j = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		if j is Dictionary:
			for k in j:
				if _cfg.has(k) and j[k] is Dictionary:
					_cfg[k].merge(j[k], true)
	return _cfg


static func dust_on() -> bool:
	return bool(cfg()["dust"]["enabled"])


static func steam_on() -> bool:
	return bool(cfg()["steam"]["enabled"])


static func on() -> bool:
	return dust_on() or steam_on()


func reset(seed: int) -> void:
	dust = Pool.new()
	steam = Pool.new()
	dust.cap = int(cfg()["dust"]["cap"])
	steam.cap = int(cfg()["steam"]["cap"])
	made = [0, 0]
	tick = 0
	_rng = SimRng.new(SimRng.deriveSeed(seed + 40961, "vfx.vapour"))
	_v0 = [0.0, 0.0, 0.0, 0.0]
	_acc = [0.0, 0.0, 0.0, 0.0]
	_hot = [0.0, 0.0, 0.0, 0.0]
	_beam_tick = -100
	pin = VfxPin.new()


func count() -> int:
	return dust.bits.size() + steam.bits.size()


## The line has turned: put every puff back where it is on the planet.
func keep(S: SimState) -> void:
	if not pin.due(S):
		return
	for pool in [dust, steam]:
		for p: Puff in pool.bits:
			var a: PackedFloat64Array = pin.move(p.x, p.z)
			p.x = a[0]
			p.z = a[1]


## One tick. dt is the time the puffs live through (a tenth of a step in hit-stop); nothing new is made while frozen.
func step(S: SimState, events: Array, dt: float, frozen: bool, debris = null) -> void:
	keep(S)
	_age(dt)
	if frozen:
		return
	tick += 1
	_left = int(cfg()["steam"]["per_tick"])
	for i in range(mini(4, S.fighters.size())):
		_fighter(S, S.fighters[i], i, dt, debris)
	if steam_on():
		for e in events:
			_event(S, e, debris)


func _age(dt: float) -> void:
	for pool in [dust, steam]:
		var drag: float = float(cfg()["dust" if pool == dust else "steam"]["drag"])
		var k: float = maxf(1.0 - drag * dt, 0.0)
		for p: Puff in pool.bits:
			p.age += dt
			if p.age >= p.life:
				continue
			p.x = SimWrap.wrap(p.x + p.vx * dt)
			p.y += p.vy * dt
			p.vx *= k
			if p.kind == DUST:
				p.vy *= k


func _fighter(S: SimState, f, i: int, dt: float, debris) -> void:
	var speed: float = absf(f.vx)
	var bh: float = VfxSkidSteps.BH
	var sliding: bool = f.slide > 0.0 and speed >= float(cfg()["dust"]["min_speed"]) and f.y - WorldTerrain.groundY(S, f.x, f.z) < 1.5 * bh
	var charging: bool = f.state == "charging"
	if not sliding:
		_v0[i] = 0.0
		_acc[i] = 0.0
		if not charging:
			_hot[i] = 0.0
			return
	var g: Array = ground(S, f.x, f.z)
	var tier: int = _tier(f)
	if sliding:
		_v0[i] = maxf(_v0[i], speed)
		var u: float = clampf(speed / _v0[i], 0.0, 1.0)
		var dir: float = signf(f.vx)
		if dust_on() and g[0] != "water":
			var c: Dictionary = cfg()["dust"]
			_acc[i] += speed * dt / (float(c["step_bh"]) * bh) * share * (0.6 if still else 1.0)
			var n: int = 0
			while _acc[i] >= 1.0 and n < int(c["per_tick"]):
				_acc[i] -= 1.0
				n += 1
				_dust(S, f, g, tier, u, dir, debris)
			_acc[i] = minf(_acc[i], 1.0)
		if steam_on() and (g[0] == "ice" or g[0] == "snow"):
			var s: Dictionary = cfg()["steam"]
			_hot[i] += float(s["slide_per_s"]) * lerpf(0.5, 1.0, u) * dt * share
			while _hot[i] >= 1.0:
				_hot[i] -= 1.0
				var x: float = SimWrap.wrap(f.x - dir * bh * _r(0.1, 0.9))
				_steam(S, g, x, WorldTerrain.groundY(S, x, f.z), f.z + bh * _r(-0.45, 0.2), _pair(s["slide_size_bh"]) * bh, dir * speed * 0.03, debris)
	elif charging and steam_on() and g[0] != "soil" and g[0] != "sand" and g[0] != "rock" and g[0] != "chip":
		var s2: Dictionary = cfg()["steam"]
		if f.y - WorldTerrain.groundY(S, f.x, f.z) < 1.5 * bh:
			_hot[i] += float(s2["charge_per_s"]) * dt * share
			while _hot[i] >= 1.0:
				_hot[i] -= 1.0
				var x2: float = SimWrap.wrap(f.x + bh * _r(-0.8, 0.8))
				_steam(S, g, x2, _floor(S, g, x2, f.z), f.z + bh * _r(-0.5, -0.1), _pair(s2["slide_size_bh"]) * bh, 0.0, debris)


func _event(S: SimState, e, debris) -> void:
	var s: Dictionary = cfg()["steam"]
	var bh: float = VfxSkidSteps.BH
	match String(e.type):
		"splash", "skim":
			if e.type == "splash" and int(e.n) < 10:
				return
			var f = _near(S, float(e.x), 6.0 * bh)
			if f == null:
				return
			var x: float = float(e.x)
			_burst(S, ["water", RenderBiomeLook.id_of("ocean")], x, float(e.y), float(_field(e, "z", f.z)), _tier(f), debris)
		"land", "bounce", "crater":
			var cx: float = float(e.x)
			var cz: float = float(_field(e, "z", 0.0))
			var g: Array = ground(S, cx, cz)
			if g[0] != "ice" and g[0] != "snow":
				return
			var f2 = _near(S, cx, 8.0 * bh)
			_burst(S, g, cx, WorldTerrain.groundY(S, cx, cz), cz, _tier(f2) if f2 != null else 1, debris)
		"scorch", "beamSplash":
			if tick - _beam_tick < int(s["beam_gap_ticks"]):
				return
			var bx: float = float(e.x)
			var bz: float = float(_field(e, "z", 0.0))
			var g2: Array = ["water", RenderBiomeLook.id_of("ocean")] if e.type == "beamSplash" else ground(S, bx, bz)
			if g2[0] != "ice" and g2[0] != "snow" and g2[0] != "water":
				return
			_beam_tick = tick
			for k in range(2):
				var x3: float = SimWrap.wrap(bx + bh * _r(-0.6, 0.6))
				_steam(S, g2, x3, _floor(S, g2, x3, bz), bz + bh * _r(-0.3, 0.3), _pair(s["beam_size_bh"]) * bh, 0.0, debris)


## A body hits water, snow or ice: a ring of puffs round where it met, wider than tall.
func _burst(S: SimState, g: Array, x: float, y: float, z: float, tier: int, debris) -> void:
	var s: Dictionary = cfg()["steam"]
	var bh: float = VfxSkidSteps.BH
	var n: int = maxi(1, int(round(float(s["burst"][tier - 1]) * share * (0.6 if still else 1.0))))
	for k in range(n):
		var side: float = (float(k) + _r(0.2, 0.8)) / float(n) * 2.0 - 1.0
		var px: float = SimWrap.wrap(x + side * bh * 1.4)
		_steam(S, g, px, y, z + bh * _r(-0.6, 0.25), _pair(s["burst_size_bh"]) * bh, side * _r(60.0, 200.0), debris, true)


func _dust(S: SimState, f, g: Array, tier: int, u: float, dir: float, debris) -> void:
	var c: Dictionary = cfg()["dust"]
	var bh: float = VfxSkidSteps.BH
	var front: bool = _rng.next() < float(c["front_share"])
	var p := Puff.new()
	p.kind = DUST
	p.x = SimWrap.wrap(f.x - dir * bh * _pair(c["back_bh"]))
	p.size = bh * float(c["size_bh"][tier - 1]) * lerpf(float(c["slow_size"]), 1.0, u) * _r(0.8, 1.15) * (0.55 if front else 1.0)
	p.z = f.z + (bh * _r(0.2, 0.4) if front else -bh * _pair(c["depth_bh"]))
	p.y = WorldTerrain.groundY(S, p.x, p.z) + p.size * 0.3
	p.vx = dir * absf(f.vx) * float(c["follow"]) * _r(0.5, 1.2)
	p.vy = _pair(c["rise"])
	p.life = _pair(c["life_s"])
	p.seed = _rng.next()
	var tones: Array = dust_tones(g[0], int(g[1]), calm)
	p.col = tones[0]
	p.col.a = float(c["alpha"])
	p.shade = tones[1]
	_put(dust, p, debris)
	made[DUST] += 1


func _steam(S: SimState, g: Array, x: float, y: float, z: float, size: float, vx: float, debris, burst: bool = false) -> void:
	if _left <= 0 and not burst:
		return
	_left -= 1
	var c: Dictionary = cfg()["steam"]
	var p := Puff.new()
	p.kind = STEAM
	p.x = SimWrap.wrap(x)
	p.z = z
	p.size = size * _r(0.85, 1.15)
	p.y = y + p.size * 0.25
	p.vx = vx
	p.vy = _pair(c["rise"])
	p.life = _pair(c["life_s"])
	p.seed = _rng.next()
	var tones: Array = steam_tones(g[0], int(g[1]), calm)
	p.col = tones[0]
	p.col.a = float(c["alpha_calm" if calm else "alpha"])
	p.shade = tones[1]
	_put(steam, p, debris)
	made[STEAM] += 1


func _put(pool: Pool, p: Puff, debris) -> void:
	if debris != null:
		p.z = minf(debris.behind(p.x, p.y, p.z), debris.z_cap)     # never through a facade, nor the camera's side of a fighter in a crash
	pool.add(p)


## What the ground is at a point: [kind, the palette column]. Kinds: water, ice, snow, soil, sand, rock, chip.
func ground(S: SimState, x: float, z: float = 0.0) -> Array:
	var id: int = RenderBiomeLook.id_of(WorldBiomes.biomeAt(x))
	if field != null and field.field_world:
		id = int(field.palette_at(field.dir_at(x, z, S.frame)))
	if look_over != "":
		return [look_over, id]
	var gy: float = WorldTerrain.groundY(S, x, z)
	var wy: float = WorldWater.surfaceAt(S, x)
	if wy != WorldWater.DRY and wy > gy + 4.0:
		return ["water", RenderBiomeLook.id_of("ocean")]
	var name: String = RenderBiomeLook.name_of(id)
	var cold: Dictionary = cfg()["cold"]
	if name in cold["ice"]:
		return ["ice", id]
	if name in cold["snow"]:
		return ["snow", id]
	var cls: String = String(WorldContact.surfaceAt(S, x))
	if cls in ["paving", "rubble"] or name == "city" or name == "village":
		return ["chip", id]
	if cls == "sand" or name == "desert" or name == "beach":
		return ["sand", id]
	if cls in ["rock", "shingle", "crust"]:
		return ["rock", id]
	return ["soil", id]


## A colour at a brightness, its hue kept.
static func at_lum(c: Color, lum: float) -> Color:
	var l: float = c.get_luminance()
	if l > lum:
		var k: float = lum / maxf(l, 0.001)
		return Color(c.r * k, c.g * k, c.b * k, c.a)
	var up: float = minf(lum / maxf(l, 0.001), 1.0 / maxf(maxf(c.r, maxf(c.g, c.b)), 0.001))     # up as far as the hue holds, then toward white
	var b := Color(c.r * up, c.g * up, c.b * up, c.a)
	var w: float = (lum - b.get_luminance()) / maxf(1.0 - b.get_luminance(), 0.001)
	return b.lerp(Color(1.0, 1.0, 1.0, c.a), clampf(w, 0.0, 1.0))


## Dust's lit tone and its shaded one (a share of the lit): the ground's own earth, sand or stone, at the ground's brightness
## lifted a little so it shows against it. With Reduce flashing on the lift is small.
static func dust_tones(kind: String, id: int, calm_: bool) -> Array:
	var c: Dictionary = cfg()["dust"]
	var top: Color = VfxSkid.pal_of(id)["top"]
	var tones: Array = RenderCraterBands.tones_of(id)      # topsoil or paving, subsoil, rock A, rock B
	var base: Color
	match kind:
		"sand":
			base = tones[2] if RenderBiomeLook.name_of(id) == "desert" else top
		"rock":
			base = tones[2]
		"chip":
			base = (tones[2] as Color).lerp(tones[3], 0.5)
		"ice":
			base = Color(0.80, 0.87, 0.93)
		"snow":
			base = Color(0.88, 0.91, 0.95)
		_:      # dry earth off the subsoil: dust is paler and greyer than the clod it came from, never the grass's green
			base = (tones[1] as Color).lerp(Color(0.80, 0.72, 0.60), float(c["soil_dry"]))
	var lum: float = clampf(top.get_luminance() + float(c["lift_calm" if calm_ else "lift"]), 0.12, 0.84)
	var step_: float = float(c["tone_calm" if calm_ else "tone"])
	return [at_lum(base, lum + step_), (lum - step_) / (lum + step_)]


## Steam's two tones: pale blue-white, so much brighter than what it rises off and no more.
static func steam_tones(kind: String, id: int, calm_: bool) -> Array:
	var c: Dictionary = cfg()["steam"]
	var top: Color = VfxSkid.pal_of(id)["top"]
	var a: Array = c["ground"]
	var base: Color = Color(a[0], a[1], a[2]).lerp(top, 0.15)
	var lum: float = minf(top.get_luminance() + float(c["lift_calm" if calm_ else "lift"]), float(c["lum_max"]))
	if kind == "water":
		lum = maxf(lum, float(c["lum_water"]))      # over the sea it is seen against the sky: darker reads as smoke
	var step_: float = float(c["tone_calm" if calm_ else "tone"])
	return [at_lum(base, lum + step_), (lum - step_) / (lum + step_)]


func _floor(S: SimState, g: Array, x: float, z: float) -> float:
	if g[0] == "water":
		var wy: float = WorldWater.surfaceAt(S, x)
		if wy != WorldWater.DRY:
			return wy
	return WorldTerrain.groundY(S, x, z)


func _near(S: SimState, x: float, r: float):
	var best = null
	var d: float = r
	for f in S.fighters:
		var dd: float = absf(SimWrap.sdx(x, f.x))
		if dd <= d:
			d = dd
			best = f
	return best


static func _tier(f) -> int:
	return clampi(int(floor(float(f.launchTier) + 0.001)), 1, 4)


static func _field(e, k: String, d):
	var v = e.get(k)
	return d if v == null else v


func _r(a: float, b: float) -> float:
	return _rng.range_(a, b)


func _pair(a: Array) -> float:
	return _rng.range_(float(a[0]), float(a[1]))
