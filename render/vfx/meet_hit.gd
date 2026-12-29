class_name VfxMeet
extends RefCounted
## The Low-tier look of a sent body meeting a building (docs/vfx/ballistic-building-plan.md; Orb, 2026-12-21: "sent straight through a skyscraper"): through, embed, bounce, stop and glance, from the sim's one
## `building_hit` event of a meeting (sim/core/meet.gd: `text` the outcome, no `outcome` field). Glass, steel, chunks, dust and rings go into the hub's debris pool; the big pieces (floor plates and slabs the size
## of a fighter) are this module's own, so the pool's budgets never drop them: each flies to a place on the ground (on the heap when the building fell in that tick), lands there and lies there.
## Two rules hold everything here: no piece is thrown toward the camera side of a fighter (`z_cap`), and a chain draws two rings only (the first building, RL-246).
## Presentation only: it reads the sim, writes nothing, draws from its own stream (vfx.meet). It draws only when the sim sends a meeting (the sim's own switch, data/fight/meet.json), so it ships on; data/vfx/collapse.json `meet.enabled` false takes it out.

const OUTCOMES: Array = ["glance", "through", "embed", "bounce", "stop"]
const PLATE_CAP: int = 96         # big pieces kept, flying and lying (both panes draw them)
const G: float = 1000.0           # the plates' gravity (VfxLook.DEBRIS_GRAV): their flight to a slot is solved with it

class Plate:
	var x: float = 0.0            # where it is now (the line's x, wrapped)
	var y: float = 0.0
	var z: float = 0.0
	var x0: float = 0.0           # the throw: from here ...
	var y0: float = 0.0
	var vx: float = 0.0
	var vy: float = 0.0
	var age: float = 0.0
	var land: float = 1.0         # ... and after this many seconds at its slot (tx, ty), where it lies
	var tx: float = 0.0
	var ty: float = 0.0
	var rot: float = 0.0
	var spin: float = 0.0
	var rest_rot: float = 0.0
	var sx: float = 90.0
	var sy: float = 14.0
	var col: Color = Color.GRAY
	var lying: bool = false
	var q = null                  # its place on the planet (VfxMeteor.place), when the frame can turn
	var cls: int = 1              # the strength class of the building it came off (0 a house .. 2 a tall tower)

var on: bool = false
var plates: Array = []            # Plate
var crowns: Array = []            # {x, y, z, left, wait}: an embed's dust still coming out of the breach
var landed: Array = []            # {x, y, size, cls, tick}: the big pieces that came down this tick (a sound may read it; empty otherwise)
var made: Dictionary = {}         # counters, for the tests
var _bright_t: float = -1.0e9     # when the last bright burst was
var _held: Dictionary = {}        # actor and building -> {t, o, dust}: a body still against the face it has already burst
var _chain: Dictionary = {}       # actor -> {x, y, t}: where that body left the last building it went through
var _vel: Array = []              # each fighter's velocity at the last unfrozen tick: how a body was going before this tick's meeting stopped or turned it
var _rng: SimRng
var _t: float = 0.0
var _fkey := PackedFloat64Array()


func reset(seed: int) -> void:
	_bright_t = -1.0e9
	_held.clear()
	plates.clear()
	crowns.clear()
	landed.clear()
	made = {}
	_chain.clear()
	_vel.clear()
	_t = 0.0
	_fkey = PackedFloat64Array()
	_rng = SimRng.new(SimRng.deriveSeed(seed, "vfx.meet"))
	on = VfxCollapse.p("meet", "enabled") > 0.5 or _word() == "1"


static func _word() -> String:
	if not UiHud.bypass_allowed():
		return ""
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('meetlook') || ''", true))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--meetlook="):
			return a.substr(11)
	return ""


## The outcome of a meeting's event ("" for anything else, the brunt's own `building_hit` among them: that one has `outcome`).
static func outcome_of(e) -> String:
	if e.type != "building_hit":
		return ""
	var o = e.get("outcome")
	if o != null and String(o) != "":
		return ""
	var t = e.get("text")
	return String(t) if t != null and OUTCOMES.has(String(t)) else ""


## The depth no piece may come nearer the camera than: behind every fighter who is in the fight.
static func z_cap(S: SimState) -> float:
	var m: float = 0.0
	var any: bool = false
	for f in S.fighters:
		if f.get("out") == true:
			continue
		m = float(f.z) if not any else minf(m, float(f.z))
		any = true
	return (m if any else 0.0) - VfxCollapse.p("meet", "z_clear")


## How many pieces a meeting throws, as a multiple of a whole burst: by the ratio of energy to strength (its root, held in range) and the sender's tier.
static func count_mult(ratio: float, tier: float) -> float:
	var r: float = clampf(sqrt(maxf(ratio, 0.0)), VfxCollapse.p("meet", "ratio_min"), VfxCollapse.p("meet", "ratio_max"))
	return minf(VfxCollapse.p("meet", "count_base") * r * pow(VfxCollapse.p("meet", "tier_step"), clampf(tier, 1.0, 4.0) - 1.0), VfxCollapse.p("meet", "count_max"))


## The share of a whole burst the n-th building of one run throws: each one less than the last, never under the floor, so the pool still holds a long run's last tower.
static func chain_mult(n: int) -> float:
	return maxf(pow(VfxCollapse.p("meet", "chain_k"), float(maxi(n, 1) - 1)), VfxCollapse.p("meet", "chain_floor"))


static func size_mult(tier: float) -> float:
	return pow(VfxCollapse.p("meet", "size_step"), clampf(tier, 1.0, 4.0) - 1.0)


## The number of big pieces a crash through this class of building throws at this tier.
static func plate_count(cls: int, tier: float) -> int:
	var k: float = VfxCollapse.p("meet", "house_k" if cls <= 0 else ("low_k" if cls == 1 else "tall_k"))
	var n: float = lerpf(VfxCollapse.p("meet", "plates_min"), VfxCollapse.p("meet", "plates_max"), (clampf(tier, 1.0, 4.0) - 1.0) / 3.0)
	return maxi(1, int(round(n * k)))


## One meeting. fall: the `building_fall` of the same building in this tick, or null (the building stands).
func hit(hub: VfxHub, S: SimState, e, fall) -> void:
	var bi: int = int(e.b)
	if bi < 0 or bi >= S.buildings.size():
		return
	var b = S.buildings[bi]
	var outcome: String = outcome_of(e)
	var actor: int = int(e.actor)
	var f = S.fighters[actor] if actor >= 0 and actor < S.fighters.size() else null
	var fvx: float = float(f.vx) if f != null else 0.0
	var fvy: float = float(f.vy) if f != null else 0.0
	var side: String = String(e.side)
	var ex: float = float(e.x)
	var ey: float = float(e.y)
	# The way it was going along the line (the sim's event carries no direction). Into an end face, the face says it: a body that struck the west end was going east, whatever happens to it after. Into a
	# front or back face (a body moving in depth) its own motion says it: what it does now for a crash through or a glance, what it did the tick before for a bounce, a stop or an embed. With no motion
	# along the line, neither way: nothing is thrown east or west for want of an answer.
	var before: Vector2 = _vel[actor] if actor >= 0 and actor < _vel.size() else Vector2.ZERO
	var end_on: bool = side == "end"
	var sgn: float = 1.0 if SimWrap.sdx(ex, b.x) >= 0.0 else -1.0
	if not end_on:
		var vx: float = fvx if (outcome == "through" or outcome == "glance") and absf(fvx) > 1.0 else before.x
		sgn = signf(vx) if absf(vx) > 1.0 else 0.0
	var way: Vector2 = Vector2(fvx, fvy) if Vector2(fvx, fvy).length() > 1.0 else before
	var slope: float = clampf(way.y / maxf(absf(way.x), 1.0), -0.8, 0.8) if outcome == "through" else 0.0
	var dir := Vector2(sgn, slope)
	dir = dir.normalized() if dir.length() > 0.001 else Vector2(0.0, 1.0)
	var g: float = WorldStructures.baseY(S, b)
	var top: float = g + b.h
	var yi: float = clampf(ey, g + 40.0, maxf(top - 40.0, g + 41.0))
	var xi: float = SimWrap.wrap(ex + sgn * minf(b.w * 0.15, 60.0))
	var xo: float = SimWrap.wrap(b.x + sgn * (b.w * 0.5 + 10.0) if end_on else ex + sgn * 60.0)   # out of the far end; in depth, about where it went in
	var yo: float = clampf(yi + slope * b.w * 0.6, g + 40.0, maxf(top - 40.0, g + 41.0))
	var tier: float = float(e.tier)
	var cls: int = int(e.cls)
	var mult: float = count_mult(float(e.amount), tier)
	var sp: float = maxf(float(e.spd), 1200.0)
	var fz: float = hub.front_z(b)
	var debris: VfxDebris = hub.debris
	var cap: float = z_cap(S)
	debris.z_cap = cap
	debris.wall = hub.piece_tone(S, bi)      # its chips and chunks come off this wall (wall_pieces)
	# A body sliding down a face sends a hit nearly every tick (27 glances in half a second in a played Pile-On): one burst, then only a little dust, until it has been off that building for `let_go_s`.
	var key: int = actor * 1000003 + bi
	if _held.has(key):
		var h: Dictionary = _held[key]
		if _t - float(h["t"]) < VfxCollapse.p("meet", "let_go_s") and (outcome == String(h["o"]) or (outcome != "through" and outcome != "embed")):
			h["t"] = _t
			made["held"] = int(made.get("held", 0)) + 1
			if _t - float(h["dust"]) >= VfxCollapse.p("meet", "slide_dust_s"):
				h["dust"] = _t
				debris.meet_puffs(S, xi, yi, minf(fz, cap), 1, 40.0 * size_mult(tier), 90.0 * size_mult(tier))
			debris.z_cap = INF
			debris.wall = Color(0.0, 0.0, 0.0, 0.0)
			return
	_held[key] = {"t": _t, "o": outcome, "dust": _t}
	# Several buildings bursting inside a second is what flashes: one burst is bright, and those that follow before the gap is over are dust and falling pieces (the EP, 21 December).
	var gap: float = VfxCollapse.p("meet", "gap_reduced_s" if hub.reduced_motion else "gap_s")
	debris.dull = _t - _bright_t < gap
	if not debris.dull:
		_bright_t = _t
	var n_run: int = int(e.n)
	made[outcome] = int(made.get(outcome, 0)) + 1
	var recent: bool = _chain.has(actor) and _t - float(_chain[actor]["t"]) < VfxCollapse.p("meet", "chain_s")
	match outcome:
		"through":
			var first: bool = n_run <= 1
			if first:
				made["rings"] = int(made.get("rings", 0)) + 2
			debris.meet_burst(S, b.x, b.w, b.h, fz, xi, yi, xo, yo, dir.x, dir.y, sp, "collapse", mult * chain_mult(n_run), first, first, size_mult(tier))
			if recent and n_run >= 2:
				var p: Dictionary = _chain[actor]
				debris.chain_tunnel(float(p["x"]), float(p["y"]), xi, yi, minf(fz, cap), n_run, size_mult(tier))
			_chain[actor] = {"x": xo, "y": yo, "t": _t}
			_throw(hub, S, b, fall, bi, xo, yo, fz, cap, sgn, sp, plate_count(cls, tier), size_mult(tier), cls)
			if fall == null and (cls == 0 or VfxCollapse.p("plan", "hit_first") > 0.5):   # hit_first: a tower that stays up is torn open too
				hub._add_hole(bi, xi, yi, fz, 110.0, 140.0)
				hub._add_hole(bi, xo, yo, fz, 150.0, 190.0)
		"embed":
			if not recent:
				made["rings"] = int(made.get("rings", 0)) + 1
			debris.meet_burst(S, b.x, b.w, b.h, fz, xi, yi, xo, yo, dir.x, dir.y, sp, "wall", mult * VfxCollapse.p("meet", "embed_k"), not recent, false, size_mult(tier))
			crowns.append({"x": xi, "y": yi, "z": minf(fz, cap), "left": maxf(float(e.dur), 0.3), "wait": 0.0})
			if fall == null and cls == 0:
				hub._add_hole(bi, xi, yi, fz, 190.0 * size_mult(tier), 230.0 * size_mult(tier))
			_chain.erase(actor)
		"bounce":
			var n_chip: int = clampi(int(round(3.0 + float(e.k) / 700.0)), 4, 14)
			debris.meet_face(S, xi, yi, minf(fz, cap), Vector2(-sgn, 0.25), float(e.k) * 0.4, n_chip, 4, size_mult(tier))
			_chain.erase(actor)
		"glance":
			var along := Vector2(0.0, 1.0 if way.y >= 0.0 else -1.0) if end_on or sgn == 0.0 else Vector2(sgn, 0.0)
			var lng: float = clampf(float(e.spdOut) * VfxCollapse.p("meet", "glance_k"), 80.0, 600.0)
			debris.meet_scrape(S, xi, yi, minf(fz, cap), along, lng, float(e.spdOut), size_mult(tier))
			if fall == null and cls == 0 and VfxCollapse.p("plan", "hit_first") > 0.5 and float(e.spd) >= VfxCollapse.p("meet", "graze_speed"):      # a fast graze takes a piece of the house with it
				hub._add_hole(bi, xi, yi, fz, 120.0 * size_mult(tier), 80.0 * size_mult(tier))
				_throw(hub, S, b, null, bi, xi, yi, fz, cap, sgn, sp, 2, size_mult(tier), cls)
			_chain.erase(actor)
		"stop":
			debris.meet_face(S, xi, yi, minf(fz, cap), Vector2(-sgn, 0.2), 200.0, 0, 3, 1.0)
			_chain.erase(actor)
	debris.dull = false
	debris.z_cap = INF
	debris.wall = Color(0.0, 0.0, 0.0, 0.0)


## The big pieces of a crash through: each solved to land at its own slot, on the heap where the building fell, else at the foot of the far face.
func _throw(hub: VfxHub, S: SimState, b, fall, bi: int, xo: float, yo: float, fz: float, cap: float, sgn: float, sp: float, n: int, size: float, cls: int) -> void:
	if hub.reduced_motion:
		n = maxi(1, int(ceil(float(n) * 0.5)))
	var radius: float = 0.0
	var cx: float = b.x
	if fall != null:
		var rr = fall.get("rubbleR")
		radius = float(rr) if rr != null and float(rr) > 0.0 else b.w * VfxCollapse.p("meet", "heap_r_w")
		cx = float(fall.x)
	var tones: Array = hub.wall_tones(S, bi)
	var phase: float = _rng.next()
	var broke: bool = fall != null and VfxCollapse.p("plan", "hit_first") > 0.5   # the building breaks where he went through: bigger pieces, flung further his way
	var big: float = VfxCollapse.p("meet", "hit_plate_k") if broke else 1.0
	var far: float = VfxCollapse.p("meet", "hit_fly_k") if broke else 1.0
	var z0: float = minf(fz, cap)
	var fr = S.get("frame")
	for k in range(n):
		var p := Plate.new()
		p.cls = cls
		var u: float = fposmod(phase + float(k) * 0.6180339887, 1.0)
		var v: float = fposmod(phase * 3.7 + float(k) * 0.7548776662, 1.0)
		var floor_plate: bool = k % 2 == 0
		p.sx = lerpf(VfxCollapse.p("meet", "plate_len_min"), VfxCollapse.p("meet", "plate_len_max"), _rng.next()) * size * big
		p.sy = p.sx * (VfxCollapse.p("meet", "plate_thin") if floor_plate else VfxCollapse.p("meet", "slab_thin"))
		p.col = tones[k % tones.size()] if not tones.is_empty() else Color(0.55, 0.56, 0.58)
		p.x0 = SimWrap.wrap(xo + sgn * _rng.range_(0.0, 30.0))
		p.y0 = yo + _rng.range_(-90.0, 90.0) * size
		p.x = p.x0
		p.y = p.y0
		p.z = z0 - _rng.range_(0.0, 40.0)
		if radius > 0.0:
			p.tx = SimWrap.wrap(cx + sgn * radius * far * clampf(u * 1.6 - 0.6, -1.0, 1.0))
		else:
			p.tx = SimWrap.wrap(xo + sgn * (60.0 + u * clampf(sp * 0.06, 200.0, 700.0)) * far)
		p.ty = WorldTerrain.groundY(S, p.tx, p.z) + p.sy * 0.5
		p.land = 0.75 + 0.6 * v
		p.vx = SimWrap.sdx(p.x0, p.tx) / p.land
		p.vy = (p.ty - p.y0) / p.land + 0.5 * G * p.land
		p.rot = _rng.range_(0.0, TAU)
		p.spin = _rng.range_(-3.0, 3.0)
		p.rest_rot = _rng.range_(-0.22, 0.22)
		if fr != null:
			p.q = VfxMeteor.place(fr, p.tx, p.z)
		plates.append(p)
		made["plates"] = int(made.get("plates", 0)) + 1
	while plates.size() > PLATE_CAP:
		plates.pop_front()       # the oldest gives way (it has been lying longest)


## One unfrozen tick: the big pieces fly and land, the breach's dust keeps coming, and a course turn carries what lies with the planet.
func step(S: SimState, dt: float, debris: VfxDebris) -> void:
	_t += dt
	landed.clear()
	_turn(S)
	_vel.resize(S.fighters.size())
	for i in range(S.fighters.size()):
		_vel[i] = Vector2(float(S.fighters[i].vx), float(S.fighters[i].vy))
	debris.z_cap = z_cap(S)
	for p: Plate in plates:
		if p.lying:
			continue
		p.age += dt
		if p.age >= p.land:
			p.lying = true
			p.x = p.tx
			p.y = p.ty
			p.rot = p.rest_rot
			landed.append({"x": p.x, "y": p.y, "size": p.sx, "cls": p.cls, "tick": S.tick})
			debris.meet_puffs(S, p.x, p.y + 6.0, p.z, 2, 30.0, 80.0 + p.sx * 0.4)
			continue
		p.x = SimWrap.wrap(p.x0 + p.vx * p.age)
		p.y = p.y0 + p.vy * p.age - 0.5 * G * p.age * p.age
		p.rot += p.spin * dt
	var every: float = VfxCollapse.p("meet", "crown_every")
	for i in range(crowns.size() - 1, -1, -1):
		var c: Dictionary = crowns[i]
		c["left"] = float(c["left"]) - dt
		c["wait"] = float(c["wait"]) - dt
		if float(c["wait"]) <= 0.0:
			c["wait"] = every
			debris.meet_puffs(S, float(c["x"]), float(c["y"]), float(c["z"]), 2, 40.0, 110.0)
			made["crown"] = int(made.get("crown", 0)) + 1
		if float(c["left"]) <= 0.0:
			crowns.remove_at(i)
	debris.z_cap = INF


## The ring turned: what lies is laid again from its place on the planet; what is in the air keeps its line.
func _turn(S: SimState) -> void:
	var fr = S.get("frame")
	if fr == null:
		return
	var key := PackedFloat64Array([float(fr.px), float(fr.py), float(fr.pz), float(fr.tx), float(fr.ty), float(fr.tz), float(fr.x0)])
	if key == _fkey:
		return
	var had: bool = not _fkey.is_empty()
	_fkey = key
	if not had:
		return
	for p: Plate in plates:
		if p.q != null and p.lying:
			var w: Vector2 = VfxMeteor.unplace(fr, p.q[0], p.q[1], p.q[2])
			p.x = w.x
			p.tx = w.x
			p.z = w.y
