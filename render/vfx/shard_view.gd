class_name VfxShardView
extends MultiMeshInstance3D
## Draws the shared debris pool (debris.gd) for one pane: glass, steel, chunks, dust puffs and rings, one MultiMesh, one
## draw call, the way render/core/particle_view.gd draws particles. Puffs go first (behind), shards after, rings last.
## Each bit's own depth is its z, so it sits in front of the facade it came out of and behind the fighters. Reads only.

const CAP := VfxLook.DEBRIS_CAP + 8 + VfxMeet.PLATE_CAP
const STRIDE := 20
const DUST_CAP := VfxBlowMarks.CAP + 16
const RING_FADE_REF := 500.0     # a flat ring wider than this (world units across) is fainter in proportion, so a crater's shock ring never becomes a broad band

var _buf := PackedFloat32Array()
var count: int = 0
var dust := MultiMeshInstance3D.new()      # a blow's dust under Reduce flashing (blow_dust.gdshader): its own draw, since it reads the screen
var star := MultiMeshInstance3D.new()      # ... and the star at the point of contact (blow_star.gdshader)
var star_count: int = 0
var _dbuf := PackedFloat32Array()
var dust_count: int = 0
var puffs: int = 0
var shards: int = 0
var flames_calm: bool = false      # the flames and embers are drawn dull and see-through (Reduce flashing)


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-40000.0, -12000.0, -1200.0), Vector3(80000.0, 60000.0, 2400.0))
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://render/vfx/shaders/shard.gdshader")
	m.render_priority = 2
	m.set_shader_parameter("rim_glass", Color(VfxLook.GLASS_HI))
	m.set_shader_parameter("rim_steel", Color(VfxLook.STEEL_HI))
	m.set_shader_parameter("rim_dust", Color(VfxLook.DUST_B))
	m.set_shader_parameter("rim_conc", Color(VfxLook.STEEL_HI))
	m.set_shader_parameter("rim_spray", VfxPalette.dust("ocean", "shadow"))
	m.set_shader_parameter("ember_dark", VfxPalette.ember("rim"))
	m.set_shader_parameter("ember_light", VfxPalette.ember("hot"))
	m.set_shader_parameter("flame_mid", VfxPalette.ember("hot"))
	m.set_shader_parameter("flame_core", VfxPalette.ember("core"))
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_buf.resize(CAP * STRIDE)
	var dm := MultiMesh.new()
	dm.transform_format = MultiMesh.TRANSFORM_3D
	dm.use_colors = true
	dm.use_custom_data = true
	dm.mesh = q
	dm.instance_count = DUST_CAP
	dm.visible_instance_count = 0
	dm.custom_aabb = mm.custom_aabb
	dust.multimesh = dm
	var d := ShaderMaterial.new()
	d.shader = preload("res://render/vfx/shaders/blow_dust.gdshader")
	d.render_priority = -100      # first of the see-through things: it reads the frame as it was before any of them, so they go over it
	dust.material_override = d
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.name = "BlowDust"
	dust.visible = false
	add_child(dust)
	_dbuf.resize(DUST_CAP * STRIDE)
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	sm.use_colors = true
	sm.use_custom_data = true
	sm.mesh = q
	sm.instance_count = int(VfxBlowMarks.p("star_max"))
	sm.visible_instance_count = 0
	sm.custom_aabb = mm.custom_aabb
	star.multimesh = sm
	var st := ShaderMaterial.new()
	st.shader = preload("res://render/vfx/shaders/blow_star.gdshader")
	st.render_priority = -99
	st.set_shader_parameter("bright", float(VfxBlowMarks.p("star_bright")))
	st.set_shader_parameter("front", float(VfxBlowMarks.p("star_front")))
	star.material_override = st
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	star.name = "BlowStar"
	star.visible = false
	add_child(star)


## Under Reduce flashing (the shipped default) a fire line's flames and embers are dull and see-through: a bright tongue on dark ground, flickering and passing under the camera, is a flash (RL-529).
func set_flames_calm(calm: bool) -> void:
	if calm == flames_calm:
		return
	flames_calm = calm
	var m: ShaderMaterial = material_override
	m.set_shader_parameter("flame_mid", VfxBeamLook.calm_flame(1) if calm else VfxPalette.ember("hot"))
	m.set_shader_parameter("flame_core", VfxBeamLook.calm_flame(2) if calm else VfxPalette.ember("core"))


## cam_x: this pane's wrapped camera x; zoom: its pixels per unit at the fighter plane; half_w: half the visible width.
func update(hub: VfxHub, cam_x: float, zoom: float, half_w: float) -> void:
	var d: VfxDebris = hub.debris
	set_flames_calm(hub.reduced_flashing)
	var n: int = 0
	puffs = 0
	shards = 0
	var lim: float = half_w + 1500.0
	var minpx: float = 1.6 / maxf(zoom, 1e-6)
	var cq: Callable = d.clear_query
	var use_cq: bool = cq.is_valid()      # Rendering's read of what the patch and an opened floor leave visible (docs/vfx/depth.md); invalid with depth off
	# Three passes so the order is puffs, then shards, then rings, without sorting.
	for pass_i in range(3):
		if pass_i == 2:
			n = _plates(hub, cam_x, lim, n)      # the big pieces of a crash through, over the dust and under the rings
		for b in d.bits:
			var is_puff: bool = b.kind == VfxDebris.PUFF
			var is_ring: bool = b.kind == VfxDebris.RING
			if pass_i == 0 and not is_puff:
				continue
			if pass_i == 1 and (is_puff or is_ring):
				continue
			if pass_i == 2 and not is_ring:
				continue
			if n >= CAP:
				break
			var vx: float = SimWrap.sdx(cam_x, b.x)
			if absf(vx) > lim + b.sx:
				continue
			var f: float = b.age / b.life
			var c: Color = b.col
			var sx: float = maxf(b.sx, minpx)
			var sy: float = maxf(b.sy, minpx * 0.5)
			var ring_w: float = 0.16
			match b.kind:
				VfxDebris.PUFF:
					# It fades in over a time that grows with its size: a puff 500 units across is a step of 0.1 and over on a large area in four frames (a flash by the standard's area test).
					c.a = 0.82 * (1.0 - smoothstep(0.5, 1.0, f)) * minf(1.0, b.age / (0.06 + b.sx / 2500.0))
					if hub.reduced_motion:
						c.a *= 0.6
					if VfxBeamLook.soft_on(hub.reduced_flashing):
						c.a *= VfxBeamLook.soft("puff_a")
					c = calm_puff(b, c)
					puffs += 1
				VfxDebris.FLAME:
					# A flame grows in over its first 0.1 s (a third of its size to full, its alpha with it) and then burns down: a burst is never one frame's pop (Legal fx03).
					var grow: float = clampf(b.age / 0.1, 0.0, 1.0)
					c.a = (1.0 - smoothstep(0.7, 1.0, f)) * grow
					if flames_calm:
						var tone: Color = VfxBeamLook.calm_flame(0)
						c = Color(tone.r, tone.g, tone.b, c.a * VfxBeamLook.calm_hits("flame_a"))
					sx = maxf(b.sx * (1.0 - 0.45 * f) * (0.35 + 0.65 * grow), minpx)
					sy = maxf(b.sy * (1.0 - 0.45 * f) * (0.35 + 0.65 * grow), minpx)
					shards += 1
				VfxDebris.RING:
					c.a = 0.6 * (1.0 - f)
					sy = sx * (0.22 if b.mode == 3 else 1.0)
					if b.mode == 3:
						c.a = 0.9 * (1.0 - f)
						# A big flat ring (a crater's shock ring at tier 3 or 4 is a thousand units across) would be a broad pale band over a quarter of the screen, a flash by the standard's
						# area test (Tools' frame analyser, docs/vfx/flash-registry.md): its band is at most about 70 units thick and it is fainter the wider it is, so its step stays under 0.10.
						c.a *= clampf(RING_FADE_REF / maxf(sx, 1.0), 0.12, 1.0)
						if b.rise > 0.0:
							c.a *= smoothstep(0.0, b.rise, b.age)      # a ring that rises over `rise` seconds (the clash's shockwave: Legal's rise and fall)
						ring_w = clampf(35.0 / maxf(sx * 0.5, 1.0), 0.02, 0.16)
				_:
					c.a = 1.0 - smoothstep(0.7, 1.0, f)
					if b.kind == VfxDebris.GLASS or b.kind == VfxDebris.TRI:
						c.a *= 0.75        # lit glass on a dark shell is a step of 0.9 at every pixel it crosses; three quarters of it still reads
					shards += 1
			if use_cq:
				c.a *= clampf(float(cq.call(Vector3(b.x, b.y, b.z))), 0.0, 1.0)
				if c.a <= 0.004:
					continue
			var mode: float = 0.0
			var rot_v: float = b.rot if not is_puff and not is_ring else 0.0
			var cy_v: float = b.y
			if b.kind == VfxDebris.CHUNK:
				mode = 2.0 if b.walled else float(b.mode)
			elif b.kind == VfxDebris.RING and b.mode == 3:
				mode = 3.0
			elif b.kind == VfxDebris.FLAME:
				mode = f
				rot_v = 0.0 if hub.reduced_motion else sin(b.age * 7.0 + b.seed * 6.0) * 0.12
				cy_v = b.y + sy * 0.5
			if b.kind == VfxDebris.EMBER and b.col2.a > 0.5 and not b.glass:
				# Art's ember ramp: core, hot, warm, then a char chip with a light rim. Brightness, not hue.
				if f < 0.2:
					c = VfxPalette.ember("core")
				elif f < 0.5:
					c = VfxPalette.ember("hot")
				elif f < 0.8:
					c = VfxPalette.ember("warm")
				else:
					c = VfxPalette.ember("char")
					mode = 1.0
				c.a = 1.0 - smoothstep(0.85, 1.0, f)
				if flames_calm:
					var tone2: Color = VfxBeamLook.calm_flame(1)
					c = Color(tone2.r, tone2.g, tone2.b, c.a * VfxBeamLook.calm_hits("flame_a"))
					mode = 0.0
			_put(n, Vector2(vx, cy_v), rot_v, sx, sy, b.z, c, float(b.kind), ring_w if (b.kind == VfxDebris.RING and b.mode == 3) else b.seed, mode)
			n += 1
	_blows(hub, cam_x, lim)
	_stars(hub, cam_x, lim)
	count = n
	multimesh.visible_instance_count = n
	if n > 0:
		multimesh.buffer = _buf


## Ground dust born while a beam is calm (RL-529; debris.gd marks it with mode 1): the ground's own shadow tone and mostly see-through, so it is never far from the brightness of what is behind it.
static func calm_puff(b: VfxDebris.Bit, c: Color) -> Color:
	if b.kind != VfxDebris.PUFF or b.mode != 1:
		return c
	return Color(b.col2.r, b.col2.g, b.col2.b, minf(c.a, VfxBeamLook.calm_hits("puff_a")))


## A blow's dust and pieces under Reduce flashing (blow_marks.gd): a small step darker than whatever is behind them.
func _blows(hub: VfxHub, cam_x: float, lim: float) -> void:
	var n: int = 0
	var dim: float = float(VfxBlowMarks.p("dim"))
	if VfxBeamLook.soft_on(hub.reduced_flashing):
		dim = VfxBeamLook.soft("dust_dim")
	for q in hub.blows.puffs:
		var vx: float = SimWrap.sdx(cam_x, q.x)
		var r: float = q.r * VfxBlowMarks.size_of(q)
		if r <= 0.0 or n >= DUST_CAP or absf(vx) > lim + r:
			continue
		_dust(n, Vector2(vx, q.y), 0.0, r * 2.0, r * 2.0 * q.flat, q.z, dim, VfxBlowMarks.PUFF_SHAPE, q.seed)
		n += 1
	for c in hub.blows.chips:
		var vx: float = SimWrap.sdx(cam_x, c.x)
		var r: float = VfxBlowMarks.chip_size(c)
		if r <= 0.0 or n >= DUST_CAP or absf(vx) > lim + r:
			continue
		_dust(n, Vector2(vx, c.y), c.rot, r * 2.4, r * 1.8, c.z, dim, VfxBlowMarks.CHIP_SHAPE, c.seed)
		n += 1
	dust_count = n
	dust.visible = n > 0       # hidden when there is none, so the frame is not copied for nothing
	dust.multimesh.visible_instance_count = n
	if n > 0:
		dust.multimesh.buffer = _dbuf


## The pane's view of a burst's striker, or null.
func _striker(b: Dictionary) -> FighterView:
	var pw = get_parent().get_parent() if get_parent() != null else null
	var i: int = int(b.by)
	if pw == null or not ("fighter_views" in pw) or i < 0 or i >= pw.fighter_views.size() or get_parent()._host == null:
		return null
	return pw.fighter_views[i]


## How far a pane draws a body above the sim's height: onto its drawn ground or a roof (under 0 in a trench). The planet's bend is not part of it. The star's own material gets none of this, so it is put at
## the drawn height outright.
static func drawn_lift(mats: RenderMats, v: FighterView) -> float:
	return mats.sag(v.position.x - v.jolt_x, v.depth) - v.sag


## The striking limb of a burst's blow as this pane draws it (world x, drawn height, z), or INF.
func _limb_of(b: Dictionary, cam_x: float) -> Vector3:
	var v: FighterView = _striker(b)
	if v == null:
		return Vector3.INF
	var i: int = int(b.by)
	var at: Vector3 = v.strike_at(get_parent()._host.S, get_parent()._host.S.fighters[i])
	if not at.is_finite():
		return Vector3.INF
	at = to_local(at)
	return Vector3(SimWrap.wrap(cam_x + at.x), at.y, at.z)


func _stars(hub: VfxHub, cam_x: float, lim: float) -> void:
	var n: int = 0
	var sm: MultiMesh = star.multimesh
	for b in hub.blows.bursts:
		var look: Vector2 = VfxBlowMarks.star_look(int(b.age))
		if not bool(b.placed) and look.x > 0.0:
			var sv: FighterView = _striker(b)
			VfxBlowMarks.place(b, _limb_of(b, cam_x), drawn_lift(get_parent().get_parent().mats, sv) if sv != null else 0.0)
		var vx: float = SimWrap.sdx(cam_x, b.x)
		if look.x <= 0.0 or n >= sm.instance_count or absf(vx) > lim:
			continue
		var w: int = clampi(int(b.w), 0, 2)
		var c: Color = b.col
		sm.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(vx, b.y, b.z)))
		sm.set_instance_color(n, Color(c.r, c.g, c.b, look.x))
		sm.set_instance_custom_data(n, Color(float(b.points), float(VfxBlowMarks.p("star_u")[w]) * look.y, float(VfxBlowMarks.p("star_px")[w]) * look.y, float(VfxBlowMarks.p("star_lum"))))
		n += 1
	star_count = n
	star.visible = n > 0
	sm.visible_instance_count = n


func _dust(i: int, c: Vector2, rot: float, sx: float, sy: float, z: float, dim: float, shape: float, sd: float) -> void:
	var o: int = i * STRIDE
	var cs: float = cos(rot)
	var sn: float = sin(rot)
	_dbuf[o] = cs * sx
	_dbuf[o + 1] = -sn * sy
	_dbuf[o + 3] = c.x
	_dbuf[o + 4] = sn * sx
	_dbuf[o + 5] = cs * sy
	_dbuf[o + 7] = c.y
	_dbuf[o + 10] = 1.0
	_dbuf[o + 11] = z
	_dbuf[o + 15] = dim
	_dbuf[o + 16] = shape
	_dbuf[o + 17] = sd


## The big pieces (meet_hit.gd), flying and lying: blocks in the building's own wall tones, lit and shaded sides.
func _plates(hub: VfxHub, cam_x: float, lim: float, n: int) -> int:
	if not hub.meet.on:
		return n
	for p: VfxMeet.Plate in hub.meet.plates:
		if n >= CAP:
			break
		var vx: float = SimWrap.sdx(cam_x, p.x)
		if absf(vx) > lim + p.sx:
			continue
		_put(n, Vector2(vx, p.y), p.rot, p.sx, p.sy, p.z, p.col, float(VfxDebris.CHUNK), 0.5, 2.0)
		shards += 1
		n += 1
	return n


func _put(i: int, c: Vector2, rot: float, sx: float, sy: float, z: float, col: Color, shape: float, sd: float, mode: float = 0.0) -> void:
	var o: int = i * STRIDE
	var cs: float = cos(rot)
	var sn: float = sin(rot)
	_buf[o] = cs * sx
	_buf[o + 1] = -sn * sy
	_buf[o + 2] = 0.0
	_buf[o + 3] = c.x
	_buf[o + 4] = sn * sx
	_buf[o + 5] = cs * sy
	_buf[o + 6] = 0.0
	_buf[o + 7] = c.y
	_buf[o + 8] = 0.0
	_buf[o + 9] = 0.0
	_buf[o + 10] = 1.0
	_buf[o + 11] = z
	_buf[o + 12] = col.r
	_buf[o + 13] = col.g
	_buf[o + 14] = col.b
	_buf[o + 15] = col.a
	_buf[o + 16] = shape
	_buf[o + 17] = sd
	_buf[o + 18] = mode
	_buf[o + 19] = 0.0
