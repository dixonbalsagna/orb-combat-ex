class_name VfxLayer
extends Node3D
## One pane's VFX (docs/vfx/plan.md section 5): motion trails, ground cracks, and the destruction effects (holes in
## facades, shrapnel, collapse dust). It is a child of a PaneWorld ("Vfx"), so it draws in that pane's world with that
## pane's camera. The hub (host.vfx: the history and the effects' state) is shared by every pane; main sets `hub`
## before the pane builds. The layer only reads: update() draws, it never steps anything (the one thing it does for the
## hub is build a queued crack mesh, which is drawing work). It finds its pane's curvature state and the planet's ground
## field itself, through its parent, so the hooks in Rendering stay three lines.

var hub: VfxHub
var trail_view := VfxTrailView.new()
var transform_view := VfxTransformView.new()
var energy_view := VfxEnergyView.new()      # L3: a looked fighter's aura (look/energy_view.gd; empty with the switch off)
var burst_view := VfxBurstView.new()        # a beam struggle's burst: its core (burst_view.gd)
var collapse_view := VfxCollapseView.new()  # a fallen building's chunks and dust (collapse_view.gd)
var dash_view := VfxDashView.new()          # the record a fast move leaves (dash_view.gd): copies of the body, tracers
var rocks_view := VfxRocksView.new()
var skid_view = VfxSkidView.new() if VfxSkidSteps.on() else null
var lips_view = VfxLipsView.new() if VfxLips.on() else null
var plough_view = VfxPloughView.new() if VfxPlough.on() else null
var crack_view := VfxCrackView.new()
var hole_view := VfxHoleView.new()
var shard_view := VfxShardView.new()
var vapour_view: VfxVapourView = VfxVapourView.new() if VfxVapour.on() else null
var stat_update_usec: int = 0      # time spent in update(), for the bench and the budget table
var stat_update_n: int = 0
var stat_update_max: int = 0


func _init() -> void:
	name = "Vfx"
	crack_view.name = "Cracks"
	hole_view.name = "Holes"
	shard_view.name = "Shards"
	trail_view.name = "Trails"
	transform_view.name = "Transform"
	rocks_view.name = "Rocks"
	add_child(crack_view)
	add_child(hole_view)
	add_child(shard_view)
	add_child(trail_view)
	add_child(transform_view)
	energy_view.name = "Energy"
	add_child(energy_view)
	dash_view.name = "Dash"
	add_child(dash_view)
	burst_view.name = "Burst"
	add_child(burst_view)
	collapse_view.name = "Collapse"
	add_child(collapse_view)
	add_child(rocks_view)
	if skid_view != null:
		add_child(skid_view)
	if lips_view != null:
		add_child(lips_view)
	if plough_view != null:
		add_child(plough_view)
	if vapour_view != null:
		add_child(vapour_view)


## A new match (PaneWorld.build, after the planet has built): nothing kept between matches on the drawing side. The
## pane's material state and the planet's ground field are picked up from the parent pane (untyped on purpose: the pane
## class refers to this one).
func build(_S: SimState) -> void:
	crack_view.clear()
	dash_view.clear()
	collapse_view.clear()
	if skid_view != null:
		skid_view.clear()
	if lips_view != null:
		lips_view.clear()
	if plough_view != null:
		plough_view.clear()
	if vapour_view != null:
		vapour_view.clear()
	trail_view.visible = true
	var pw = get_parent()
	if pw != null and pw.get("mats") != null and pw.get("planet") != null:
		crack_view.attach(pw.mats, pw.planet.ground)


## Draw this pane's frame. cam_x: this pane's wrapped camera x; zoom: its pixels per unit at the fighter plane;
## vw: the pane's width in pixels.
func update(host: SimHost, a: float, cam_x: float, zoom: float, vw: float) -> void:
	var t0: int = Time.get_ticks_usec()
	_update(host, a, cam_x, zoom, vw)
	var dt_us: int = Time.get_ticks_usec() - t0
	stat_update_usec += dt_us
	stat_update_n += 1
	stat_update_max = maxi(stat_update_max, dt_us)


var _host: SimHost = null


## The height of the ground as this pane draws it (Rendering's ground_drawn), for what stands on the ground beside or under the line.
func _floor(x: float, z: float) -> float:
	return VfxGround.height(_host.S, get_parent(), x, z)


func _update(host: SimHost, a: float, cam_x: float, zoom: float, vw: float) -> void:
	_host = host
	if hub != null and get_parent() != null and get_parent().has_method("ground_drawn"):
		hub.debris.ground_of = _floor
	if hub == null or not hub.enabled:
		trail_view.visible = false
		transform_view.visible = false
		rocks_view.visible = false
		energy_view.visible = false
		dash_view.visible = false
		burst_view.visible = false
		collapse_view.visible = false
		crack_view.visible = false
		hole_view.visible = false
		shard_view.visible = false
		return
	trail_view.visible = true
	energy_view.visible = true
	energy_view.update(host, a, get_parent() as PaneWorld)
	crack_view.visible = hub.cracks_enabled
	hole_view.visible = hub.destruction_enabled or hub.meet.on
	shard_view.visible = hub.reduced_flashing or hub.meet.on or hub.destruction_enabled or hub.cracks_enabled or hub.embers_enabled or hub.water_enabled or hub.react_enabled or hub.blast_enabled
	var half_w: float = vw * 0.5 / maxf(zoom, 1e-6)
	if hub.cracks_enabled:
		crack_view.update(hub, host.S, cam_x, half_w, zoom)
	if hub.destruction_enabled or hub.meet.on:
		hole_view.update(hub, cam_x, half_w)
	if hub.reduced_flashing or hub.meet.on or hub.destruction_enabled or hub.cracks_enabled or hub.embers_enabled or hub.water_enabled or hub.react_enabled or hub.blast_enabled:
		shard_view.update(hub, cam_x, zoom, half_w)
	var pw = get_parent()
	if pw != null and pw.get("cam_rig") != null:
		trail_view.cam_dist = pw.cam_rig.dist   # the camera's distance to the fighter plane (position.z is not once the camera pitches)
	trail_view.update(hub, host, a, cam_x, zoom, half_w)
	burst_view.visible = true
	burst_view.update(hub, cam_x, half_w, a)
	collapse_view.visible = hub.collapse_on
	if hub.collapse_on:
		collapse_view.update(hub, cam_x, half_w)
	dash_view.visible = true
	dash_view.update(hub, host, a, cam_x, zoom, half_w, pw as PaneWorld)
	if skid_view != null and hub.skid != null:
		skid_view.update(hub.skid, host.S, cam_x, half_w, pw as PaneWorld)
	if lips_view != null and hub.lips != null:
		lips_view.update(hub.lips, host.S, cam_x, half_w, pw as PaneWorld)
	if vapour_view != null and hub.vapour != null:
		vapour_view.update(hub, cam_x, half_w, pw)
	if plough_view != null and hub.plough != null:
		plough_view.calm = hub.reduced_flashing
		plough_view.update(hub.plough, host.S, cam_x, half_w, pw as PaneWorld, host, a)
	rocks_view.visible = hub.rocks_enabled
	if hub.rocks_enabled:
		rocks_view.update(hub, host, a, cam_x, half_w)
	transform_view.visible = hub.transform_enabled
	if hub.transform_enabled:
		_body_lifts(pw as PaneWorld)
		transform_view.update(hub, host, a, cam_x, zoom, half_w)


## How far this pane draws each player's body above the sim's height: the lift onto its drawn ground (PaneWorld's `sag`, which on the strip ground also holds the planet's bend, taken out here: the effect's shader bends on its own).
func _body_lifts(pw: PaneWorld) -> void:
	for i in range(transform_view.lift.size()):
		var up: float = 0.0
		if pw != null and i < pw.fighter_views.size():
			var v: FighterView = pw.fighter_views[i]
			up = pw.mats.sag(v.position.x, v.depth) - v.sag
		transform_view.lift[i] = up
