class_name BeamView
extends Node3D
## Signature beams and beam clashes (prototype drawBeams): each beam is three nested prisms (a sheath, a body and a core) from its tail to its
## head, faded by age. A beam is laid out from its tail's camera-relative x along its direction, never by wrapping its head separately, so a
## beam that crosses the seam stays one straight piece.
## Reads S.beams and S.game.clash only. A beam, and a clash's flare, is a full flash: the host asks the shared flash register once as each
## starts (SimHost.beam_flash, clash_flash). Refused, and always under reduced flashing, a beam is drawn calm: the same beam at a share of
## its strength with a slower rise (VfxBeamLook.calm), never a thin line; a calm clash has no flare and its two beams are the same.
## A beam comes and goes once: its strength rises over RenderLook.BEAM_RISE_S, holds and falls to nothing at its end (strength()), and a
## clash's flare and beams rise and fall the same way (clash_strength()). Nothing pulses.
## A beam of the trial is as wide as its hit, and in a struggle as the stage it counts (VFX: render/vfx/beam_width.gd gives the drawn half-width; -1 keeps the old widths).
## The layers' look is VFX's (render/vfx/beam_look.gd, shaders/beam*.gdshader, data/vfx/energy.json; docs/vfx/beam-look.md): a real width, a
## slow hue ripple at steady luminance, turbulence on the soft edge, no white core, and each fighter's own flavour. The register's decision
## (`bright`) only paces the tail and decides the rise.

const LAYER_COUNT: int = 3   # a sheath, a body and a core: their widths and looks are VfxBeamLook's

var _pool: Array = []       # per beam slot: 3 MeshInstance3D
var _flare: MeshInstance3D
var _front := VfxBeamFront.new()   # the head of a beam that is still travelling out from the hand, in the beam's language (render/vfx/beam_front.gd; docs/vfx/beam-front.md)
var _clash: VfxClashView      # the meeting point of a clash: rippling glowing air (render/vfx/clash_view.gd, data/vfx/clash.json); the white flare below is the fallback when its switch is off
var _cyl: CylinderMesh
var _ran: Dictionary = {}   # the struggle's two beams at its last frame, so that one ending early runs out instead of going in one tick (_run_out)
## The beam born of a clash takes over the clash's strength (RenderLook.BEAM_CLASH_CARRY; --nobeamcarry to compare).
static var clash_carry: bool = RenderLook.BEAM_CLASH_CARRY
## The beam that goes on through the loser of a struggle (beamStruggle.burst.through) runs out from the hand and doesn't fade first (data/render/beam-end.json; --beamrunsout, --nobeamrunsout).
static var runs_out: bool = false
const WHOLE_S: float = 0.3     # a beam is at full strength until this age, s,
const TAIL_S: float = 0.4      # ... and its tail leaves the hand at this one
var _carry: Dictionary = {}   # beam -> the clash's strength at the tick before it was born (it falls with the beam's own fall)
var _seen: Dictionary = {}    # the beams at the last tick
var _ck_last: float = 0.0     # the clash's strength at the last tick it was on, its two fighters, and that tick's sim time
var _ck_who: Array = []
var _ck_T: float = -INF
var _lit: Dictionary = {}     # fighter -> the strength of the beam still leaving their hands, as this view's last picture drew it (_beam notes it)
var _in_c = null              # the clash whose two beams were taken over as lit as they were, and the strength each side brought (0: no such beam, and it comes up as before)
var _in_k: Array = [0.0, 0.0]
var thin_k: float = 1.0      # (VFX) the share of its width a beam is drawn at: below 1 only while a calm beam thins out
var _tail: Dictionary = {}   # (VFX) beam -> what it was last drawn as, under Reduce flashing: one that leaves S.beams thins out from there instead of going in one frame (RL-529)
var _tail_S = null
const DRAINED: float = 0.9      # (VFX) a calm stream shorter than this share of what it last showed is draining
var _tick_T: float = -INF     # the sim time of the last tick looked at (update runs every frame, more often than the sim ticks)


## A beam layer's prism: a unit cylinder of 16 sides with 24 rings along it (the width swells and thins along it:
## VfxBeamLook, the shader's `wob`). The one source for this view and for anything that warms its first draw.
static func prism_mesh() -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 16
	c.rings = 24
	return c


func _ready() -> void:
	_cyl = prism_mesh()
	# The first beam's costs at boot, not in the fight (Performance's frame pacing, 2026-10-22: on an old laptop the first
	# beam's frame was 50 to 70 ms): the beam look's data, and the first slot's three layers with their materials, hidden.
	VfxBeamLook.warm()
	_grow_pool(0)
	for mi in _pool[0]:
		mi.visible = false
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	_flare = MeshInstance3D.new()
	_flare.mesh = s
	_flare.material_override = RenderMats.glow(Color.WHITE, 1.0, 1.4)
	add_child(_flare)
	_clash = VfxClashView.new()
	add_child(_clash)
	_front.name = "Front"
	add_child(_front)


func update(S: SimState, cam_x: float, z: float, host: SimHost = null) -> void:
	var n: int = 0
	# The scale a bright beam's tail is paced at: the flash register's (the closest pane's, so every pane draws one
	# beam's tail at the same place in the world); a tool's posed state has only this view's own.
	var ppu: float = host.vfx.px_per_unit if host != null else z
	_front.begin()
	var calm: bool = host != null and host.vfx.reduced_flashing      # (VFX) Reduce flashing: a lone beam comes up, holds and thins out with little contrast (RL-529)
	if _tail_S != S or not calm or S.game.clash != null:      # a struggle draws its own beams: no old one is redrawn beside them
		_tail.clear()
		_tail_S = S
	var drawn: Dictionary = {}
	var was: Dictionary = _lit
	_lit = {}
	# 2v2 (SimHost.draw_others): the other fights' beams too, each on its own fight's clock, and calm: they don't ask the
	# flash register, which is the fight in S's.
	var all: Array = []
	for b in S.beams:
		all.append([b, S.T, true])
	if SimHost.draw_others and S.stage != null:
		for fk in range(S.stage.fights.size()):
			if fk != S.stage.cur:
				for b in S.stage.fights[fk].beams:
					all.append([b, float(S.stage.fights[fk].T), false])
	if clash_carry and S.T != _tick_T:
		# a new tick: a beam new since the last, by a fighter of the clash that was on at the tick before, takes over the clash's strength
		_tick_T = S.T
		var now: Dictionary = {}
		for b in S.beams:
			now[b] = true
			if not _seen.has(b) and S.T - _ck_T <= 1.5 * SimConst.DT and _ck_who.has(b.A):
				_carry[b] = _ck_last
		for b in _carry.keys():
			if not now.has(b):
				_carry.erase(b)
		_seen = now
	for bt in all:
		var b = bt[0]
		if b.get("clashing") == true and S.game.clash != null:
			_tail.erase(b)
			continue      # a beam in space whose front met another's: the struggle's own two beams are drawn below, from the hands to the knot (the beam trial)
		var bright: bool = bool(bt[2]) and (host == null or host.beam_flash(b))
		var k: float = strength(b.t, b.life, 0.0 if bright else VfxBeamLook.calm_rise(), whole_s(b))
		if bright and _carry.has(b):
			k = maxf(k, float(_carry[b]) * fall(b.t, b.life, whole_s(b)))   # the clash's strength carried on, falling as the beam falls (BEAM_CLASH_CARRY); a calm beam keeps its slow rise
		if calm and bool(bt[2]):
			k = strength(b.t, b.life, VfxBeamLook.calm_beam("up_s"), whole_s(b)) * VfxBeamLook.calm_beam("strength")
		var long: float = 0.0
		if calm and bool(bt[2]) and VfxBeamStream.on(b):
			for pc in VfxBeamStream.drawn_pieces(b, float(b.stopAt)):
				long += VfxBeamStream.length_of(pc)
			if _tail.has(b) and long < DRAINED * float(_tail[b]["long"]):
				continue      # its stream is draining from the hand (two ticks in the game): what it last showed whole thins out instead (_thin_out)
		var from: int = n
		n = _lone(n, b, cam_x, z, k, bright, float(bt[1]), ppu, host)
		if calm and bool(bt[2]) and n > from:
			_tail[b] = {"snap": _snapshot(b), "k": k, "t": float(bt[1]), "gone": -1.0, "long": maxf(long, float(_tail[b]["long"]) if _tail.has(b) else 0.0)}
			drawn[b] = true
	if calm:
		n = _thin_out(n, S, drawn, cam_x, z, ppu)
	var c = S.game.clash
	var clash_ok: bool = host == null or host.clash_flash
	var air: bool = VfxClashLook.on()
	_clash.cam_x = cam_x   # (VFX) the glow's run-out keeps its place in the world by it
	_flare.visible = c != null and clash_ok and not air
	if c != null:
		var p: float = clampf((S.T - c.t0) / c.dur, 0.0, 1.0)
		var ck: float = clash_strength(S.T - c.t0, c.dur, VfxClashView.fades(c))   # a struggle that ends in a blast keeps both beams at strength to its last tick (Combat)
		# Two beams that meet are lit already: each goes on at the strength it was last drawn at while the clash's own comes up (they went dark for the rise and came back).
		# Only a beam that still left its fighter's hands: one that had gone out from them comes up as before, never whole at once.
		if _in_c != c:
			_in_c = c
			_in_k = [float(was.get(c.A, 0.0)), float(was.get(c.D, 0.0))]
		var up: bool = S.T - c.t0 < RenderLook.CLASH_RISE_S
		var ka: float = maxf(ck, float(_in_k[0])) if up else ck
		var kd: float = maxf(ck, float(_in_k[1])) if up else ck
		_ck_last = ck
		_ck_who = [c.A, c.D]
		_ck_T = S.T
		var mid: float = 0.5 + (1.0 if c.aw else -1.0) * 0.35 * p
		var mid_v = c.get("mid")                  # Encounter's beam struggle: the meeting point it holds, 0 at A's hands to 1 at D's (Clash.mid; absent or -1: the glide above)
		if mid_v != null and float(mid_v) >= 0.0:
			mid = float(mid_v)
		if host != null and host.vfx.struggle_enabled:
			mid = host.vfx.struggle_trial.drawn_mid(mid)   # the beam trial (VFX): over the count-in the knot slides from where the fronts met to the sim's point
		var ax: float = SimWrap.sdx(cam_x, c.A.x)
		var dx: float = SimWrap.sdx(c.A.x, c.D.x)
		var m := Vector2(ax + dx * mid, c.A.y + 38.0 + (c.D.y - c.A.y) * mid)
		var mz: float = c.A.z + (c.D.z - c.A.z) * mid   # the fighters' depths (0 on the plane): the beams meet between them
		var sk: VfxBeamStruggle = host.vfx.struggle if (host != null and host.vfx.struggle_enabled) else null       # the beams carry the struggle (VFX): who pushes, the beat, the surges, the loser's buckling
		var wa: float = sk.width_k(0) if sk != null else 1.0
		var wd: float = sk.width_k(1) if sk != null else 1.0
		# a struggle of two beams of the trial: each at the width of the stage it counts, the push on top (VFX: beam_width.gd); -1 for any other struggle
		var ha: float = VfxBeamWidth.clash_half(S, c, 0, S.T)
		var hd: float = VfxBeamWidth.clash_half(S, c, 1, S.T)
		var ea: float = ha * wa if ha > 0.0 else -1.0
		var ed: float = hd * wd if hd > 0.0 else -1.0
		_beam(n, Vector2(ax, c.A.y + 38.0), m, (26.0 + c.A.tier * 8.0) * wa, RenderLook.col(c.A.aura), ka, z, clash_ok, c.A.z, mz, c.A, String(c.A.aura), S.T, true, false, 0, sk, ea)
		_beam(n + 1, Vector2(ax + dx, c.D.y + 38.0), m, (26.0 + c.D.tier * 8.0) * wd, RenderLook.col(c.D.aura), kd, z, clash_ok, c.D.z, mz, c.D, String(c.D.aura), S.T, true, false, 1, sk, ed)
		if air:
			_clash.update(S, c, Vector2(ax, c.A.y + 38.0), Vector2(ax + dx, c.D.y + 38.0), m, mz, mid, ck, not clash_ok, z, host)
		else:
			RenderMats.set_glow(_flare.material_override, Color.WHITE, ck)
			_flare.position = Vector3(m.x, m.y, RenderLook.Z_BEAMS + 2.0 + mz)
			_flare.scale = Vector3.ONE * 2.0 * (70.0 + 20.0 / z)
		if host != null and host.vfx.energy_heads_enabled:
			_front.meet(c, Vector2(ax, c.A.y + 38.0), Vector2(ax + dx, c.D.y + 38.0), m, mz, S.T - c.t0, z, ck, ea, ed)
		var mx: float = SimWrap.wrap(c.A.x + SimWrap.sdx(c.A.x, c.D.x) * mid)
		_ran = {"S": S, "T": S.T, "tick": S.tick, "ck": ck, "bright": clash_ok, "x": mx, "y": m.y, "z": mz, "sides": [
			{"who": c.A, "hex": String(c.A.aura), "w": (26.0 + c.A.tier * 8.0) * wa, "half": ea, "x": c.A.x, "y": c.A.y + 38.0, "z": c.A.z},
			{"who": c.D, "hex": String(c.D.aura), "w": (26.0 + c.D.tier * 8.0) * wd, "half": ed, "x": c.D.x, "y": c.D.y + 38.0, "z": c.D.z}]}
		n += 2
	elif air:
		_clash.update(S, null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, 0.5, 0.0, false, z, host)
	if c == null:
		if host != null and not _ran.is_empty() and host.vfx.burst.at_tick > int(_ran["tick"]):
			_ran = {}      # it went off: the beams end in the blast, they are not drawn in to the point
		n = _run_out(n, S, cam_x, z)
	_front.finish(S.T)
	for i in range(n, _pool.size()):
		for mi in _pool[i]:
			mi.visible = false


## One beam that isn't in a struggle, from slot n; returns the next free slot.
func _lone(n: int, b, cam_x: float, z: float, k: float, bright: bool, t: float, ppu: float, host: SimHost) -> int:
	if VfxBeamStream.on(b):
		n = VfxBeamStream.draw(self, n, b, cam_x, z, k, bright, t, host)   # the beam as a stream (VFX): the same three prisms, laid along the sim's chain of segments
		return n
	# 2v2: a beam that stopped on an enemy of the other fight goes no further than him (SimCross.beams)
	var s: float = b.p * b.len if b.stopAt < 0.0 else minf(b.p * b.len, b.stopAt)
	var tail: float = minf(tail_at(b, ppu if bright else 0.0), s)
	var x0: float = SimWrap.sdx(cam_x, b.ox + b.ux * tail)
	var a := Vector2(x0, b.oy + b.uy * tail)
	var e := Vector2(x0 + b.ux * (s - tail), b.oy + b.uy * s)
	_beam(n, a, e, b.w, RenderLook.col(b.col), k, z, bright, b.oz + b.zs * tail, b.oz + b.zs * s, b.A, String(b.col), t, tail <= 0.5, VfxBeamLook.is_short(b), -1, null, VfxBeamWidth.half(b, t))
	if b.p < 1.0 and host != null and host.vfx.energy_heads_enabled:
		_front.add(b, a, e, z, k, b.oz + b.zs * s)
	n += 1
	return n


## (VFX) The calm beams that are no longer drawn: each stays as it was last drawn and narrows to its thin remainder over calm_beam.out_s of sim time, its strength going out over the last part.
func _thin_out(n: int, S: SimState, drawn: Dictionary, cam_x: float, z: float, ppu: float) -> int:
	var out_s: float = VfxBeamLook.calm_beam("out_s")
	for b in _tail.keys():
		if drawn.has(b):
			continue
		var e: Dictionary = _tail[b]
		if float(e["gone"]) < 0.0:
			e["gone"] = S.T
		var u: float = (S.T - float(e["gone"])) / out_s
		if u < 0.0 or u >= 1.0:
			if u < 0.0 or not S.beams.has(b):      # one still draining keeps its spent record, so its remainder doesn't show again
				_tail.erase(b)
			continue
		thin_k = lerpf(1.0, VfxBeamLook.calm_beam("thin"), smoothstep(0.0, 1.0, u))
		n = _lone(n, e["snap"], cam_x, z, float(e["k"]) * (1.0 - smoothstep(0.4, 1.0, u)), false, float(e["t"]), ppu, null)
		thin_k = 1.0
	return n


## (VFX) A copy of a beam as it stands: the sim empties a stream's segments before the beam leaves, so the tail draws the last copy that had something to show.
static func _snapshot(b) -> SimState.Beam:
	var c := SimState.Beam.new()
	for p in b.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v = b.get(p["name"])
			c.set(p["name"], v.duplicate() if v is PackedFloat64Array else v)      # the sim moves a stream's segments in place: the copy needs its own
	return c


## A struggle that ends before its fall (a side overwhelmed, or letting go) leaves its two beams at strength in one tick. Instead each draws in from its hands to the point over CLASH_FALL_S on the sim's clock, at the
## strength it had: a beam running out, not a fade. A side whose own new beam has taken the strength over (beam-carry) is not drawn again.
func _run_out(n: int, S: SimState, cam_x: float, z: float) -> int:
	if _ran.is_empty() or _ran["S"] != S or float(_ran["ck"]) <= VfxClashView.RUNOUT_MIN:
		return n
	var k: float = (S.T - float(_ran["T"])) / RenderLook.CLASH_FALL_S
	if k < 0.0 or k >= 1.0:
		_ran = {}
		return n
	var gone: float = smoothstep(0.0, 1.0, k)
	for i in range(2):
		var sd: Dictionary = _ran["sides"][i]
		if _carry.keys().any(func(b): return b.A == sd["who"]):
			continue
		var hx: float = SimWrap.sdx(cam_x, float(sd["x"]))
		var point := Vector2(hx + SimWrap.sdx(float(sd["x"]), float(_ran["x"])), float(_ran["y"]))
		var a: Vector2 = Vector2(hx, float(sd["y"])).lerp(point, gone)
		_beam(n, a, point, float(sd["w"]), RenderLook.col(sd["hex"]), float(_ran["ck"]), z, bool(_ran["bright"]), lerpf(float(sd["z"]), float(_ran["z"]), gone), float(_ran["z"]), sd["who"], String(sd["hex"]), S.T, false, false, i, null, float(sd["half"]))
		n += 1
	return n


## How far along beam b its tail has drawn back from where it was fired, in world units. From 0.4 s the tail follows
## the head and reaches the beam's far end as its life ends. For the bright form (ppu above 0: the pixels a world unit)
## it goes no faster than uncovers RenderLook.BEAM_TAIL_PX pixels of beam a tick, the beam taken as wide as the flash
## register takes it (SimHost.beam_px): a beam whose tail was slower than that is as it was, and a long one leaves the
## firer a strip a tick while its strength falls; what the tail has not reached by its life's end has faded to nothing.
## The calm form (ppu 0: refused, or reduced flashing) goes as it always has: its thin line going at once is not a
## change the analyser counts, and held on screen under a moving camera it read worse (ai seed 1, reduced: 2.5 as it
## is, 3.5 capped).
static func tail_at(b, ppu: float = 0.0) -> float:
	if b.t <= TAIL_S:
		return 0.0
	var own: float = clampf((b.t - TAIL_S) / (b.life - TAIL_S), 0.0, 1.0) * b.len
	if ppu <= 0.0:
		return own
	var wide: float = VfxBeamWidth.edge_of(float(b.hw)) * 2.0 if VfxBeamWidth.on(b) else b.w * VfxBeamLook.body_k(b.A, VfxBeamLook.is_short(b))
	var a_tick: float = RenderLook.BEAM_TAIL_PX / (wide * ppu * ppu)
	return minf(own, (b.t - TAIL_S) / SimConst.DT * a_tick)


## data/render/beam-end.json's switch.
static func runs_out_data() -> bool:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/render/beam-end.json"))
	return d is Dictionary and d.get("throughRunsOut", false) == true


## Is b the beam that goes on through the loser of a struggle? It alone has a width and no speed of its own (sim/director/beam.gd, _resolveStruggle).
static func goes_through(b) -> bool:
	return float(b.hw) > 0.0 and float(b.sv) <= 0.0 and not b.clashing


## The age up to which beam b is at full strength, s. With runs_out the one that goes through a struggle's loser is whole until its tail leaves the hand; it keeps three ticks to fall in at least.
static func whole_s(b) -> float:
	if not runs_out or not goes_through(b):
		return WHOLE_S
	return maxf(WHOLE_S, minf(TAIL_S, float(b.life) - 3.0 * SimConst.DT))


## A beam's strength at age t of its life: one rise, a hold, one fall.
static func strength(t: float, life: float, rise: float = 0.0, whole: float = WHOLE_S) -> float:
	return smoothstep(0.0, maxf(RenderLook.BEAM_RISE_S, rise), t) * fall(t, life, whole)


## A beam's fall at age t of its life: whole until that age (whole_s), then down to nothing at its end.
static func fall(t: float, life: float, whole: float = WHOLE_S) -> float:
	return 1.0 if t < whole else maxf(0.0, 1.0 - (t - whole) / (life - whole))


## A clash's strength t seconds into its dur: up over CLASH_RISE_S, down over its last CLASH_FALL_S.
## falls false: no fall, whole to its last tick.
static func clash_strength(t: float, dur: float, falls: bool = true) -> float:
	return smoothstep(0.0, RenderLook.CLASH_RISE_S, t) * ((1.0 - smoothstep(dur - RenderLook.CLASH_FALL_S, dur, t)) if falls else 1.0)


## Beam slots up to slot i: three layers each (a sheath, a body and a core), with their own materials.
func _grow_pool(i: int) -> void:
	while _pool.size() <= i:
		var layers: Array = []
		for j in range(LAYER_COUNT):
			var mi := MeshInstance3D.new()
			mi.mesh = _cyl
			mi.material_override = VfxBeamLook.new_material(j)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			layers.append(mi)
		_pool.append(layers)


## One beam from a to e (this view's x and the world's y). za, ze: the depth at each end (the sim's Beam.oz and zs; 0 on
## the fighter plane). A beam with no depth is placed exactly as it always was.
func _beam(i: int, a: Vector2, e: Vector2, w: float, c: Color, k: float, z: float, bright: bool = true, za: float = 0.0, ze: float = 0.0, who = null, hex: String = "", t: float = 0.0, at_heel: bool = true, short: bool = false, sw_side: int = -1, sk = null, half: float = -1.0) -> void:
	if sw_side < 0 and at_heel and who != null:
		_lit[who] = maxf(k, float(_lit.get(who, 0.0)))
	_grow_pool(i)
	var d: Vector2 = e - a
	var l: float = d.length()
	for j in range(LAYER_COUNT):
		var mi: MeshInstance3D = _pool[i][j]
		VfxBeamStream.straight(mi)      # a slot a stream last used is a straight prism again
		mi.visible = l > 0.01
		if not mi.visible:
			continue
		var u: Vector2 = d / l
		var th: float = VfxBeamLook.thickness(who, w, j, z, short, l, half) * thin_k
		# a beam drawn by its hit: its depth and its reach past the ends stay small, so its width does not take it off the fighting plane or past its front
		var deep: float = minf(th, VfxBeamLook.edge("depth_cap")) if half > 0.0 else th
		var over: float = minf(th * 0.5, VfxBeamLook.edge("overhang")) if half > 0.0 else th * 0.5
		if za == 0.0 and ze == 0.0:
			mi.transform = Transform3D(Basis(Vector3(u.y, -u.x, 0.0) * th, Vector3(u.x, u.y, 0.0) * (l + over), Vector3(0.0, 0.0, deep)), Vector3((a.x + e.x) * 0.5, (a.y + e.y) * 0.5, RenderLook.Z_BEAMS))
		else:
			# In depth: the same prism along its true line, its width still across the screen.
			var dir := Vector3(d.x, d.y, ze - za)
			var l3: float = dir.length()
			dir /= l3
			var side := Vector3(u.y, -u.x, 0.0)
			mi.transform = Transform3D(Basis(side * th, dir * (l3 + over), side.cross(dir) * deep), Vector3((a.x + e.x) * 0.5, (a.y + e.y) * 0.5, RenderLook.Z_BEAMS + (za + ze) * 0.5))
		VfxBeamLook.set_layer(mi.material_override, who, VfxAura.lane_color(hex) if hex != "" else c, j, k, not bright, t, l, at_heel, float(i), short, half)
		VfxBeamStruggle.set_on(mi.material_override, sk, sw_side, l, j)
