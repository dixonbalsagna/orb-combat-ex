class_name VfxBurst
extends RefCounted
## The burst where a beam struggle's point goes off (the cue `beam_end` with source `burst`; docs/vfx/struggle-burst.md). Three things in turn: a core in both
## beams' colours that grows from the knot, stands whole through the hit's freeze and then breaks: its puffs trail after the thrown bodies and are gone under half a
## second in; thrown earth or water by what is under it, then smoke that clears. It is behind the fighters in depth, has no ring of its own and lights nothing. Numbers: data/vfx/burst.json.
## Presentation only: it reads the fighters, the ground and the cues, draws no number but the pool's own cosmetic ones, and writes nothing of the sim.

const DEFAULTS: Dictionary = {
	"min_bh": 4.0, "tier_k": [1.0, 1.25, 1.6, 2.0], "max_bh": 24.0, "screen_h": 0.7, "start_k": 0.45,
	"grow_ticks": 8, "break_tick": 10, "gone_tick": 26, "mid_gone_tick": 14, "first_gone_tick": 18, "chip_gone_tick": 15, "lobes": 10, "chips": 10, "z_back": 60.0,
	"calm_body": 0.10, "calm_heart": 0.22, "heart": 0.5,
	"lose_cos": 0.8, "throw_tick": 4, "chunks": 18, "dust": 10, "spray": 28, "smoke_tick": 10, "smoke": 9, "air_k": 1.3, "drift": [0.3, 0.5], "drift_max": 1.5, "win_k": 0.75, "through_k": 1.0, "shed_r": 0.07, "clear_bh": 0.5, "ring_k": 1.6, "ring_s": 0.9, "ring_alpha": 0.55,
}

class Boom:
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0
	var R: float = 0.0            # the core's radius at its largest
	var ca := Color.WHITE         # the lane colour of the fighter at A's end, and of the one at D's
	var cb := Color.WHITE
	var dir: float = 1.0          # +1 when A is left of D
	var won: int = 0              # 0 even, 1 A won, -1 D won: the core is the winner's colour but for `lose_cos` on the loser's far side
	var age: int = 0              # ticks, the frozen ones of the hit counted too: the blast opens on the tick the beams end
	var salt: float = 0.0       # the pieces' own places, from the tick
	var calm: bool = false
	var ends := Vector2i(0, 1)    # the slots of the two (A, D)
	var loser: int = -1           # on a win: 0 when A lost, 1 when D did; -1 for a tie
	var from := [Vector2.ZERO, Vector2.ZERO]      # where each stood at the blast, from the point
	var at := [Vector2.ZERO, Vector2.ZERO]        # the middle of each body now, from the point
	var was := [Vector2.ZERO, Vector2.ZERO]       # and a tick ago

var booms: Array = []
var made: Dictionary = {}         # counters, for the tests
var at_tick: int = -1             # the tick the last one opened: the beams and the clash's air end on it (beam_view.gd, clash_view.gd)
var wave_on: bool = false         # the clash's wave is on (clash_wave.gd): its release is the burst's ring, and the burst draws none
var _pair := Vector2i(-1, -1)     # the struggle's two slots (A, D), from its start cue: the sim clears S.game.clash before the end's

static var _data: Dictionary = {}
static var _loaded: bool = false


static func warm() -> void:
	if _loaded:
		return
	_loaded = true
	var path := "res://data/vfx/burst.json"
	if FileAccess.file_exists(path):
		var v = JSON.parse_string(FileAccess.get_file_as_string(path))
		if v is Dictionary:
			_data = v


static func p(key: String):
	warm()
	var v = _data.get(key)
	return v if v != null else DEFAULTS[key]


static func pf(key: String) -> float:
	return float(p(key))


func reset() -> void:
	booms.clear()
	made = {}
	_pair = Vector2i(-1, -1)
	at_tick = -1


## Is this the cue of a struggle that went off?
static func is_burst(e) -> bool:
	return e.type == "cue" and String(e.kind) == "beam_end" and String(VfxHub._g(e, "source", "")) == "burst"


## This tick's cues. `ppu`: the closer view's pixels per unit at 768 high (0 unknown), which bounds the core's size on screen.
## It asks the flash register as one explosion; refused, it is drawn in its calm colours.
func on_events(S: SimState, events: Array, calm: bool, ppu: float, flashes: VfxFlashRegistry = null) -> void:
	for e in events:
		if e.type != "cue":
			continue
		if String(e.kind) == "beam_struggle" and String(e.text) == "start":
			_pair = Vector2i(int(e.actor), int(VfxHub._g(e, "target", -1)))
		elif is_burst(e):
			_begin(S, e, calm, ppu, flashes)


func _begin(S: SimState, e, calm: bool, ppu: float, flashes: VfxFlashRegistry) -> void:
	var n: int = S.fighters.size()
	var ia: int = _pair.x
	var id: int = _pair.y
	_pair = Vector2i(-1, -1)
	if ia < 0 or id < 0 or ia >= n or id >= n or ia == id:
		ia = 0
		id = 1
	if n < 2:
		return
	var A = S.fighters[ia]
	var D = S.fighters[id]
	var mid: float = clampf(float(VfxHub._g(e, "x", 0.5)), 0.0, 1.0)              # where it goes off
	var held: float = clampf(float(VfxHub._g(e, "amount", mid)), 0.0, 1.0)        # where the point stood as pushing closed: a break-through runs on from there, and leaves the shorter beam next to nothing
	var dx: float = SimWrap.sdx(A.x, D.x)
	var b := Boom.new()
	b.x = SimWrap.wrap(A.x + dx * mid)
	b.y = A.y + 38.0 + (D.y - A.y) * mid
	b.z = minf(A.z, D.z)      # the deeper fighter's depth: no disc of the blast in front of either
	# as wide as the shorter beam was long, never under `min_bh` body heights (more at a higher tier), never over `max_bh` or `screen_h` of the screen's height
	var short: float = Vector2(dx, D.y - A.y).length() * minf(held, 1.0 - held)
	var tiers: Array = p("tier_k")
	var tier: int = maxi(VfxReact.tier_of(A), VfxReact.tier_of(D))
	var win: bool = String(VfxHub._g(e, "text", "")) != "detonate" and int(VfxHub._g(e, "actor", -1)) >= 0 and int(VfxHub._g(e, "target", -1)) >= 0
	if win:
		b.loser = 1 if int(e.target) == id else 0
		# the point stands near the loser, so the shorter beam is short: a win is still at least `win_k` of the tie on this line
		short = maxf(short, pf("through_k" if String(e.text) == "overwhelmed" else "win_k") * 0.5 * Vector2(dx, D.y - A.y).length())
	b.ends = Vector2i(ia, id)
	for s in range(2):
		b.from[s] = _body(b, A if s == 0 else D)
		b.at[s] = b.from[s]
		b.was[s] = b.from[s]
	var floor_w: float = pf("min_bh") * float(tiers[clampi(tier - 1, 0, tiers.size() - 1)]) * VfxLook.BH
	var w: float = minf(maxf(short, floor_w), pf("max_bh") * VfxLook.BH)
	if ppu > 0.0:
		w = maxf(minf(w, pf("screen_h") * 768.0 / ppu), pf("min_bh") * VfxLook.BH)      # a tier's growth gives way to a close view: never a screenful
	b.R = w * 0.5
	b.ca = VfxPress.lane_of(S, ia)
	b.cb = VfxPress.lane_of(S, id)
	b.dir = 1.0 if dx >= 0.0 else -1.0
	if String(e.text) == "time" or String(e.text) == "overwhelmed":
		b.won = 1 if int(e.actor) == ia else (-1 if int(e.actor) == id else 0)
	at_tick = S.tick
	b.salt = fposmod(float(S.tick) * 0.6180339 + 0.31, 1.0)
	var granted: bool = true
	if flashes != null:
		granted = flashes.ask("explosion", VfxClashLook.mix_tint(b.ca, b.cb), S.tick, VfxFlashRegistry.disc_px(b.R, flashes.ppu_at(b.z)))
	b.calm = calm or not granted
	made["refused"] = int(made.get("refused", 0)) + (0 if granted else 1)
	booms.append(b)
	while booms.size() > 2:
		booms.pop_front()
	made["boom"] = int(made.get("boom", 0)) + 1


## The middle of a body, from the blast's point.
static func _body(b: Boom, f) -> Vector2:
	return Vector2(SimWrap.sdx(b.x, f.x), f.y + 0.5 * VfxLook.BH - b.y)


## Once a tick, frozen or not.
func step(S: SimState, debris: VfxDebris, quality: int, reduced: bool) -> void:
	var i: int = 0
	while i < booms.size():
		var b: Boom = booms[i]
		b.age += 1
		for s in range(2):
			var slot: int = b.ends.x if s == 0 else b.ends.y
			b.was[s] = b.at[s]
			if slot < S.fighters.size():
				b.at[s] = _body(b, S.fighters[slot])
		var q: float = VfxLook.QUALITY_SHARDS[clampi(quality, 0, 2)] * (0.5 if reduced else 1.0)
		if debris != null and b.age == int(p("throw_tick")):
			_throw(S, b, debris, q)
		if debris != null and b.age == int(p("smoke_tick")):
			_smoke(b, debris, q)
		if b.age > maxi(int(p("gone_tick")), int(p("smoke_tick"))):
			booms.remove_at(i)
		else:
			i += 1


## What is under the point: "air" when the ground is out of the core's reach, else "water" or "earth".
static func under(S: SimState, b: Boom) -> String:
	var wet: bool = WorldWater.surfaceAt(S, b.x) != WorldWater.DRY
	if b.y - floor_at(S, b.x) > b.R * pf("air_k"):
		return "air"
	return "water" if wet else "earth"


## The water's surface where there is water, else the ground.
static func floor_at(S: SimState, x: float) -> float:
	var s: float = WorldWater.surfaceAt(S, x)
	return s if s != WorldWater.DRY else WorldTerrain.groundY(S, x)


func _throw(S: SimState, b: Boom, debris: VfxDebris, q: float) -> void:
	var what: String = under(S, b)
	made[what] = int(made.get(what, 0)) + 1
	if what == "air":
		return
	var rd: SimRng = debris._rd
	var gy: float = floor_at(S, b.x)
	var z: float = b.z - pf("z_back")
	if not wave_on:
		var rc: Color = VfxClashLook.mix_tint(b.ca, b.cb)
		rc.a = pf("ring_alpha")
		debris.ring_tint(b.x, gy + 6.0, z - 20.0, b.R * 0.4, b.R * pf("ring_k"), pf("ring_s"), rc, 0.1)     # the one wave: flat on the ground, behind the fighters
		made["ring"] = int(made.get("ring", 0)) + 1
	var speed: float = 700.0 + 2.2 * b.R
	debris.z_shift = 0.0
	if what == "water":
		debris.z_shift = b.z      # the spray has no depth of its own
		for k in range(maxi(int(round(pf("spray") * q)), 6)):
			var off: float = rd.range_(-0.6, 0.6)
			debris.spray(b.x + off * b.R, gy + 4.0, off * rd.range_(0.5, 1.2) * speed, rd.range_(0.6, 1.5) * speed, rd.range_(40.0, 90.0), rd.range_(0.6, 1.1), gy)
		for k in range(maxi(int(round(pf("dust") * q)), 3)):
			var side: float = 1.0 if k % 2 == 0 else -1.0
			debris.foam(b.x + side * rd.range_(0.2, 1.0) * b.R, gy + 8.0, side * rd.range_(60.0, 220.0), rd.range_(20.0, 90.0), rd.range_(30.0, 60.0), rd.range_(0.8, 1.4))
		debris.z_shift = 0.0
		return
	var tones: Array = VfxEarth.tones_for_surface("soil", b.x)
	var biome: String = VfxPalette.biome_key(b.x)
	for k in range(maxi(int(round(pf("chunks") * q)), 4)):
		var off2: float = rd.range_(-0.6, 0.6)
		var side2: float = 1.0 if off2 >= 0.0 else -1.0
		debris.chunk(b.x + off2 * b.R, gy + 6.0, z, side2 * rd.range_(0.3, 1.0) * speed, rd.range_(0.6, 1.4) * speed, rd.range_(10.0, 22.0), rd.range_(0.9, 1.5), tones, 2, 10.0)
	for k in range(maxi(int(round(pf("dust") * q)), 3)):
		var side3: float = 1.0 if k % 2 == 0 else -1.0
		debris.dust_puff(biome, b.x + side3 * rd.range_(0.3, 1.0) * b.R, gy + rd.range_(4.0, 24.0), z - rd.range_(0.0, 20.0), side3 * rd.range_(80.0, 320.0), rd.range_(30.0, 140.0), 36.0, 96.0, rd.range_(0.9, 1.6), k % 3)


func _smoke(b: Boom, debris: VfxDebris, q: float) -> void:
	var rd: SimRng = debris._rd
	for k in range(maxi(int(round(pf("smoke") * q)), 3)):
		debris.smoke(b.x + rd.range_(-0.6, 0.6) * b.R, b.y + rd.range_(-0.35, 0.45) * b.R, b.z - pf("z_back") - 2.0, rd.range_(0.16, 0.30) * b.R, rd.range_(0.18, 0.26))      # gone by tick 26 after the blast
	made["smoke"] = int(made.get("smoke", 0)) + 1


## The colour of a piece on side `t` (-1 A's side to 1 D's): each beam's own when even; won, the winner's but for a cap on the loser's far side.
static func _side_col(b: Boom, t: float, ca: Color, cb: Color) -> Color:
	if b.won == 0:
		return cb if t > 0.0 else ca
	if b.won > 0:
		return cb if t > pf("lose_cos") else ca
	return ca if t < -pf("lose_cos") else cb


## The core as discs at this age, back to front: [x from the centre, y from the centre, radius, colour]. A function of age, salt and where the two bodies are, so
## every view draws the same. It grows from `start_k` of its size and stands whole until `break_tick`; then the middle goes (by `mid_gone_tick`) and each lobe
## shrinks to nothing on its own tick (`first_gone_tick` to `gone_tick`), sheds one small piece as it breaks, and trails after a body: on a tie each colour after
## its own fighter, on a win both after the loser, the winner's half as far. No disc stays behind a body's outline once it has broken. Calm (Reduce flashing or
## reduced motion): no shed pieces and half the drift.
static func discs(b: Boom, age: float) -> Array:
	var out: Array = []
	var gone: float = pf("gone_tick")
	if age >= gone:
		return out
	var brk: float = pf("break_tick")
	var first: float = pf("first_gone_tick")
	var g: float = clampf(age / maxf(pf("grow_ticks"), 1.0), 0.0, 1.0)
	var k: float = lerpf(pf("start_k"), 1.0, 1.0 - (1.0 - g) * (1.0 - g))
	var R: float = b.R * k
	var spread: float = smoothstep(brk, gone, age)
	var ca: Color = b.ca.darkened(pf("calm_body")) if b.calm else b.ca
	var cb: Color = b.cb.darkened(pf("calm_body")) if b.calm else b.cb
	var lift: float = pf("calm_heart") if b.calm else pf("heart")
	ca.a = 1.0
	cb.a = 1.0
	var t: float = clampf(age - float(b.age), 0.0, 1.0)
	var now := [(b.was[0] as Vector2).lerp(b.at[0], t), (b.was[1] as Vector2).lerp(b.at[1], t)]
	var went := [now[0] - (b.from[0] as Vector2), now[1] - (b.from[1] as Vector2)]
	var drift: Array = p("drift")
	var n: int = maxi(int(p("lobes")), 4)
	var lights: Array = []
	# the lobes: a ring of overlapping discs, each in the colour of the beam that came from its side
	for i in range(n):
		var h: float = fposmod(b.salt + float(i) * 0.6180339, 1.0)
		var h2: float = fposmod(b.salt * 7.0 + float(i) * 0.4142135, 1.0)
		var ang: float = TAU * (float(i) + 0.5 * h) / float(n)
		var u := Vector2(cos(ang), sin(ang))
		var side: int = 1 if u.x * b.dir > 0.0 else 0
		var col: Color = _side_col(b, u.x * b.dir, ca, cb)
		var breaks: float = brk + 3.0 * h2
		var ends: float = lerpf(first, gone, h)
		var trail: Vector2 = _trail(b, went, side, lerpf(float(drift[0]), float(drift[1]), h2))
		var c: Vector2 = u * R * (0.62 + 0.10 * h) * (1.0 + 0.45 * spread) + trail
		var left: float = 1.0 - smoothstep(breaks, ends, age)
		if left > 0.0:
			var r: float = R * (0.30 + 0.10 * h2) * left
			out.append([c.x, c.y, r, col])
			lights.append([c.x - u.x * R * 0.09, c.y - u.y * R * 0.09, r * 0.55, col.lightened(lift * 0.6)])
		# the small piece it sheds as it breaks
		if not b.calm and age > breaks:
			var rs: float = R * pf("shed_r") * (1.0 - smoothstep(breaks, gone, age))
			if rs > 0.5:
				var off: Vector2 = c + u.orthogonal() * R * 0.35 * smoothstep(breaks, gone, age) + u * R * 0.2 * spread
				out.append([off.x, off.y, rs, col])
	# chips thrown out past the edge
	var cg: float = pf("chip_gone_tick")
	for i in range(int(p("chips"))):
		var h3: float = fposmod(b.salt * 3.0 + float(i) * 0.7548776, 1.0)
		var ang2: float = TAU * h3
		var u2 := Vector2(cos(ang2), sin(ang2))
		var r2: float = R * (0.05 + 0.04 * fposmod(h3 * 5.0, 1.0)) * (1.0 - smoothstep(cg - 6.0, cg, age))
		if r2 > 0.5:
			var far: float = R * (0.9 + 0.7 * fposmod(h3 * 11.0, 1.0)) * (1.0 - pow(1.0 - clampf(age / cg, 0.0, 1.0), 2.0))
			out.append([u2.x * far, u2.y * far, r2, _side_col(b, u2.x * b.dir, ca, cb)])
	# the middle: half in each colour, a lighter heart over both; it is the first thing gone
	var mid: float = 1.0 - smoothstep(brk, pf("mid_gone_tick"), age)
	if mid > 0.0:
		var ta: Vector2 = _trail(b, went, 0, float(drift[0]))
		var tb: Vector2 = _trail(b, went, 1, float(drift[0]))
		out.append([-b.dir * R * 0.18 + ta.x, ta.y, R * 0.56 * mid, cb if b.won < 0 else ca])
		out.append([b.dir * R * 0.18 + tb.x, tb.y, R * 0.56 * mid, ca if b.won > 0 else cb])
	out.append_array(lights)
	if mid > 0.0:
		var hc: Color = (VfxClashLook.mix_tint(b.ca, b.cb) if b.won == 0 else (b.ca if b.won > 0 else b.cb)).lightened(lift)
		hc.a = 1.0
		out.append([0.0, 0.0, R * 0.34 * mid, hc])
	# once broken, nothing stays behind a body's outline: a disc that reaches one shrinks to its edge
	var clear: float = smoothstep(brk, brk + 2.0, age)
	if clear > 0.0:
		var keep: float = pf("clear_bh") * VfxLook.BH
		for d in out:
			for q: Vector2 in now:
				var room: float = maxf(Vector2(d[0], d[1]).distance_to(q) - keep, 0.0)
				d[2] = lerpf(float(d[2]), minf(float(d[2]), room), clear)
		out = out.filter(func(d): return float(d[2]) > 0.5)
	return out


## How far a half of the blast has gone after a body: `share` of what that body has travelled, `drift_max` radii at most.
static func _trail(b: Boom, went: Array, side: int, share: float) -> Vector2:
	var v: Vector2 = went[side] if b.loser < 0 else went[b.loser] * (1.0 if side == b.loser else 0.5)
	return (v * share * (0.5 if b.calm else 1.0)).limit_length(b.R * pf("drift_max"))
