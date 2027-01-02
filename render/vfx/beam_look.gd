class_name VfxBeamLook
extends RefCounted
## The look of a signature beam (docs/vfx/beam-look.md; Orb, 2026-10-16: "the beams are too thin ... cool, rippling, glowing, fluid-looking shaders, each character should have their own flavor").
## Rendering's BeamView draws a beam as three additive prisms (a sheath, a body and a core); this gives each of them its material and its size:
##   - a real width by default (the sheath 4 times the sim's beam width, the body 2.2, the core 0.9, times the fighter's `width_k`): one fighter may keep a thin beam as his particular move
##   - the beam shader (shaders/beam.gdshader): a slow travelling hue ripple between two tints of the SAME luminance, so it looks fluid while its brightness stays steady; turbulence on the soft edge
##     only; rounded ends and a swelling heel. Never a white core: the core is the lane colour lightened, as Art's aura rule has it (core at most L* 86)
##   - each fighter's flavour (data/vfx/energy.json): the colour is the fighter's lane colour (so a colour-vision preset follows), the second tint a hue shift of it at the same luminance, and the
##     motion character (ripple wavelength and rate, edge turbulence, the heel) is his
## A beam of the trial is drawn by its hit (beam_width.gd): the `edge` group below, with `half` its drawn half-width. The body ends exactly on it with a crisp rim band, the bright core is the fighter's own
## share of it (`core`, 0.4 to 1.0, with his silhouette pattern) and the sheath is a faint glow just past it. With no half-width (-1) every beam is as it was.
## Legal fx03: the beam stays a plain straight line (nothing goes round its axis), its ripple is 2 Hz or slower with a luminance step under 10%, and its start and end flashes are the register's
## (SimHost.beam_flash: unchanged). Presentation only: reads the beam and its owner, draws no random number, writes nothing.

const DEFAULTS: Dictionary = {
	"beam": {
		"default": {"width_k": 1.0, "core": 0.45, "hue_shift": 28.0, "hz": 1.0, "wavelength": 130.0, "flow": 70.0, "turb": 0.15, "heel": 0.5, "seed": 0.0, "wob_k": 1.0, "fil": 0.6, "soft_k": 1.0, "pat": 0.0, "pat_k": 0.0, "pat_a": 0.0, "pat_scale": 90.0},
		"protagonist": {"width_k": 1.15, "core": 0.5, "hue_shift": 30.0, "hue_shift_tritan": -30.0, "hz": 1.1, "wavelength": 150.0, "flow": 80.0, "turb": 0.12, "heel": 0.7, "seed": 0.0, "wob_k": 0.9, "fil": 0.7, "soft_k": 0.9, "pat": 1.0, "pat_k": 0.03, "pat_a": 0.18, "pat_scale": 95.0},
		"rival": {"width_k": 1.1, "core": 0.46, "hue_shift": 34.0, "hue_max": 320.0, "hz": 0.8, "wavelength": 80.0, "flow": 60.0, "turb": 0.05, "heel": 0.25, "seed": 2.1, "wob_k": 0.25, "fil": 0.9, "soft_k": 1.35, "pat": 2.0, "pat_k": 0.03, "pat_a": 0.2, "pat_scale": 64.0},
		"rival_short": {"width_k": 0.4, "core": 0.4, "hue_shift": 34.0, "hue_max": 320.0, "hz": 0.8, "wavelength": 80.0, "flow": 60.0, "turb": 0.0, "heel": 0.1, "seed": 2.1, "wob_k": 0.0, "fil": 0.0, "soft_k": 1.35},
		"reference": {"width_k": 0.8, "core": 0.42, "hue_shift": 12.0, "hz": 0.5, "wavelength": 160.0, "flow": 40.0, "turb": 0.04, "heel": 0.1, "seed": 5.3, "wob_k": 0.2, "fil": 0.2, "soft_k": 1.0},
		"empress": {"core": 0.4},
	},
	"edge": {"rim_units": 14.0, "fill": 0.62, "sheath_k": 1.2, "depth_cap": 100.0, "overhang": 24.0, "round": 0.6, "ease_ticks": 4.0, "tier_lighten": 0.03, "pat_k_u": 1.6, "under_core": 0.75, "under_body": 0.97, "wide_quality_cap": 1.0, "glow_hollow": 1.0},
	"carry": {"burst_k": 2.4, "burst_min_bh": 1.5, "ring_k": 1.7},
	"layers": [
		{"k": 1.8, "px": 2.0, "alpha": 0.12, "soft": 1.0, "len_k": 0.3, "turb_k": 1.6, "lum_amp": 0.16, "sat": 2.2, "val": 0.7, "lighten": 0.0, "flow_k": 0.8, "wob": 0.22, "pat_w": 0.0},
		{"k": 1.4, "px": 2.0, "alpha": 0.95, "soft": 0.4, "len_k": 0.26, "turb_k": 1.0, "lum_amp": 0.07, "sat": 2.0, "val": 0.88, "lighten": 0.0, "flow_k": 1.0, "wob": 0.12, "pat_w": 1.0},
		{"k": 0.6, "px": 2.0, "alpha": 1.0, "soft": 0.3, "len_k": 0.14, "turb_k": 0.0, "lum_amp": 0.04, "sat": 0.85, "val": 1.0, "lighten": 0.1, "flow_k": 1.4, "wob": 0.05, "pat_w": 0.6},
	],
	"calm": {"strength": 0.86, "rise_s": 0.3},
	"soft_blows": {"on": false, "send_a": 0.5, "send_lum": 0.22, "dust_dim": 0.045, "spike_lum": 0.22, "puff_a": 0.65},
	"cap": 40.0,
}

static var _data: Dictionary = {}
static var _loaded: bool = false
## The hub's quality (VfxLook.Q_LOW to Q_HIGH), set by it: what a wide beam of the trial leaves out below high.
static var quality: int = 2
## The player's "Beam detail": false is Full (today's look, the default), true is Light, a wide beam of the trial drawn cheaper (`edge.wide_quality_cap`, `edge.glow_hollow`, and the crystal's flat tint where its cells are
## left out). Set by the hub (`beam_light`) every step; only uniforms differ, so flipping it builds and compiles no shader.
static var light: bool = false


static func warm() -> void:
	if _loaded:
		return
	_loaded = true
	var path := "res://data/vfx/energy.json"
	if FileAccess.file_exists(path):
		var v = JSON.parse_string(FileAccess.get_file_as_string(path))
		if v is Dictionary:
			_data = v


static func _group(name: String):
	warm()
	var g = _data.get(name)
	return g if g != null else DEFAULTS[name]


## A fighter's flavour key: his roster id, lower case (`protagonist`, `rival`, `reference`: the Anti-hero is the roster's RIVAL); `default` for any id with no flavour of its own, and for no fighter.
## `short` (a short beam, see is_short) asks for the id's `_short` flavour if it has one: the Anti-hero's thin beam is the one particular beam attack of the roster that is thin (Orb, 2026-10-16).
static func key_of(f, short: bool = false) -> String:
	if f == null:
		return "default"
	var raw = f.get("id")
	var id: String = String(raw).to_lower().replace("-", "_").replace(" ", "_") if raw != null else ""
	var beams = _group("beam")
	if short and beams is Dictionary and beams.has(id + "_short"):
		return id + "_short"
	return id if (id != "" and beams is Dictionary and beams.has(id)) else "default"


## A short beam: the energy stance's beam of about half a second (agency-pass.md), against the signature's 0.95 s. Today only a signature beam is in the sim, so nothing is short yet;
## a beam that carries a `short` field (Simulation may add it) says so itself.
static func is_short(b) -> bool:
	if b == null:
		return false
	if b.get("sv") != null and float(b.sv) == 0.0 and float(b.hw) > 0.0:
		return false      # running on after a pushed-through struggle: it keeps the look it had there
	var sf = b.get("short")
	if sf != null:
		return bool(sf)
	return float(b.life) > 0.0 and float(b.life) < 0.7


static var _fcache: Dictionary = {}


static func flavour(f, short: bool = false) -> Dictionary:
	var key: String = key_of(f, short)
	if _fcache.has(key):
		return _fcache[key]
	var beams = _group("beam")
	var base: Dictionary = DEFAULTS["beam"]["default"].duplicate()
	if beams is Dictionary:
		if beams.has("default"):
			base.merge(beams["default"], true)
		if key != "default" and beams.has(key):
			base.merge(beams[key], true)
	_fcache[key] = base
	return base


static func layer(i: int) -> Dictionary:
	var ls = _group("layers")
	if ls is Array and i >= 0 and i < ls.size():
		return ls[i]
	return DEFAULTS["layers"][clampi(i, 0, 2)]


## How wide the body layer is against the sim's beam width for this fighter: what the flash register weighs a beam's area by (SimHost.beam_px) and what its tail is paced by.
static func body_k(f, short: bool = false) -> float:
	return float(layer(1)["k"]) * float(flavour(f, short)["width_k"])


static func luma(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b


## The second tint: the colour's hue turned by `deg`, at the same luminance (a search on the value, then on the saturation where the hue cannot be as bright), so the ripple between the two moves
## hue and not brightness.
static func shifted(c: Color, deg: float) -> Color:
	var h: float = fposmod(c.h + deg / 360.0, 1.0)
	var target: float = luma(c)
	var sat: float = c.s
	for k in range(14):
		if luma(Color.from_hsv(h, sat, 1.0)) >= target or sat < 0.05:
			break
		sat *= 0.9
	var lo: float = 0.0
	var hi: float = 1.0
	for k in range(12):
		var mid: float = (lo + hi) * 0.5
		if luma(Color.from_hsv(h, sat, mid)) > target:
			hi = mid
		else:
			lo = mid
	var d: Color = Color.from_hsv(h, sat, (lo + hi) * 0.5)
	d.a = 1.0
	return d


## A layer's tints: the lane colour with the layer's own saturation and value (the sheath deeper, the core the lane colour itself, lightened by a tenth at most, never white), and the shifted one at the same luminance.
static func tints(f, lane: Color, i: int, short: bool = false, lift: float = 0.0) -> Array:
	var fl: Dictionary = flavour(f, short)
	var ly: Dictionary = layer(i)
	var a: Color = Color.from_hsv(lane.h, clampf(lane.s * float(ly["sat"]), 0.0, 1.0), clampf(lane.v * float(ly["val"]), 0.0, 1.0)).lightened(float(ly["lighten"]) + lift)
	a.a = 1.0
	var deg: float = float(fl["hue_shift"])
	if VfxAura.vision_mode == "tritan" and fl.has("hue_shift_tritan"):
		deg = float(fl["hue_shift_tritan"])         # the Protagonist's tritan lane is a violet-blue: +30 would land on the Anti-hero's violet (Art, docs/art/beam-colours.md)
	if fl.has("hue_max") and deg > 0.0:
		deg = clampf(minf(deg, float(fl["hue_max"]) - a.h * 360.0), 0.0, deg)   # the Rival's second tint stays at 320 degrees or less (Legal's range for him is 260 to 320)
	var b: Color = shifted(a, deg)
	return [a, b]


## One number of the `edge` group (a beam drawn by its hit).
static func edge(key: String) -> float:
	var g = _group("edge")
	if g is Dictionary and g.has(key):
		return float(g[key])
	return float(DEFAULTS["edge"][key])


## A number of the carry-on's burst (data/vfx/energy.json `carry`).
static func carry(key: String) -> float:
	var g = _group("carry")
	if g is Dictionary and g.has(key):
		return float(g[key])
	return float(DEFAULTS["carry"][key])


## The share of a drawn half-width that a fighter's bright core takes: his own, held to 0.4 to 1.0 (Game Design: his flavour shapes the core, never the edge).
static func core_share(f, short: bool = false) -> float:
	return clampf(float(flavour(f, short).get("core", 0.45)), 0.4, 1.0)


## The thickness of layer i of a beam of the sim's width w, in world units, at the view's zoom z (the glow's own pixel allowance added). `half`: the drawn half-width of a beam of the trial, or -1;
## with it, neither w, the tier nor the fighter sets the outer width.
static func thickness(f, w: float, i: int, z: float, short: bool = false, length: float = -1.0, half: float = -1.0) -> float:
	var fl: Dictionary = flavour(f, short)
	var ly: Dictionary = layer(i)
	if half > 0.0:
		if i == 1:
			return half * 2.0      # the body: its outer edge is the hit's, exactly (no pixel allowance, no cap by length)
		if i == 0:
			return half * 2.0 * edge("sheath_k") + float(ly["px"]) / z
		var core: float = half * 2.0 * core_share(f, short)
		return minf(core, length * float(layer(1).get("len_k", 9.0))) if length > 0.0 else core
	var th: float = w * float(ly["k"]) * float(fl["width_k"])
	if length > 0.0:
		th = minf(th, length * float(ly.get("len_k", 9.0)))      # a beam is never wider than a share of its own length: a short, point-blank beam is a bright thin shaft, not a block
	return th + float(ly["px"]) / z


## The slower rise a calm beam takes (seconds): a beam the register refused, or under reduced flashing, comes up over this instead of the tenth of a second.
static func calm_rise() -> float:
	return float(_group("calm")["rise_s"])


## Set by the hub while a beam is calm (VfxHub.beam_calm): a beam's layers are drawn deep and saturated, no lighter than calm_beam.lum, so a tube that the camera slides over the ground is a change of colour
## and hardly of brightness (RL-529: the lone beam's extra flashes were the moving tube on dark ground, not its end).
static var calm_on: bool = false


## Layer i's tint as a calm beam wears it: its own hue, at least calm_beam.sat saturated, and darkened until its relative luminance is calm_beam.lum[i] or less.
static func calmed(c: Color, i: int) -> Color:
	var cap: float = float(_group("calm_beam")["lum"][clampi(i, 0, 2)])
	var sat: float = maxf(c.s, calm_beam("sat"))
	var lo: float = 0.0
	var hi: float = c.v
	var out: Color = Color.from_hsv(c.h, sat, hi)
	if rel_lum(out) > cap:
		for k in range(12):
			var mid: float = (lo + hi) * 0.5
			out = Color.from_hsv(c.h, sat, mid)
			if rel_lum(out) > cap:
				hi = mid
			else:
				lo = mid
		out = Color.from_hsv(c.h, sat, lo)
	out.a = c.a
	return out


## The streaks' and the heart line's tint for layer i of a calm beam: the layer's hue turned toward cyan (30 degrees at most), a little brighter than the layer (by less than a change that counts).
static func streak_tint(c: Color, i: int) -> Color:
	var toward: float = clampf(angle_difference(c.h * TAU, PI) , -PI / 6.0, PI / 6.0)
	var h: float = fposmod(c.h + toward / TAU, 1.0)
	var want: float = rel_lum(c) + calm_beam("streak_up")      # against the layer it runs on (c, as `calmed` left it): a dark hue stays under its cap
	var lo: float = 0.0
	var hi: float = 1.0
	var out := Color.from_hsv(h, calm_beam("sat"), 1.0)
	if rel_lum(out) >= want:        # bright enough at full value: darken to it
		for k in range(12):
			var v: float = (lo + hi) * 0.5
			if rel_lum(Color.from_hsv(h, calm_beam("sat"), v)) > want:
				hi = v
			else:
				lo = v
		return Color.from_hsv(h, calm_beam("sat"), lo)
	hi = calm_beam("sat")           # a deep hue: give up saturation until it is bright enough
	for k in range(12):
		var s: float = (lo + hi) * 0.5
		if rel_lum(Color.from_hsv(h, s, 1.0)) >= want:
			lo = s
		else:
			hi = s
	return Color.from_hsv(h, lo, 1.0)


static func rel_lum(c: Color) -> float:
	var l: Color = c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


## The calm beam under Reduce flashing (data/vfx/energy.json calm_beam; RL-529): how strong the body is, how fast it comes up and thins out, and how soft the hit marks round it are while a beam is on.
static func calm_beam(key: String) -> float:
	return float(_group("calm_beam")[key])


## A blow under Reduce flashing (data/vfx/energy.json calm_hits), at all times: `calm` is how far it is calmed, 1 the calmest, 0 as it is with flashing on.
static func calm_hits(key: String) -> float:
	return float(_group("calm_hits")[key])


## A flame's three bands under Reduce flashing (outer, mid, core): dull orange, near the brightness of the ground it burns on, never a saturated red.
static func calm_flame(band: int) -> Color:
	return Color.html(String((_group("calm_hits")["flame"] as Array)[band]))


static func calm_hits_chip() -> Color:
	return Color.html(String(_group("calm_hits")["chip"]))


## The softer send, blow dust, threat spike and ground dust under Reduce flashing (data/vfx/energy.json soft_blows; RL-529). Off in the data on main; only ever with Reduce flashing on.
static func soft_on(reduced_flashing: bool) -> bool:
	return reduced_flashing and bool(_group("soft_blows")["on"])


static func soft(key: String) -> float:
	return float(_group("soft_blows")[key])


## A colour at a brightness (relative luminance), its hue kept.
static func at_lum(c: Color, want: float) -> Color:
	var lin: Color = c.srgb_to_linear()
	var k: float = want / maxf(0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b, 0.001)
	var out: Color = Color(minf(lin.r * k, 1.0), minf(lin.g * k, 1.0), minf(lin.b * k, 1.0)).linear_to_srgb()
	out.a = c.a
	return out


## The line, ring and ticks of a send or a carry: fainter, and at one brightness near the ground's.
static func soft_send(c: Color, reduced_flashing: bool) -> Color:
	if not soft_on(reduced_flashing):
		return c
	var out: Color = at_lum(c, soft("send_lum"))
	out.a = c.a * soft("send_a")
	return out


static func new_material(layer_index: int = 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://render/vfx/shaders/beam_glow.gdshader") if layer_index == 0 else preload("res://render/vfx/shaders/beam.gdshader")
	m.render_priority = layer_index       # the sheath first, the body over it, the core last (alpha blending is order-dependent)
	return m


## Everything a layer's material needs this frame. k: the beam's strength 0..1 (its own rise and fall); calm: the register refused it or reduced flashing is on (the same look at `calm.strength`
## and a slower rise, never a thinner beam); t: the sim's clock; length: the beam's drawn length in world units; at_heel: the firer's end is still the beam's tail.
static func set_layer(m: ShaderMaterial, f, lane: Color, i: int, k: float, calm: bool, t: float, length: float, at_heel: bool, beam_id: float = 0.0, short: bool = false, half: float = -1.0) -> void:
	var fl: Dictionary = flavour(f, short)
	var ly: Dictionary = layer(i)
	var lift: float = 0.0
	if half > 0.0 and i == 2:
		var tier = f.get("tier") if f != null else null
		lift = edge("tier_lighten") * clampf(float(tier) - 1.0 if tier != null else 0.0, 0.0, 3.0)      # its width reads its hit, so the tier shows in the core's light instead
	var tt: Array = tints(f, lane, i, short, lift)
	if calm_on:
		tt = [calmed(tt[0], i), calmed(tt[1], i)]
		m.set_shader_parameter("tint_s", streak_tint(tt[0], i))
	var calm_k: float = float(_group("calm")["strength"]) if calm else 1.0
	m.set_shader_parameter("tint_a", tt[0])
	m.set_shader_parameter("tint_b", tt[1])
	m.set_shader_parameter("strength", float(ly["alpha"]) * k * calm_k)
	m.set_shader_parameter("soft", float(ly["soft"]) * float(fl["soft_k"]))
	m.set_shader_parameter("time", t)
	m.set_shader_parameter("len", maxf(length, 1.0))
	m.set_shader_parameter("flow", float(fl["flow"]) * float(ly["flow_k"]))
	m.set_shader_parameter("wavelength", float(fl["wavelength"]))
	m.set_shader_parameter("hz", minf(float(fl["hz"]), 2.0))
	m.set_shader_parameter("turb", clampf(float(fl["turb"]) * float(ly["turb_k"]), 0.0, 1.0))
	m.set_shader_parameter("lum_amp", float(ly["lum_amp"]))
	m.set_shader_parameter("cap", float(_group("cap")))
	m.set_shader_parameter("heel", float(fl["heel"]) if at_heel else 0.0)
	m.set_shader_parameter("seed", float(fl["seed"]) + beam_id * 1.37)
	m.set_shader_parameter("wob", float(ly["wob"]) * float(fl["wob_k"]))
	m.set_shader_parameter("fil", float(fl["fil"]))
	# the fighter's own pattern (the Protagonist's boil, the Anti-hero's facets): the sheath's soft glow has none; the calm form halves the texture and keeps the silhouette
	var pw: float = float(ly.get("pat_w", 0.0))
	m.set_shader_parameter("pat", float(fl["pat"]) if pw > 0.0 else 0.0)
	m.set_shader_parameter("pat_k", float(fl["pat_k"]) * pw * (0.5 if calm else 1.0))
	m.set_shader_parameter("pat_a", float(fl["pat_a"]) * pw * (0.35 if calm_on else 1.0))
	m.set_shader_parameter("pat_scale", float(fl["pat_scale"]))
	m.set_shader_parameter("streak", (2.0 if i == 2 else 1.0) if (calm_on and i > 0) else 0.0)
	# a beam drawn by its hit: the body's silhouette is the hit's and nothing moves it (no wobble, no cut by the pattern), with a crisp rim band on it; the core takes his silhouette in full
	var by_edge: bool = half > 0.0
	var half_u: float = thickness(f, 0.0, i, 1.0, short, -1.0, half) * 0.5 if by_edge else 0.0
	m.set_shader_parameter("by_lat", 1.0 if by_edge else 0.0)
	m.set_shader_parameter("rim", clampf(edge("rim_units") / half, 0.04, 0.35) if by_edge and i == 1 else 0.0)
	m.set_shader_parameter("fill", edge("fill") if by_edge and i == 1 else 1.0)
	m.set_shader_parameter("round_u", half_u * edge("round"))
	if by_edge:
		# his pattern grows with the beam, so a wide one is a few large cells and not a string of small ones
		if i > 0:
			m.set_shader_parameter("pat_scale", maxf(float(fl["pat_scale"]), half_u * edge("pat_k_u")))
		if i == 1:
			m.set_shader_parameter("wob", 0.0)
			m.set_shader_parameter("pat_a", 0.0)
		elif i == 0:
			m.set_shader_parameter("wob", float(ly["wob"]) * float(fl["wob_k"]) * 0.3)
		else:
			m.set_shader_parameter("pat", float(fl["pat"]))
			m.set_shader_parameter("pat_a", float(fl["pat_a"]) * (0.35 if calm_on else 1.0))
	# what nobody would see is not worked out (the cost of a wide beam): the body under the core, and the sheath under the body, are the plain ripple. Below high quality more goes: at medium the filaments,
	# the sheath's edge noise and the body's cells; at low the sheath altogether, the body's edge noise and the core's cells (the pattern's edge shape and the rim stay).
	var skip: float = 0.0
	if by_edge and i == 1:
		var core_th: float = thickness(f, 0.0, 2, 1.0, short, length, half)
		skip = clampf(core_th / (half * 2.0), 0.0, 1.0) * edge("under_core")
	elif by_edge and i == 0:
		skip = half / half_u * edge("under_body")
	var q: int = (mini(quality, int(edge("wide_quality_cap"))) if light else quality) if by_edge else 2      # Light: a wide beam's detail stops at medium's (at high it cost twice the budget, Performance 2026-12-02)
	m.set_shader_parameter("skip_in", skip)
	m.set_shader_parameter("use_fil", 1.0 if q >= 2 else 0.0)
	m.set_shader_parameter("use_enoise", 1.0 if q >= 2 or (q == 1 and i != 0) else 0.0)
	m.set_shader_parameter("use_cells", 1.0 if (q >= 2 or (q == 1 and i == 2)) and not calm_on else 0.0)      # a calm beam has streaks, not rings or seams
	m.set_shader_parameter("gone", 1.0 if q <= 0 and i == 0 else 0.0)
	var hollow: bool = light and by_edge and i == 0 and edge("glow_hollow") > 0.5      # Light: the sheath is drawn only past the body
	m.set_shader_parameter("hollow", 1.0 if hollow else 0.0)
	# the body under it: its radius against this layer's, and its ends' rounding (thickness(.., 1, ..) is half * 2; its round_u below is that half * edge.round)
	m.set_shader_parameter("under_r", half / (thickness(f, 0.0, 0, 1.0, short, -1.0, half) * 0.5) if hollow else 1.0)
	m.set_shader_parameter("under_round", thickness(f, 0.0, 1, 1.0, short, -1.0, half) * 0.5 * edge("round") if hollow else 0.0)
	m.set_shader_parameter("plain_facets", 1.0 if light and by_edge else 0.0)      # Light: the crystal with its cells left out takes its tints' mix, not the ripple's stripes
	# a carry-on goes on from this beam's front end: square, so the two read as one (carry_view.gd sets its own prisms' ends after this)
	m.set_shader_parameter("flat_head", 1.0 if by_edge and VfxBeamCarry.is_joined(f) else 0.0)
	m.set_shader_parameter("flat_tail", 0.0)
	m.set_shader_parameter("phase_off", 0.0)
