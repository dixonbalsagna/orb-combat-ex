class_name VfxClashView
extends Node3D
## The meeting point of a beam clash, drawn as rippling, glowing air (docs/vfx/clash-look.md): two camera-facing quads at the point, one mixed over the scene (the glow: pressure rings, each side's own front and texture, rays erupting, the
## knot) and one mixed (the air: the screen behind it displaced by the rings, or, with no screen read, dark lens bands). It replaces BeamView's solid white flare sphere. BeamView (Rendering's) owns the node and calls `update`
## once a frame; this file composes the two sides from data (clash_look.gd, data/vfx/clash.json), keeps no sim state and draws no random number. Everything is driven by the sim's clock (`S.T`), so a capture of the same
## ticks is the same pictures.
##
## The distortion reads the screen (`hint_screen_texture`): the Compatibility renderer copies the whole frame once for it, while a clash is on and only then. `screen_read` picks: -1 follows the hub's quality (the lite
## form at Q_LOW), 0 forces the lite form (no screen read), 1 forces the distortion.

var screen_read: int = -1
## The pane camera's x, set by BeamView. A struggle that ends early runs out (the glow draws in to its point over `runout_s`, docs/vfx/clash-look.md) only where this is known: without it the view goes at once, as it did.
var cam_x: float = NAN
const RUNOUT_MIN: float = 0.05   # a struggle weaker than this at its last frame had already run its course: nothing is left to run out
var _end: Dictionary = {}        # the last frame of the struggle: its sim, its time, its point in the world, its size and strength

var _glow: MeshInstance3D
var _air: MeshInstance3D
var _glow_mat: ShaderMaterial
var _air_full: ShaderMaterial
var _air_lite: ShaderMaterial
var _trial := VfxStruggleTrialView.new()      # the beam trial's knot, beads and pushing strokes (struggle_trial_view.gd); shows only in a struggle between two beams in space
var _clash = null
var _bursts: Array = []
var _seen: Dictionary = {}
var last: Dictionary = {}      # the last frame's composition, for the tests and the debug feed
## Reduce flashing or reduced motion: where the air stands, which follows the meeting point and its size slowly (`calm_follow_s`). {t: the sim's time of the last frame, x and y in the world, r: the radius}; empty: none yet.
var _held: Dictionary = {}


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = preload("res://render/vfx/shaders/clash_glow.gdshader")
	_glow_mat.render_priority = 5
	_air_full = ShaderMaterial.new()
	_air_full.shader = preload("res://render/vfx/shaders/clash_air.gdshader")
	_air_full.render_priority = -4       # the air reads the screen, which holds only the opaque pass: drawn over the beams it painted the scene back over their ends. It is drawn BEFORE them (their priorities are 0 to 2); the shine (no screen read) is drawn in front, clear of their strip
	_air_lite = ShaderMaterial.new()
	_air_lite.shader = preload("res://render/vfx/shaders/clash_air_lite.gdshader")
	_air_lite.render_priority = -4
	_air = MeshInstance3D.new()
	_air.mesh = quad
	_air.material_override = _air_lite
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_air)
	_glow = MeshInstance3D.new()
	_glow.mesh = quad
	_glow.material_override = _glow_mat
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	# the planet's placement draws them away from their flat bounds (shaders/clash_core.gdshaderinc)
	_glow.extra_cull_margin = VfxBeamStream.CULL_PAD
	_air.extra_cull_margin = VfxBeamStream.CULL_PAD
	add_child(_trial)
	visible = false


## Both materials built and their shaders compiled once, hidden, at boot: the first clash's frame would otherwise pay for three shader compiles.
func warm_materials() -> Array:
	return [_glow_mat, _air_full, _air_lite, _trial.warm_material()]


## Whether the distortion (the screen read) is in use for this hub quality.
func uses_screen(quality: int) -> bool:
	if screen_read >= 0:
		return screen_read == 1
	return quality > VfxLook.Q_LOW


## One frame. c: the sim's clash (S.game.clash, or null); a_pos and d_pos: the two beams' origins in the view's x and the world's y; m: the meeting point; mz: its depth; mid: the point along the line (0 at A, 1 at D;
## the glide's own, or Encounter's `Clash.mid`); ck: the clash's rise and fall (0 to 1); calm: the register refused the bright form, or reduced flashing; z: the view's zoom; host: the SimHost (its hub's struggle model
## and quality), null in a tool.
func update(S: SimState, c, a_pos: Vector2, d_pos: Vector2, m: Vector2, mz: float, mid: float, ck: float, calm: bool, z: float, host = null) -> void:
	if c == null or not VfxClashLook.on():
		_clash = null
		VfxBeamStruggle.press_ck = 0.0
		if host != null and not _end.is_empty() and host.vfx.burst.at_tick > int(_end["tick"]):
			_end = {}      # the struggle went off (burst.gd): nothing is drawn in to the point
		visible = c == null and VfxClashLook.on() and _run_out(S)
		if not visible:
			_end = {}
		return
	if c != _clash:
		_clash = c
		_bursts.clear()
		_seen.clear()
		_held.clear()
	var hub = host.vfx if host != null else null
	var sk = hub.struggle if hub != null else null
	var quality: int = hub.quality if hub != null else VfxLook.Q_HIGH
	var soft: bool = calm or (hub != null and (hub.reduced_motion or hub.reduced_flashing))
	var sa: Dictionary = VfxClashLook.side(c.A, String(c.A.aura))
	var sd: Dictionary = VfxClashLook.side(c.D, String(c.D.aura))
	var on_struggle: bool = sk != null and sk.active
	var lead: float = sk.push if on_struggle else clampf((mid - 0.5) * 2.0, -1.0, 1.0)
	var knot: float = sk.knot_level if on_struggle else smoothstep(0.0, 0.8, S.T - c.t0) * 0.5
	var R: float = VfxClashLook.radius_of(sa["power"], sd["power"]) * (1.0 + 0.15 * knot) + 30.0 / maxf(z, 0.05)
	# Calm: the air is a figure as big as the screen, and a surge throws the meeting point: following it at once put the whole figure somewhere else in a few ticks, which the flash analyser counts and the eye reads as pulsing.
	# So it follows slowly, in the world (the camera's own movement is not slowed). The knot of light stays on the meeting point (`core_off`), and so does everything the beams draw.
	var knot_at: Vector2 = m
	var air_x: float = SimWrap.wrap(c.A.x + SimWrap.sdx(c.A.x, c.D.x) * mid)
	var follow: float = VfxClashLook.fp("calm_follow_s")
	if on_struggle and sk.run > 0.0:
		follow = lerpf(follow, VfxClashLook.fp("run_follow_s"), sk.run)      # pushing has closed and the point breaks through: one move, and the blast is at its end, so the air goes with it (Combat)
	# the player's own settings only: a clash the flash register drew calm in normal mode is drawn where it was before (read 2026-12-02: following slowly there read no better). With no host (a tool), `calm` says it.
	var steady: bool = calm if hub == null else (hub.reduced_motion or hub.reduced_flashing)
	if steady and follow > 0.0:
		if _held.is_empty() or S.T < float(_held["t"]):
			_held = {"t": S.T, "x": air_x, "y": m.y, "r": R}
		else:
			var k: float = 1.0 - exp(-(S.T - float(_held["t"])) / follow)
			_held["x"] = SimWrap.wrap(float(_held["x"]) + SimWrap.sdx(float(_held["x"]), air_x) * k)
			_held["y"] = lerpf(float(_held["y"]), m.y, k)
			_held["r"] = lerpf(float(_held["r"]), R, k)
			_held["t"] = S.T
		m += Vector2(SimWrap.sdx(air_x, float(_held["x"])), float(_held["y"]) - m.y)
		air_x = float(_held["x"])
		R = float(_held["r"])
	else:
		_held.clear()
	var core_off: Vector2 = (knot_at - m) / R
	visible = true
	position = Vector3(m.x, m.y, RenderLook.Z_BEAMS + VfxClashLook.fp("z_off") + mz)      # behind the beams' own prisms (z_off below 0): the two heads press in front of the air, not under it
	scale = Vector3(R, R, R)
	var ax: Vector2 = d_pos - a_pos
	ax = ax.normalized() if ax.length() > 0.001 else Vector2.RIGHT
	var ka: Vector2 = Vector2(a_pos.x - m.x, a_pos.y - 38.0 + VfxClashLook.fp("keep_y") - m.y) / R
	var kd: Vector2 = Vector2(d_pos.x - m.x, d_pos.y - 38.0 + VfxClashLook.fp("keep_y") - m.y) / R
	var kr: float = VfxClashLook.fp("keep_r") / R
	if sk != null and on_struggle:
		_bursts = VfxClashLook.plan_bursts(sk.waves, sk.clock, S.T, VfxBeamStruggle.p("wave_ticks"), SimConst.DT, _bursts, _seen, VfxClashLook.fp("burst_gap_calm") if soft else VfxClashLook.fp("burst_gap"), VfxClashLook.fp("burst_s"), 0.5)
	else:
		_bursts.clear()
		_seen.clear()
	# The shine is drawn in front of the beams but keeps clear of their strip through the point, which widens as the heads flare: it lies on the air beside the pressed heads, never over them (`strip_k` 0 puts it over again)
	# a struggle of two beams of the trial is drawn by their counted widths (beam_width.gd); any other by the tier
	var ha: float = VfxBeamWidth.clash_half(S, c, 0, S.T)
	var hd: float = VfxBeamWidth.clash_half(S, c, 1, S.T)
	var by_hit: bool = ha > 0.0 and hd > 0.0
	var bw: float = maxf(ha, hd) * 1.45 if by_hit else (26.0 + maxf(float(c.A.tier), float(c.D.tier)) * 8.0) * 1.25
	var strip_hw: float = bw * (1.0 + 0.8 * VfxClashLook.pp("flare_k") * ck) / R
	var screen: bool = uses_screen(quality)
	_air.material_override = _air_full if screen else _air_lite
	var age: float = S.T - c.t0
	var envelope: float = air_envelope(age, c.dur, fades(c))
	var strength: float = minf(ck, envelope) * (VfxClashLook.fp("calm_strength") if soft else 1.0)
	var life: float = VfxClashLook.fp("burst_s")
	var b0: Vector4 = Vector4(-1.0, 0.0, 0.0, 0.0)
	var b1: Vector4 = Vector4(-1.0, 0.0, 0.0, 0.0)
	var live: Array = _bursts.filter(func(bu): return S.T >= float(bu["t0"]) and S.T - float(bu["t0"]) <= life)
	if live.size() > 0:
		var bu0 = live[live.size() - 1]
		b0 = Vector4((S.T - float(bu0["t0"])) / life, float(bu0["amp"]) * VfxClashLook.fp("burst_amp"), float(bu0["side"]), 0.0)
	if live.size() > 1:
		var bu1 = live[live.size() - 2]
		b1 = Vector4((S.T - float(bu1["t0"])) / life, float(bu1["amp"]) * VfxClashLook.fp("burst_amp"), float(bu1["side"]), 0.0)
	var mix: Color = VfxClashLook.mix_tint(sa["tint_a"], sd["tint_a"])
	var seed_v: float = float((String(sa["key"]) + String(sd["key"])).hash() % 1000) * 0.013
	var ring_hz: float = VfxClashLook.fp("ring_hz_calm") if soft else VfxClashLook.fp("ring_hz")
	var front_hz: float = VfxClashLook.fp("front_hz") * (0.7 if soft else 1.0)
	var distort: float = VfxClashLook.fp("distort_calm") if soft else VfxClashLook.fp("distort")
	for mat in [_glow_mat, _air_full if screen else _air_lite]:
		mat.set_shader_parameter("ca0", sa["tint_a"])
		mat.set_shader_parameter("ca1", sa["tint_b"])
		mat.set_shader_parameter("cd0", sd["tint_a"])
		mat.set_shader_parameter("cd1", sd["tint_b"])
		mat.set_shader_parameter("acc_a", sa["accent"])
		mat.set_shader_parameter("acc_d", sd["accent"])
		mat.set_shader_parameter("cmix", mix)
		mat.set_shader_parameter("axis", ax)
		mat.set_shader_parameter("strength", strength)
		mat.set_shader_parameter("time", S.T)
		mat.set_shader_parameter("lead", lead)
		mat.set_shader_parameter("lean", VfxClashLook.fp("lean"))
		mat.set_shader_parameter("pwr_a", float(sa["power"]))
		mat.set_shader_parameter("pwr_d", float(sd["power"]))
		mat.set_shader_parameter("look_a", Vector4(float(sa["front"]), float(sa["texture"]), float(sa["scale"]), float(sa["ring_k"])))
		mat.set_shader_parameter("look_d", Vector4(float(sd["front"]), float(sd["texture"]), float(sd["scale"]), float(sd["ring_k"])))
		mat.set_shader_parameter("spike", Vector2(float(sa["spike_k"]), float(sd["spike_k"])))
		mat.set_shader_parameter("ring_n", VfxClashLook.fp("ring_n"))
		mat.set_shader_parameter("ring_n_pp", VfxClashLook.fp("ring_n_per_power"))
		mat.set_shader_parameter("ring_hz", ring_hz)
		mat.set_shader_parameter("front_hz", front_hz)
		mat.set_shader_parameter("knot", knot)
		mat.set_shader_parameter("core_r", VfxClashLook.fp("core_r"))
		mat.set_shader_parameter("core_pk", VfxClashLook.fp("core_per_knot"))
		mat.set_shader_parameter("glow", VfxClashLook.fp("glow"))
		mat.set_shader_parameter("glow_cap", VfxClashLook.fp("glow_cap"))
		mat.set_shader_parameter("lighten", VfxClashLook.fp("lighten"))
		mat.set_shader_parameter("spikes", VfxClashLook.fp("spikes"))
		mat.set_shader_parameter("spikes_pp", VfxClashLook.fp("spikes_per_power"))
		mat.set_shader_parameter("distort", distort)
		mat.set_shader_parameter("lens", VfxClashLook.fp("lens"))
		mat.set_shader_parameter("core_off", core_off)
		mat.set_shader_parameter("keep_a", Vector4(ka.x, ka.y, kr, 0.0))
		mat.set_shader_parameter("keep_d", Vector4(kd.x, kd.y, kr, 0.0))
		mat.set_shader_parameter("bst0", b0)
		mat.set_shader_parameter("bst1", b1)
		mat.set_shader_parameter("seed", seed_v)
		mat.set_shader_parameter("strip", Vector4(strip_hw, 0.0, VfxClashLook.fp("strip_k"), 0.0))
	VfxBeamStruggle.press_ck = strength if ck > 0.0 else 0.0
	VfxBeamStruggle.press_pow = [float(sa["power"]), float(sd["power"])]
	VfxBeamStruggle.press_calm = soft
	VfxBeamStruggle.press_quality = quality
	VfxBeamStruggle.press_seed = [seed_v, seed_v + 7.3]
	# the beam trial: the knot, the beads and the strokes, in the beams' own space (this node stands at the meeting point, scaled by R, so the batch undoes that)
	_trial.transform = Transform3D(Basis().scaled(Vector3.ONE / R), -position / R)      # undoes this node's place, so the strokes are drawn where the beams are
	var pa: float = sk.width_k(0) if on_struggle else 1.0
	var pd: float = sk.width_k(1) if on_struggle else 1.0
	var wa: float = VfxBeamLook.thickness(c.A, (26.0 + c.A.tier * 8.0) * pa, 1, z, false, a_pos.distance_to(m)) * 0.5
	var wd: float = VfxBeamLook.thickness(c.D, (26.0 + c.D.tier * 8.0) * pd, 1, z, false, d_pos.distance_to(m)) * 0.5
	var knot_w: float = -1.0
	if by_hit:
		# the beads and strokes ride the bright cores; the knot is sized by the wider edge
		wa = ha * pa * VfxBeamLook.core_share(c.A)
		wd = hd * pd * VfxBeamLook.core_share(c.D)
		knot_w = maxf(ha * pa, hd * pd)
	_trial.draw_trial(hub.struggle_trial if hub != null else null, a_pos, d_pos, knot_at, mz, wa, wd, sa, sd, lead, S.T, soft, z, knot_w)
	_end = {"S": S, "T": S.T, "tick": S.tick, "x": air_x, "y": m.y, "z": position.z, "R": R, "strength": strength, "A": c.A, "D": c.D, "strip": strip_hw}
	last = {"a": sa, "d": sd, "lead": lead, "knot": knot, "radius": R, "screen": screen, "bursts": live.size(), "soft": soft, "strength": strength, "ring_hz": ring_hz, "front_hz": front_hz, "at": Vector2(position.x, position.y), "core_off": core_off}


## Whether this clash's beams and air fade at its end: all do but a struggle that goes off in a blast, which keeps them whole to its last tick (beam_view.gd asks it too).
static func fades(c) -> bool:
	return not (float(c.mid) >= 0.0 and DirBeam.burstOn())


## The air's strength `age` seconds into a clash of `dur`: up over `rise_s` and down over `fall_s`, slower than the beams' own, so it never steps. falls false: a struggle that ends in a blast (burst.gd) keeps its air whole to its last tick, as its beams.
static func air_envelope(age: float, dur: float, falls: bool) -> float:
	return smoothstep(0.0, maxf(VfxClashLook.fp("rise_s"), 0.05), age) * ((1.0 - smoothstep(dur - VfxClashLook.fp("fall_s"), dur, age)) if falls else 1.0)


## The struggle that was on is gone: draw its glow and air in to the point they stood on, on the sim's clock (so it holds through a hit-stop, as the rest of the picture does). Size only: the strength is what it was, and
## nothing fades or dissolves. False when there is nothing to run out: a struggle that ran its course (already near nothing), another match, or the time is up.
func _run_out(S: SimState) -> bool:
	if _end.is_empty() or is_nan(cam_x) or _end["S"] != S or float(_end["strength"]) <= RUNOUT_MIN:
		return false
	var k: float = (S.T - float(_end["T"])) / maxf(VfxClashLook.fp("runout_s"), 0.05)
	if k < 0.0 or k >= 1.0:
		return false
	position = Vector3(SimWrap.sdx(cam_x, float(_end["x"])), float(_end["y"]), float(_end["z"]))
	scale = Vector3.ONE * float(_end["R"]) * (1.0 - smoothstep(0.0, 1.0, k))
	_trial.visible = false      # the struggle's own marks (the knot, the beads) go with the struggle
	# the patches kept clear of the two bodies, and of the beam's strip, keep their size in the world and follow the fighters: the shrinking quad would otherwise draw them in with it, over a body the loser's launch moved
	var unit: float = maxf(scale.x, 1.0)
	var keeps: Array = []
	for f in [_end["A"], _end["D"]]:
		keeps.append(Vector4(SimWrap.sdx(float(_end["x"]), f.x) / unit, (f.y + VfxClashLook.fp("keep_y") - float(_end["y"])) / unit, VfxClashLook.fp("keep_r") / unit, 0.0))
	for mat in [_glow_mat, _air.material_override]:
		mat.set_shader_parameter("time", S.T)
		mat.set_shader_parameter("keep_a", keeps[0])
		mat.set_shader_parameter("keep_d", keeps[1])
		mat.set_shader_parameter("strip", Vector4(float(_end["strip"]) * float(_end["R"]) / unit, 0.0, VfxClashLook.fp("strip_k"), 0.0))
	return true
