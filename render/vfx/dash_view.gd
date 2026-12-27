class_name VfxDashView
extends MultiMeshInstance3D
## One pane's drawing of dash.gd: the solid copies of the body's pose, the tracer and the incoming blow's tracer. One MultiMesh of quads with the transformation's shader (a disc and a hard
## tapered wedge); no light, no fade and no blend between pieces: everything is opaque, stands behind the fighter's depth and goes in a single step. A copy is the body's own ten capsules as
## the pane drew them at that moment (AnimCapsules), so it is the pose he really had. Reads only. Made as a child of the layer (vfx_layer.gd), which updates it after the pane has placed its
## fighters. It does not follow the picture's quality level: it shows at the lowest too.

const CAP := 640
const STRIDE := 20
const SHAPE_DISC_FULL := 1.0      # the ring shape with its thickness the whole radius
const SHAPE_WEDGE := 6.0

var count: int = 0                # instances drawn last frame (the tests)
var copies_drawn: int = 0         # copies drawn last frame
var tracers_drawn: int = 0
var threats_drawn: int = 0
var smears_drawn: int = 0         # the full pick's pieces drawn last frame (the tests)
var lines_drawn: int = 0
var bursts_drawn: int = 0
var source: Callable = Callable()  # tests set this: Callable(slot) -> an object with anchor, seg and rad, or null; unset it reads the pane's drawn body
var kept: Dictionary = {}         # leg id -> {"wait": snapshot, mark index: snapshot}
var kept_source: Callable = Callable()    # tests: Callable(slot, back) -> an object with anchor, seg and rad, or null: the kept pose `back` solves ago (0 newest)
var brace_source: Callable = Callable()   # tests: Callable(slot) -> Animation's brace dictionary ({on, w, end, tick})
var kept_used: int = 0            # copies made from a kept pose, and bursts timed from the brace, since the last clear (the tests)
var brace_used: int = 0
var _kcaps = null
var _buf := PackedFloat32Array()
var _caps: Array = []             # AnimCapsules.Caps per player slot
var _pane = null


var _soft_reduced: bool = false      # the hub's Reduce flashing, for the threat spike


func _init() -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-40000.0, -12000.0, -2000.0), Vector3(80000.0, 40000.0, 4000.0))
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://render/vfx/shaders/transform.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_buf.resize(CAP * STRIDE)


func clear() -> void:
	kept_used = 0
	brace_used = 0
	kept.clear()
	count = 0
	multimesh.visible_instance_count = 0


## a: the frame's interpolation between the last two ticks. host: anything with .S and fighter_x / fighter_pose / fighter_z. pane: the PaneWorld, for the drawn body (null in the tests).
func update(hub: VfxHub, host, a: float, cam_x: float, zoom: float, half_w: float, pane = null) -> void:
	copies_drawn = 0
	tracers_drawn = 0
	threats_drawn = 0
	_soft_reduced = hub.reduced_flashing
	smears_drawn = 0
	lines_drawn = 0
	bursts_drawn = 0
	_pane = pane
	var dash: VfxDash = hub.dash
	if dash.legs.is_empty():
		kept.clear()
		count = 0
		multimesh.visible_instance_count = 0
		return
	var S: SimState = host.S
	var n: int = 0
	var minpx: float = 1.0 / maxf(zoom, 1e-6)
	var live: Dictionary = {}
	for l: VfxDash.Leg in dash.legs:
		live[l.id] = true
		if l.path.is_empty() or (absf(SimWrap.sdx(cam_x, l.path[l.path.size() - 1].x)) > half_w + 2000.0 and absf(SimWrap.sdx(cam_x, l.path[0].x)) > half_w + 2000.0):
			continue
		if l.kind == "threat":
			n = _threat(n, S, dash, l, cam_x, minpx)
			continue
		if dash.copies_on:
			n = _copies(n, S, host, dash, l, a, cam_x)
		n = _tracer(n, S, hub, dash, l, host, a, cam_x, minpx)
		if dash.full_on:
			n = _full(n, S, hub, dash, l, host, a, cam_x, minpx)
	for id in kept.keys():
		if not live.has(id):
			kept.erase(id)
	count = n
	multimesh.visible_instance_count = n
	if n > 0:
		multimesh.buffer = _buf


## The body of a slot as this pane draws it now, held relative to its fighter's place so it can be set down anywhere; {} when there is no body to read.
## With `back` 0 to 4 and Animation's kept poses on (RenderAnim.rush_ring), the body is the pose he had `back` solves ago, as AnimCapsules.read_kept gives it (docs/animation/rush-brace.md, "What VFX reads"); with
## them off, or none kept, or the fighter facing the other way now, it is the drawn body as before.
func _snapshot(host, slot: int, a: float, cam_x: float, S: SimState = null, back: int = -1) -> Dictionary:
	var c = null
	if back >= 0:
		c = _kept_caps(S, slot, back)
		if c != null:
			kept_used += 1
	if c != null:
		pass
	elif source.is_valid():
		c = source.call(slot)
	elif _pane != null:
		while _caps.size() <= slot:
			_caps.append(AnimCapsules.Caps.new())
		if AnimCapsules.read_slot(_pane, slot, _caps[slot]):
			c = _caps[slot]
	if c == null:
		return {}
	var here := Vector3(SimWrap.sdx(cam_x, host.fighter_x(slot, a)), host.fighter_pose(slot, a).y, host.fighter_z(slot, a))
	return {"seg": (c.seg as PackedVector4Array).duplicate(), "rad": (c.rad as PackedFloat32Array).duplicate(), "off": (c.anchor as Vector3) - here, "anchor": c.anchor as Vector3}


func _kept_caps(S: SimState, slot: int, back: int):
	if kept_source.is_valid():
		return kept_source.call(slot, back)
	if _pane == null or S == null or not RenderAnim.rush_ring or slot < 0 or slot >= _pane.fighter_views.size() or slot >= S.fighters.size():
		return null
	var af: AnimFighter = RenderAnim.fighter(S, S.fighters[slot])
	var e: Dictionary = af.press_pose(back)
	if e.is_empty() or not is_equal_approx(float(e.get("vface", 1.0)), af.vface):     # one that faced the other way is mirrored: skip it
		return null
	if _kcaps == null:
		_kcaps = AnimCapsules.Caps.new()
	if AnimCapsules.read_kept(_pane.fighter_views[slot], e, _pane.cam_rig.global_transform.basis, _pane.mats.globe_r(), _kcaps):
		return _kcaps
	return null


## Animation's brace cue for a slot: {on, w, end, tick}, {} when the switch is off (RenderAnim.rush_brace) or there is none.
func _brace_of(S: SimState, slot: int) -> Dictionary:
	if brace_source.is_valid():
		return brace_source.call(slot)
	if _pane == null or not RenderAnim.rush_brace or slot < 0 or slot >= S.fighters.size():
		return {}
	return RenderAnim.fighter(S, S.fighters[slot]).brace


## The contact burst's tick. The move's own clock stands whenever it shows the burst (it is held through a hit-stop, which the sim's tick count runs through): the leg's end and Animation's brace are the same arrival, the
## rush's end. Only when the leg has not shown it and has not ended (it is late) and Animation's brace says the arrival came within `burst_ticks` ticks does the brace's tick show it, so the burst sits on the brace.
func _land_tick(S: SimState, l: VfxDash.Leg, t: int) -> int:
	if t >= 0 or l.state == "done":
		return t
	var b: Dictionary = _brace_of(S, l.slot)
	if b.is_empty() or int(b.get("tick", -1)) < 0:
		return t
	var since: int = S.tick - int(b["tick"])
	if since >= 0 and since < int(VfxDash.fp("burst_ticks")):
		brace_used += 1
		return since
	return t


func _copies(n: int, S: SimState, host, dash: VfxDash, l: VfxDash.Leg, a: float, cam_x: float) -> int:
	if not kept.has(l.id):
		kept[l.id] = {}
	var k: Dictionary = kept[l.id]
	if l.state == "wait":
		var w: Dictionary = _snapshot(host, l.slot, a, cam_x)
		if not w.is_empty():
			k["wait"] = w
		return n
	var up: PackedInt32Array = dash.copies_up(l)
	if up.is_empty():
		return n
	var m: PackedFloat32Array = VfxDash.marks(l.plan)
	var lane: Color = VfxPress.lane_of(S, l.slot)
	for i in up:
		if not k.has(i):
			var s: Dictionary = k["wait"] if (i == 0 and k.has("wait")) else _snapshot(host, l.slot, a, cam_x, S, (dash.ticks_back(l, m[i]) if i > 0 else -1))
			if s.is_empty():
				continue
			var c2: Dictionary = s.duplicate()
			c2["at"] = VfxDash.point_at(l, m[i])
			k[i] = c2
		var snap: Dictionary = k[i]
		var at: Vector3 = snap["at"]
		var base: Vector3 = Vector3(SimWrap.sdx(cam_x, SimWrap.wrap(at.x)), at.y, at.z) + (snap["off"] as Vector3)
		var col: Color = lane.darkened(VfxDash.p("copy_dark") + VfxDash.p("older_dark") * float(maxi(m.size() - 1 - i, 0)))
		col.a = 1.0
		var z: float = base.z - VfxDash.p("keep_back") - 0.4 * float(m.size() - 1 - i)
		var seg: PackedVector4Array = snap["seg"]
		var rad: PackedFloat32Array = snap["rad"]
		for j in range(seg.size()):
			var pa := Vector2(base.x + seg[j].x, base.y + seg[j].y)
			var pb := Vector2(base.x + seg[j].z, base.y + seg[j].w)
			var r: float = rad[j]
			n = _disc(n, pa, r, z, col)
			n = _disc(n, pb, r, z, col)
			n = _wedge(n, pa, pb, 2.0 * r, 2.0 * r, z, col)
		copies_drawn += 1
	return n


func _tracer(n: int, S: SimState, hub: VfxHub, dash: VfxDash, l: VfxDash.Leg, host, a: float, cam_x: float, minpx: float) -> int:
	var span: PackedFloat32Array = dash.tracer_span(l, hub.reduced_motion)
	if span.is_empty():
		return n
	var t0: float = span[0]
	var t1: float = span[1]
	if t1 - t0 < 1.0:
		return n
	var cuts := PackedFloat32Array([t0])
	for d in l.run:
		if d > t0 and d < t1:
			cuts.append(d)
	cuts.append(t1)
	var lane: Color = VfxPress.lane_of(S, l.slot)
	lane.a = 1.0
	var core: Color = lane.lightened(VfxDash.p("tracer_lighten"))
	var wide: float = maxf(VfxDash.p("tracer_w"), minpx * 3.0)
	var thin: float = maxf(VfxDash.p("tracer_tail_w"), minpx)
	var rise: float = VfxDash.p("tracer_y")
	var x0: float = l.path[0].x
	var shift: float = SimWrap.sdx(cam_x, x0) - x0      # from the path's unwrapped x to this view's
	var prev := Vector2.ZERO
	var pw: float = 0.0
	var pz: float = 0.0
	for i in range(cuts.size()):
		var q: Vector3 = VfxDash.point_at(l, cuts[i])
		var at := Vector2(q.x + shift, q.y + rise)
		var w: float = lerpf(thin, wide, clampf((cuts[i] - t0) / (t1 - t0), 0.0, 1.0))
		var z: float = q.z - VfxDash.p("keep_back") + 2.0
		if i > 0:
			n = _wedge(n, prev, at, pw, w, pz, lane)
			n = _wedge(n, prev, at, pw * VfxDash.p("tracer_core"), w * VfxDash.p("tracer_core"), pz + 0.3, core)
		prev = at
		pw = w
		pz = z
	tracers_drawn += 1
	return n


## The full pick's own pieces for one leg (dash.gd, docs/vfx/speed-pick.md): the pose smeared back along the flight, the speed lines running with it, and the two bursts.
func _full(n: int, S: SimState, hub: VfxHub, dash: VfxDash, l: VfxDash.Leg, host, a: float, cam_x: float, minpx: float) -> int:
	var lane: Color = VfxPress.lane_of(S, l.slot)
	lane.a = 1.0
	if l.state == "fly" or dash.lines_up(l):
		var sm: Dictionary = dash.smear(l)
		var ln: float = float(sm["len"])
		var dir: Vector2 = sm["dir"]
		if ln <= 0.0 and dash.lines_up(l):
			var mv: Vector2 = dash.heading(l)      # the lines need only the way it is going, not a smear long enough to draw
			ln = 0.0
			dir = mv
		var snap: Dictionary = _snapshot(host, l.slot, a, cam_x) if (ln > 0.0 or dash.lines_up(l)) else {}
		if not snap.is_empty():
			var anchor: Vector3 = snap["anchor"]
			if ln > 0.0:
				n = _smear(n, lane, snap, anchor, dir, ln)
			if dash.lines_up(l) and dir != Vector2.ZERO:
				n = _lines(n, lane, anchor, dir, l.age, minpx)
	var t0: int = dash.burst(l, 0)
	if t0 >= 0:
		n = _burst(n, lane, l, 0, t0, cam_x, minpx)
	var t1: int = _land_tick(S, l, dash.burst(l, 1)) if (dash.full_on and dash.burst_on and l.kind != "threat") else -1
	if t1 >= 0:
		n = _burst(n, lane, l, 1, t1, cam_x, minpx)
	return n


## The body's limbs swept back along the heading: from each end and the middle of every capsule, a hard wedge back to a tail a little narrower. Solid, in the fighter's colour a step darker, behind the body, which is drawn whole on top.
func _smear(n: int, lane: Color, snap: Dictionary, anchor: Vector3, h: Vector2, ln: float) -> int:
	var seg: PackedVector4Array = snap["seg"]
	var rad: PackedFloat32Array = snap["rad"]
	var col: Color = lane.darkened(VfxDash.fp("smear_dark"))
	col.a = 1.0
	var z: float = anchor.z - VfxDash.p("keep_back") + 0.5
	var bk: Vector2 = -h * ln
	var taper: float = VfxDash.fp("smear_taper")
	for j in range(seg.size()):
		var pa := Vector2(anchor.x + seg[j].x, anchor.y + seg[j].y)
		var pb := Vector2(anchor.x + seg[j].z, anchor.y + seg[j].w)
		var w: float = 2.0 * rad[j]
		for q in [pa, (pa + pb) * 0.5, pb]:
			n = _wedge(n, q + bk, q, w * taper, w, z, col)
	smears_drawn += 1
	return n


const LINE_ACROSS: Array = [-0.9, 0.35, -0.3, 0.8, -0.65, 0.1, 0.55, -0.15]
const LINE_LEN: Array = [0.7, 0.4, 1.0, 0.55, 0.85, 0.3, 0.95, 0.6]
const LINE_PHASE: Array = [0.0, 0.37, 0.71, 0.13, 0.53, 0.89, 0.29, 0.61]


## A few hard thin lines behind the body, along the way it is going, each one stepping on a little every tick so they read as running with it. Fixed offsets, no random numbers.
func _lines(n: int, lane: Color, anchor: Vector3, h: Vector2, age: int, minpx: float) -> int:
	var col: Color = lane.darkened(VfxDash.fp("line_dark"))
	col.a = 1.0
	var z: float = anchor.z - VfxDash.p("keep_back") - 1.0
	var perp := Vector2(-h.y, h.x)
	var spread: float = VfxDash.fp("line_spread_bh") * VfxLook.BH
	var lo: float = VfxDash.fp("line_min_bh") * VfxLook.BH
	var hi: float = VfxDash.fp("line_max_bh") * VfxLook.BH
	var w: float = maxf(VfxDash.fp("line_w"), minpx * 1.5)
	var cnt: int = clampi(int(VfxDash.fp("lines")), 0, LINE_ACROSS.size())
	for k in range(cnt):
		var run: float = fposmod(float(age) * 0.9 + float(LINE_PHASE[k]), 1.0) * 1.2 * VfxLook.BH
		var head: Vector2 = Vector2(anchor.x, anchor.y) - h * (0.5 * VfxLook.BH + run) + perp * (float(LINE_ACROSS[k]) * spread)
		var tail: Vector2 = head - h * lerpf(lo, hi, float(LINE_LEN[k]))
		n = _wedge(n, tail, head, 0.0, w, z, col)
		lines_drawn += 1
	return n


## A small hard-edged burst: one thin ring and a ring of short rays, grown over `burst_ticks` ticks and gone in a step (no fade). at 0 where he left, 1 at the contact.
func _burst(n: int, lane: Color, l: VfxDash.Leg, at: int, t: int, cam_x: float, minpx: float) -> int:
	var pt: Vector3 = l.path[0] if at == 0 else l.path[l.path.size() - 1]
	var c := Vector2(SimWrap.sdx(cam_x, SimWrap.wrap(pt.x)), pt.y + VfxDash.fp("burst_y"))
	var z: float = pt.z - VfxDash.p("keep_back") + 1.0
	var col: Color = lane.darkened(VfxDash.fp("burst_dark"))
	col.a = 1.0
	var steps: float = maxf(VfxDash.fp("burst_ticks"), 1.0)
	var g: float = lerpf(0.55, 1.0, clampf(float(t) / maxf(steps - 1.0, 1.0), 0.0, 1.0))
	var r: float = VfxDash.fp("burst_r_bh") * VfxLook.BH * g
	n = _put(n, c, Vector2(1.0, 0.0), 2.0 * r, 2.0 * r, z, col, VfxDash.fp("burst_ring"), 0.0, 1.0)
	var rays: int = clampi(int(VfxDash.fp("burst_rays")), 0, 16)
	var w: float = maxf(VfxDash.fp("burst_ray_w"), minpx * 2.0)
	for k in range(rays):
		var ang: float = TAU * (float(k) + 0.5) / float(maxi(rays, 1))
		var d := Vector2(cos(ang), sin(ang))
		n = _wedge(n, c + d * (r * 0.5), c + d * (r * 1.25), w, w * 0.15, z + 0.2, col)
	bursts_drawn += 1
	return n


func _threat(n: int, S: SimState, dash: VfxDash, l: VfxDash.Leg, cam_x: float, minpx: float) -> int:
	if not dash.threat_on or l.f == null or l.at_slot < 0 or l.at_slot >= S.fighters.size():
		return n
	var ends: Array = dash.threat_ends(S, l)
	var head: Vector3 = ends[1]
	var tail: Vector3 = ends[0]
	var hx: float = SimWrap.sdx(cam_x, SimWrap.wrap(head.x))
	var rise: float = VfxDash.p("threat_y")
	var ph := Vector2(hx, head.y + rise)
	var pt := Vector2(hx + (tail.x - head.x), tail.y + rise)
	var col: Color = RenderLook.col(String(l.f.aura))
	col.a = 1.0
	if VfxBeamLook.soft_on(_soft_reduced):
		col = VfxBeamLook.at_lum(col, VfxBeamLook.soft("spike_lum"))
	var z: float = head.z - VfxDash.p("keep_back")
	var w: float = maxf(VfxDash.p("threat_w"), minpx * 3.0)
	var w0: float = maxf(VfxDash.p("threat_tail_w"), minpx)
	n = _wedge(n, pt, ph, w0, w, z, col)
	n = _wedge(n, pt, ph, w0 * VfxDash.p("tracer_core"), w * VfxDash.p("tracer_core"), z + 0.3, col.lightened(VfxDash.p("tracer_lighten")))
	threats_drawn += 1
	return n


func _disc(n: int, c: Vector2, r: float, z: float, col: Color) -> int:
	return _put(n, c, Vector2(1.0, 0.0), 2.0 * r, 2.0 * r, z, col, 1.0, 0.0, SHAPE_DISC_FULL)


## A hard wedge from a to b, w0 wide at a and w1 at b.
func _wedge(n: int, a: Vector2, b: Vector2, w0: float, w1: float, z: float, col: Color) -> int:
	var d: Vector2 = b - a
	var ln: float = d.length()
	if ln < 0.01:
		return n
	var w: float = maxf(maxf(w0, w1), 0.01)
	return _put(n, (a + b) * 0.5, d / ln, ln, w, z, col, w1 / w, w0 / w, SHAPE_WEDGE)


func _put(n: int, c: Vector2, dir: Vector2, l: float, w: float, z: float, col: Color, cx: float, cy: float, shape: float) -> int:
	if n >= CAP:
		return n
	var o: int = n * STRIDE
	_buf[o] = dir.x * l
	_buf[o + 1] = -dir.y * w
	_buf[o + 2] = 0.0
	_buf[o + 3] = c.x
	_buf[o + 4] = dir.y * l
	_buf[o + 5] = dir.x * w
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
	_buf[o + 16] = cx
	_buf[o + 17] = cy
	_buf[o + 18] = shape
	_buf[o + 19] = 0.0
	return n + 1
