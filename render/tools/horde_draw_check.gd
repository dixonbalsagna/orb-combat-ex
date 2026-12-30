extends SceneTree
## Horde draw check (docs/rendering/pending/horde-draw/; Simulation's horde-first-size): the game's main scene, headless, plays horde matches with a
## pad on the human seats (a light every 8 ticks, a heavy every 50th) and reads what the first pane draws every frame:
## 1. away: an away body (SimHost.away) is not drawn, nor its shadow; every body in the run is drawn;
## 2. no in-between: no body in the run is drawn at the parked height, or further than HORDE_JUMP_Y from where the sim has it (on its way from the
##    parked place); a body launched high is drawn where it flies;
## 3. fresh: a new body in a slot (an arrival) carries none of the last body's damage marks, and is drawn with its own solve (Animation's horde_fresh);
## 4. fallen: with two players, pictures are drawn; one taken away is off the screen; and, with both seats standing and pressing (the most that pile
##    up in one place), none is taken while in view (the pool's fallen_stolen; HORDE_FALLEN_MAX is 64; 46 at most were in view, over eleven seeds). Alone, the camera still
##    frames the empty seat parked straight up until Camera's horde part, so the ground is off the screen and no picture is asked for. A picture
##    that has settled lies in Animation's lying pose (RenderAnim.lying_pose) on an upright pivot; with the horde poses off, laid on its side.
##    A body on the screen in the frame before its knock-out has its picture in the frame of it. How many the match itself knocks out in view is the fight's
##    affair (the aimed finisher sends most of them out of the picture: 13 in 900 ticks, none in view), so the run with the horde poses off has one body put down
##    beside the first seat, on ground that's in the picture, into the host's own list: the pane takes it, draws it and keeps it by its own rules;
## 5. the warm-up: every shader the horde's bodies and pictures draw is one a plain match draws, or one RenderWarmup draws at boot;
## 6. switch off: a match without the horde (named a Versus match: in Orb's full state one that names no mode is a Pile-On) builds no pictures
##    and has no away body.
## Runs: alone (seat 2 empty, away) for 2,400 ticks; two players for 1,800 ticks, seat 2 leaving at 600 and back at 1,000; two players with the
## horde poses off (RenderAnim.horde_poses, as --no-horde-poses) for 900 ticks; two players on match seed 7 for 900 ticks and on till three pictures have lain down (5,400 at the most), both seats throughout (of the
## eleven seeds read over whole runs, the most fallen pictures in view at once: 46, at tick 634).
## 7. item 15 (Orb's playtest; Game Design's rulings-2026-12-20 section 2): a body taken away in the air flies on from its last speed, not
##    straight down, and lies where it meets the ground; through a 90-degree turn of the course its picture lies on the ground at the same
##    planet point (a fall laid into the host's list, as the horde's own are).
## 8. off the top: a body taken away in the air over the top of the picture, still rising (a fall laid into the host's list, the real frames), is drawn whenever its arc is in the picture, until it lies.
## 9. a real finish straight up (Encounter's DirFinish; only where the data has it on): at tier 1 with a tap, at tier 4 with a full charge, and one from so high that the match counts the body down while it's still in the
##    air. From the blow until it lies, it's drawn in every frame its place is in the picture, by its own view or its fallen picture, and it never jumps from one to the other.
##   godot --headless --path . --script res://render/tools/horde_draw_check.gd
## --in-the-air: rows 8 and 9 alone.
## --pool=N: row 10 alone, with N bodies laid; with 70 it must fail, for more lie in view than the pool holds.
## --none-drawn: every fallen picture is taken away again before it's read: the fallen rows of the runs with two players must fail.
## Exits 0 when every check passes; the last line is "HORDE DRAW: N check(s) failed".

var main: Node
var fails: Dictionary = {}
var checks: int = 0
var notes: Array = []
var detail: Array = []
const LAY_FROM: int = 240            # the run with a body put down: from this tick on, as soon as the ground beside the first seat is in the picture ...
const DOWN_FROM: int = 120           # ... which it is once the players have come down to it: they fight well over it, and no body was ever put down until they did
const LAY_EDGE: float = 0.1          # ... this share of the picture inside its edge
var none_drawn: bool = false


func _initialize() -> void:
	none_drawn = OS.get_cmdline_user_args().has("--none-drawn")
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails[what] = int(fails.get(what, 0)) + 1


func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	if t % 50 == 0:
		i.heavy = true
	elif t % 8 == 0:
		i.light = true
	return i


## A player on the way down to the ground, and staying there.
func _to_ground() -> SimIntent:
	var i := SimIntent.new()
	i.my = -1.0
	return i


## The shaders drawn under the pane's fighters (the bodies' passes, and the pictures'), into out.
static func _shaders(n: Node, out: Dictionary) -> void:
	if n is GeometryInstance3D and (n as Node3D).is_visible_in_tree():
		var m: Material = (n as GeometryInstance3D).material_override
		while m != null:
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				out[(m as ShaderMaterial).shader.resource_path] = true
			m = m.next_pass
	for c in n.get_children():
		_shaders(c, out)


## Whether a fallen picture lies as it should: with the horde poses on, Animation's settled lying pose (lie, RenderAnim.lying_pose(); every bone but
## the fingers, and the hips) on an upright pivot; with them off, a pose laid on its side.
static func _lies_as(fv: FighterView, lie: AnimPose) -> bool:
	if lie == null:
		return absf(absf(fv.pivot.rotation.z) - PI * 0.5) < 1.0e-4
	if fv.pivot.rotation.length() > 1.0e-6 or absf(fv.pivot.position.y - FighterView.PIVOT_Y) > 1.0e-4:
		return false
	var sk: Skeleton3D = fv.anim_body.skel
	for i in range(AnimRig.N):
		if i != int(AnimRig.index["fingers_l"]) and i != int(AnimRig.index["fingers_r"]) and sk.get_bone_pose_rotation(i).angle_to(lie.q[i]) > 1.0e-3:
			return false
	return sk.get_bone_pose_position(1).is_equal_approx(AnimRig.rest_local[1] + lie.hips)


## Whether a place is on the first pane's screen, `edge` of the screen's width and height inside it.
func _in_view(p: Vector3, edge: float) -> bool:
	var vp: Vector2 = main.pane.get_viewport().get_visible_rect().size
	return not main.pane.cam_rig.is_position_behind(p) and Rect2(edge * vp, (1.0 - 2.0 * edge) * vp).has_point(main.pane.cam_rig.unproject_position(p))


## The pool's picture of a fall at line x and depth z, or -1.
func _picture_of(x: float, z: float) -> int:
	for j in range(main.pane._fallen_at.size()):
		var at: Array = main.pane._fallen_at[j]
		if not at.is_empty() and absf(SimWrap.sdx(float(at[0]), x)) < 0.01 and absf(float(at[3]) - z) < 0.01:
			return j
	return -1


func _play(name: String, ticks: int, two: bool, leave: int, back: int, seen: Dictionary, poses: bool = true, match_seed: int = 4, lay: bool = false, want: int = 0, most: int = 0) -> void:   # want: it goes on past `ticks` till so many pictures have lain in their pose, to `most` ticks at the most
	RenderAnim.horde_poses = poses
	main.start_match(match_seed, {"p1": false, "p2": not two}, {"horde": true})
	var lie: AnimPose = RenderAnim.lying_pose()
	_ok((lie != null) == poses, "%s: Animation's lying pose there with the horde poses on, and not with them off" % name)
	var lie_rows: int = 0
	var moved: int = 0
	var host: SimHost = main.host
	var S: SimState = host.S
	var pw: PaneWorld = main.pane
	_ok(S.hordeOn and S.fighters.size() == SimHorde.placeEnd() + SimHorde.flights(S), "%s: a horde match of its slots (%d: the places, and the fall flight's when its switch is on)" % [name, S.fighters.size()])
	_ok(pw.fallen_views.size() == RenderLook.HORDE_FALLEN_MAX, "%s: the pane built its %d fallen pictures" % [name, RenderLook.HORDE_FALLEN_MAX])
	var shown: Dictionary = {}      # a fall's time -> drawn at least once
	var was_vis: Array = []
	was_vis.resize(pw.fallen_views.size())
	was_vis.fill(false)
	var fresh_seen: PackedInt32Array = host.horde_fresh.duplicate()
	var falls0: int = host.fallen_seq
	var away_frames: int = 0
	var live_frames: int = 0
	var max_shown: int = 0
	var high_frames: int = 0
	var cam_y: Array = []
	var laid_at: int = 0
	var laid: Array = []            # the body put down: [its place in the pool, frames drawn, of them in its lying pose]
	var on_was := PackedByteArray()  # the bodies on the screen in the frame before
	on_was.resize(S.fighters.size())
	var fell: int = host.fallen_seq   # the last fall read
	var fell_in_view: int = 0
	var lain: Dictionary = {}         # the falls whose picture was read in its lying pose
	for t in range(maxi(ticks, most)):
		if t >= ticks and lain.size() >= want:
			break
		if t == leave:
			host.toggle_ai(1)
		if t == back:
			host.toggle_ai(1)
		host.film_in = [_pad(t), _pad(t + 4) if S.fighters[1].ai == null else null]
		if lay and t >= DOWN_FROM and (laid.is_empty() or t < laid_at + 60):
			host.film_in = [_to_ground(), _to_ground()]
		var put: Array = []
		if lay and laid.is_empty() and t >= LAY_FROM and pw.shadows[0].visible and _in_view(pw.shadows[0].global_position, LAY_EDGE):
			var p0 = S.fighters[0]
			put = [SimWrap.wrap(float(p0.x) + 60.0), float(p0.z)]
			host.fallen_seq += 1
			host.fallen.append([host.fallen_seq, mini(2, pw.fighter_views.size() - 1), put[0], maxf(WorldTerrain.groundY(S, put[0], put[1]), WorldWater.surfaceAt(S, put[0])), put[1], 0.0, 1.0, "dropped", 0.0, 0.0, 0.0])
			fell = host.fallen_seq   # (the rows of the match's own falls leave it out)
			falls0 += 1
		main.frame(1.0 / 60.0)
		if none_drawn:
			for j in range(pw.fallen_views.size()):
				pw.fallen_views[j].visible = false
				pw._fallen_at[j] = []
		if not put.is_empty():
			laid = [_picture_of(put[0], put[1]), 0, 0]
			laid_at = t
			_ok(int(laid[0]) >= 0, "%s: the body put down in view has a picture" % name)
		for e in host.fallen:
			if int(e[0]) > fell:
				fell = int(e[0])
				if int(e[1]) < on_was.size() and on_was[int(e[1])] == 1:
					fell_in_view += 1
					var j: int = _picture_of(float(e[2]), float(e[4]))
					_ok(j >= 0, "%s: a body knocked out on the screen has a picture" % name)
					if j < 0 and detail.size() < 6:
						detail.append("%s tick %d: slot %d knocked out on the screen (%s), no picture: %.0f over the ground, depth %.0f" % [name, host.ticks, int(e[1]), e[7], float(e[3]) - WorldTerrain.groundY(S, float(e[2]), float(e[4])), float(e[4])])
		for i in range(S.fighters.size()):
			on_was[i] = 1 if pw.fighter_views[i].visible and _in_view(pw.fighter_views[i].global_position + Vector3(0.0, 0.5 * FighterView.HEIGHT, 0.0), 0.02) else 0
		if S.horde.over != 0:
			notes.append("%s: the run ended at tick %d (%s)" % [name, host.ticks, ["", "cleared", "down", "time"][S.horde.over]])
			break
		for i in range(S.fighters.size()):
			var v: FighterView = pw.fighter_views[i]
			if host.away(i):
				away_frames += 1
				_ok(not v.visible and not pw.shadows[i].visible, "%s: an away body or its shadow drawn" % name)
			else:
				live_frames += 1
				_ok(v.visible, "%s: a body in the run not drawn" % name)
				var f = S.fighters[i]
				var drawn_y: float = host.fighter_pose(i, host.alpha()).y
				var parked: float = SimHorde.parkBh * SimHorde.BH_UNITS
				var bad: bool = absf(drawn_y - parked) < 1.0 or absf(drawn_y - float(f.y)) > RenderLook.HORDE_JUMP_Y
				_ok(not bad, "%s: a body drawn at the parked height or on its way" % name)
				if bad and detail.size() < 6:
					detail.append("%s tick %d slot %d kind %d phase %d state %s: sim y %.0f, drawn y %.0f" % [name, host.ticks, i, f.hd.kind, f.hd.phase, f.state, f.y, drawn_y])
				if float(f.y) > RenderLook.HORDE_JUMP_Y:
					high_frames += 1
				_shaders(v, seen)
			if i < host.horde_fresh.size() and host.horde_fresh[i] != fresh_seen[i]:
				fresh_seen[i] = host.horde_fresh[i]
				_ok(v._dmg_worst == [0, 0, 0, 0], "%s: a new body drawn with the last body's marks" % name)
				if v.anim_body != null and not host.away(i):
					_ok(v.anim_body.applied_version == RenderAnim.fighter(S, S.fighters[i]).version, "%s: a new body drawn with a solve other than its own" % name)
		var n_vis: int = 0
		for j in range(pw.fallen_views.size()):
			var fv: FighterView = pw.fallen_views[j]
			var at: Array = pw._fallen_at[j]
			if fv.visible:
				n_vis += 1
				_ok(not at.is_empty(), "%s: a picture drawn with nothing to show" % name)
				shown[float(at[4])] = true
				var is_laid: bool = not laid.is_empty() and j == int(laid[0])
				if is_laid:
					laid[1] += 1
				_shaders(fv, seen)
				if at.size() > 5 and bool(at[5]):
					moved += 1   # a light's body still going limp
				else:
					lie_rows += 1
					lain[float(at[4])] = true
					if is_laid:
						laid[2] += 1
					_ok(_lies_as(fv, lie), "%s: a fallen picture not in its lying pose" % name)
			elif was_vis[j]:
				if not laid.is_empty() and j == int(laid[0]):
					laid[0] = -1   # gone: the place in the pool is the next fall's
				# taken away this frame: nothing of it may be on the screen
				var c: Vector3 = fv.pivot.global_position
				var vp: Vector2 = pw.get_viewport().get_visible_rect().size
				var on: bool = false
				for p in [c, c + Vector3(54, 0, 0), c - Vector3(54, 0, 0)]:
					if not pw.cam_rig.is_position_behind(p) and Rect2(Vector2.ZERO, vp).has_point(pw.cam_rig.unproject_position(p)):
						on = true
				_ok(not on, "%s: a picture taken away while on the screen" % name)
			was_vis[j] = fv.visible
		max_shown = maxi(max_shown, n_vis)
		cam_y.append(host.camera(1.0).y)
	cam_y.sort()
	var falls: int = host.fallen_seq - falls0
	notes.append("%s: %d ticks, %d knock-outs, %d pictures drawn, at most %d at once (a pool of %d), %d taken in view; away body-frames %d, in the run %d (%d of them over %d up, flying); the camera's height, middle %.0f" % [name, host.ticks, falls, shown.size(), max_shown, RenderLook.HORDE_FALLEN_MAX, pw.fallen_stolen, away_frames, live_frames, high_frames, int(RenderLook.HORDE_JUMP_Y), float(cam_y[cam_y.size() / 2]) if not cam_y.is_empty() else NAN])
	_ok(falls >= 5, "%s: at least five knock-outs to read (got %d)" % [name, falls])
	if two:   # alone, the camera still frames the empty seat parked straight up (Camera's horde part), so the fight's ground is off the screen
		_ok(shown.size() >= 1, "%s: a fallen picture drawn" % name)
		_ok(pw.fallen_stolen == 0, "%s: no picture taken while in view (%d)" % [name, pw.fallen_stolen])
	_ok(away_frames > 0 and live_frames > 0, "%s: both away and live bodies were read" % name)
	if two:
		notes.append("%s: picture-frames read for the lying pose %d (of %d pictures), going limp %d" % [name, lie_rows, lain.size(), moved])
		if want > 0:
			_ok(lain.size() >= want, "%s: too few cases, nothing said about the pose: %d pictures lay in it by tick %d (%d wanted, %d ticks at the most)" % [name, lain.size(), host.ticks, want, most])
		_ok(lie_rows > 0, "%s: pictures read for the lying pose" % name)
		notes.append("%s: %d of the match's own knock-outs on the screen%s" % [name, fell_in_view, ", and one body put down in view: drawn in %d frames, in %d of them settled" % [laid[1], laid[2]] if not laid.is_empty() else ""])
	if lay:
		_ok(not laid.is_empty() and int(laid[1]) >= 30 and int(laid[2]) >= 1, "%s: the body put down in view is drawn for half a second or more, and settles" % name)
	RenderAnim.horde_poses = true


## 7. item 15: a fall laid into the host's list in the air, 150 over the ground, going 600 a second along the line; the pane draws it by its own
## rule (_draw_fallen) on the row's clock, with a screen wide enough that it isn't taken away (the camera of a running Pile-On frames fighters
## high over the ground). Then the course turns 90 degrees (the real frames), and the picture, laid again where it lay, is drawn on the line as it now is.
func _item15() -> void:
	RenderAnim.horde_poses = true
	main.start_match(4, {"p1": false, "p2": true}, {"horde": true})
	var tk: int = 0
	for t in range(1200):
		main.host.film_in = [_pad(tk), null]   # pressing, as the runs above do, so the sim plays
		main.frame(1.0 / 60.0)
		tk += 1
		if t >= 120 and not main.host.loading() and main._build_queue.is_empty() and main.host.ticks > 60:
			break
	var host: SimHost = main.host
	var S: SimState = host.S
	var pw: PaneWorld = main.pane
	var wide := Rect2(Vector2(-1.0e7, -1.0e7), Vector2(2.0e7, 2.0e7))
	var k: int = mini(2, pw.fighter_views.size() - 1)
	var x: float = SimWrap.wrap(pw.view_cam_x - 100.0)
	var z: float = 0.0
	var g0: float = maxf(WorldTerrain.groundY(S, x, z), WorldWater.surfaceAt(S, x))
	host.fallen_seq += 1
	host.fallen.append([host.fallen_seq, k, x, g0 + 150.0, z, 0.0, 1.0, "dropped", 600.0, 0.0, 0.0])
	var t0: float = float(host.ticks) * SimConst.DT
	pw._take_falls(host, t0, 1 << 62)
	var j: int = -1
	for q in range(pw._fallen_at.size()):
		var at0: Array = pw._fallen_at[q]
		if not at0.is_empty() and absf(float(at0[0]) - x) < 0.01 and absf(float(at0[3]) - z) < 0.01:
			j = q
	_ok(j >= 0, "item 15: the fall laid into the host's list is taken as a picture")
	if j < 0:
		return
	pw._draw_fallen(S, t0 + 0.25, pw.view_cam_x, wide)
	var at: Array = pw._fallen_at[j]
	var d1: Vector3 = at[11]
	var g1: float = maxf(WorldTerrain.groundY(S, d1.x, d1.z), WorldWater.surfaceAt(S, d1.x))
	var flew: float = SimWrap.sdx(x, d1.x)
	notes.append("item 15: a quarter of a second after the fall, %.0f along the line and %.0f over the ground" % [flew, d1.y - g1])
	_ok(at[10] == null and d1.y > g1 + 1.0 and flew > 0.8 * 600.0 * 0.25, "item 15: a body taken away in the air flies on, not straight down: %.0f along the line in a quarter of a second, %.0f over the ground" % [flew, d1.y - g1])
	for step in range(1, 31):
		pw._draw_fallen(S, t0 + 0.25 + 0.1 * float(step), pw.view_cam_x, wide)
	at = pw._fallen_at[j]
	var landed: bool = not at.is_empty() and at[10] is Vector3
	var d2: Vector3 = at[11] if landed else Vector3.ZERO
	var g2: float = maxf(WorldTerrain.groundY(S, d2.x, d2.z), WorldWater.surfaceAt(S, d2.x)) if landed else 0.0
	_ok(landed and absf(d2.y - g2) < 1.0, "item 15: it lies where it met the ground (%s)" % ("%.1f over it" % (d2.y - g2) if landed else "not landed"))
	if not landed:
		return
	var keep: Array = at.duplicate()
	var q0: Vector3 = at[10]
	var fr0: Array = pw._frame_now(S)
	SimSwing.ask(S, DirSwing.tipAsk(90.0, float(S.fighters[0].x)))
	var swung: bool = false
	for t in range(900):
		host.film_in = [_pad(tk), null]
		tk += 1
		main.frame(1.0 / 60.0)
		swung = swung or (S.swing != null and S.swing.active)
		if swung and not (S.swing != null and S.swing.active):
			break
	for t in range(10):
		host.film_in = [_pad(tk), null]
		tk += 1
		main.frame(1.0 / 60.0)
	var fr1: Array = pw._frame_now(S)
	var turned: float = rad_to_deg(acos(clampf((fr0[1] as Vector3).dot(fr1[1]), -1.0, 1.0))) if not fr0.is_empty() and not fr1.is_empty() else 0.0
	pw._fallen_at[j] = keep   # laid again as it lay (the real frames may have taken it away off the screen)
	pw._draw_fallen(S, float(host.ticks) * SimConst.DT, pw.view_cam_x, wide)
	var pl: Vector2 = pw._line_now(S, q0)
	var d3: Vector3 = pw._fallen_at[j][11]
	var dy: float = d3.y - maxf(WorldTerrain.groundY(S, d3.x, d3.z), WorldWater.surfaceAt(S, d3.x))
	var back: float = pw._planet_of(fr1, d3.x, d3.z).distance_to(q0) * float(SimField.R)
	notes.append("item 15: the course turned %.0f degrees; the picture is drawn %.2f units from its planet point, %.1f over the ground there, %.0f along the line from where it lay before" % [turned, back, dy, SimWrap.sdx(d2.x, d3.x)])
	_ok(swung and turned > 30.0 and back < 2.0 and absf(SimWrap.sdx(pl.x, d3.x)) < 1.0 and absf(pl.y - d3.z) < 1.0 and absf(dy) < 1.0, "item 15: through a turn of %.0f degrees its picture lies at the same planet point (%.2f units), on the ground there (%.1f over it)" % [turned, back, dy])


## 8. A body taken away over the top of the picture comes down again in plain sight. Its arc is worked out here, apart from the pane's: straight up at RISE a second from its place, at the sim's drop gravity.
## Tried again, up to four times, when the fight has walked off by the time it is down.
const RISE: float = 300.0
func _off_the_top() -> void:
	RenderAnim.horde_poses = true
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var host: SimHost = main.host
	var S: SimState = host.S
	var pw: PaneWorld = main.pane
	var tries: int = 0
	var off: int = 0       # frames its arc was off the picture
	var due: int = 0       # ... and well inside it, after it had been off
	var missing: int = 0
	var down: int = 0      # bodies that came to lie in the picture
	var said: String = ""
	var it: Array = []     # the one in the air: [its place in the pool, its planet point, the height it left at, the time, been off, x, z]
	for t in range(1500):
		host.film_in = [_pad(t), _pad(t + 4)] if t < DOWN_FROM else [_to_ground(), _to_ground()]
		var put: Array = []
		if it.is_empty() and tries < 4 and t >= LAY_FROM and pw.shadows[0].visible and _in_view(pw.shadows[0].global_position, LAY_EDGE):
			var x: float = SimWrap.wrap(float(S.fighters[0].x) + 60.0)
			var z: float = float(S.fighters[0].z)
			var foot: Vector3 = pw.shadows[0].global_position + Vector3(60.0, 0.0, 0.0)
			var up: float = 0.0
			while up < 6000.0 and _in_view(foot + Vector3(0.0, up, 0.0), -RenderLook.HORDE_FALLEN_PAD - 0.05):
				up += 25.0
			if up < 6000.0:
				put = [x, maxf(WorldTerrain.groundY(S, x, z), WorldWater.surfaceAt(S, x)) + up, z]
				host.fallen_seq += 1
				host.fallen.append([host.fallen_seq, mini(2, pw.fighter_views.size() - 1), x, put[1], z, 0.0, 1.0, "dropped", 0.0, RISE, 0.0])
				tries += 1
		var fr: Array = pw._frame_now(S)
		main.frame(1.0 / 60.0)
		if S.horde.over != 0:
			break
		if not put.is_empty():
			fr = pw._frame_now(S)
			it = [_picture_of(put[0], put[2]), pw._planet_of(fr, put[0], put[2]), put[1], float(host.ticks) * SimConst.DT, false, put[0], put[2]]
		if it.is_empty():
			continue
		var s: float = float(host.ticks) * SimConst.DT - float(it[3])
		var pl: Vector2 = pw._line_now(S, it[1])
		var g: float = maxf(WorldTerrain.groundY(S, pl.x, pl.y), WorldWater.surfaceAt(S, pl.x))
		var y: float = float(it[2]) + RISE * s - 0.5 * SimFighter.DROP_GRAV * s * s
		var lies: bool = y <= g
		var vx: float = SimWrap.sdx(pw.view_cam_x, pl.x)
		var p := Vector3(vx, maxf(y, g) - pw.mats.sag(vx, pl.y), pl.y)
		var j: int = _picture_of(it[5], it[6])
		var drawn: bool = j >= 0 and pw.fallen_views[j].visible
		if not _in_view(p, -RenderLook.HORDE_FALLEN_PAD):
			off += 1
			it[4] = true
			if lies:
				it = []   # it came down where nobody looks: taken away, as every one that lies out of view
			continue
		if it[4] and _in_view(p, 0.12):
			due += 1
			if not drawn:
				missing += 1
				if said == "":
					said = ", first at tick %d, %.0f over the ground%s" % [host.ticks, maxf(y, g) - g, ", lying" if lies else ", in the air"]
		if lies and s > 0.0 and _in_view(p, 0.12):
			down += 1
			it = []
	notes.append("off the top: %d bodies laid over the top of the picture, off it for %d frames, back in it for %d, %d of those not drawn; %d came to lie in it" % [tries, off, due, missing, down])
	_ok(off >= 5 and due >= 5 and down >= 1, "off the top: a body went over the top of the picture and came down in it (%d frames off, %d back, %d lay)" % [off, due, down])
	_ok(missing == 0, "off the top: it's drawn whenever it's back in the picture (%d of %d frames without it%s)" % [missing, due, said])


## 9. Seat 1 finishes an enemy straight up: [frames its place was off the picture, frames back in it, of those not drawn, the largest jump past its own speed, was it counted down in the air, did it come to lie].
const JUMP: float = 40.0
func _up_finish(name: String, tier: int, r: int, bh: float) -> Array:
	RenderAnim.horde_poses = true
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var host: SimHost = main.host
	var S: SimState = host.S
	var pw: PaneWorld = main.pane
	var got: Array = [0, 0, 0, 0.0, false, false]
	var k: int = -1
	var t1: int = 0
	var seq: int = 0
	var fall: Array = []          # the match's own fall of it, once it's counted down
	var on: Array = []            # ... [planet point it left at, when]
	var last: Vector3 = Vector3.INF
	var speed: float = 0.0
	for t in range(1500):
		host.film_in = [_pad(t), _pad(t + 4)] if t < DOWN_FROM else [_to_ground(), _to_ground()]
		if k < 0 and t >= LAY_FROM and pw.shadows[0].visible and _in_view(pw.shadows[0].global_position, LAY_EDGE):
			for i in range(SimHorde.seats, SimHorde.placeEnd()):
				var f = S.fighters[i]
				if not host.away(i) and f.hd.kind != 0 and f.hd.phase != 6 and f.state != "launched" and absf(float(f.z) - float(S.fighters[0].z)) < 200.0:
					k = i
					break
			if k >= 0:
				var A = S.fighters[0]
				var M = S.fighters[k]
				A.tier = tier
				A.ki = 100.0
				M.x = SimWrap.wrap(float(A.x) + 90.0)
				M.z = A.z
				M.y = maxf(WorldTerrain.groundY(S, M.x, M.z), WorldWater.surfaceAt(S, M.x)) + bh * SimHorde.BH_UNITS
				DirFinish.go(S, A, M, DirFinish.UP, false, 0, r, "B")
				t1 = host.ticks
				seq = host.fallen_seq
		main.frame(1.0 / 60.0)
		if k < 0:
			continue
		if S.horde.over != 0 and fall.is_empty():
			break
		var fr: Array = pw._frame_now(S)
		for e in host.fallen:
			if fall.is_empty() and int(e[0]) > seq and int(e[1]) == k:
				fall = e
				on = [pw._planet_of(fr, float(e[2]), float(e[4])), float(host.ticks) * SimConst.DT]
				var g0: float = maxf(WorldTerrain.groundY(S, float(e[2]), float(e[4])), WorldWater.surfaceAt(S, float(e[2])))
				got[4] = float(e[3]) > g0 + 40.0
				detail.append("%s: counted down (%s) %d ticks after the blow, %.0f over the ground, going %.0f a second up" % [name, e[7], host.ticks - t1, float(e[3]) - g0, float(e[9])])
		var at := Vector3.ZERO   # line x, height, depth
		var drawn: bool = false
		var lies: bool = false
		if fall.is_empty():
			at = host.fighter_pose(k, host.alpha())
			at = Vector3(host.fighter_x(k, host.alpha()), at.y, host.fighter_z(k, host.alpha()))
			drawn = pw.fighter_views[k].visible
		else:   # its arc on from there, worked out here
			var s: float = float(host.ticks) * SimConst.DT - float(on[1])
			var q: Vector3 = on[0]
			var y: float = float(fall[3]) + float(fall[9]) * s - 0.5 * SimFighter.DROP_GRAV * s * s
			var pl: Vector2 = pw._line_now(S, q)
			var x: float = SimWrap.wrap(pl.x + float(fall[8]) * s)
			var g: float = maxf(WorldTerrain.groundY(S, x, pl.y), WorldWater.surfaceAt(S, x))
			lies = y <= g
			at = Vector3(x, maxf(y, g), pl.y)
			var j: int = _picture_of(float(fall[2]), float(fall[4]))
			drawn = j >= 0 and pw.fallen_views[j].visible
			if drawn:   # where the pane has it
				at = pw._fallen_at[j][11]
				lies = pw._fallen_at[j][10] != null
			if lies and s > 0.4:
				got[5] = true
		var vx: float = SimWrap.sdx(pw.view_cam_x, at.x)
		var p := Vector3(vx, at.y - pw.mats.sag(vx, at.z), at.z)
		if host.ticks - t1 < 2:
			last = Vector3.INF   # (its first frame is drawn on the way from where it stood before the row put it there)
			continue
		if last != Vector3.INF:
			var step: float = Vector2(SimWrap.sdx(last.x, at.x), at.y - last.y).length()
			got[3] = maxf(got[3], step - speed)
			speed = maxf(step, 12.0)
		last = at
		if not _in_view(p, -RenderLook.HORDE_FALLEN_PAD):
			got[0] += 1
		elif _in_view(p, 0.06):
			got[1] += 1 if got[0] > 0 else 0
			if not drawn:
				got[2] += 1
		if got[5]:
			break
	notes.append("%s: off the picture for %d frames, back in it for %d, %d in it and not drawn, the largest jump past its own speed %.0f, counted down %s, %s" % [name, got[0], got[1], got[2], got[3], "in the air" if got[4] else "on the ground", "lay" if got[5] else "never lay"])
	return got


func _finishes() -> void:
	if not DirFinish.on(main.host.S):
		notes.append("9. the aimed finish is off in the data: not looked at")
		return
	var all: Array = [_up_finish("up, tier 1, a tap", 1, 1, 3.0), _up_finish("up, tier 4, a full charge", 4, 3, 3.0), _up_finish("up, a full charge from high", 4, 3, 16.0)]
	var off: int = 0
	var back: int = 0
	for g in all:
		off += g[0]
		back += g[1]
		_ok(g[5], "9. a body finished straight up comes down and lies")
		_ok(g[2] == 0, "9. ... it's drawn in every frame its place is in the picture (%d without it)" % g[2])
		_ok(g[3] <= JUMP, "9. ... and never jumps (%.0f units past its own speed in a frame)" % g[3])
	_ok(all[2][4], "9. ... one of them is counted down in the air")
	_ok(off >= 20 and back >= 10, "9. ... they left the picture and came back into it (%d frames off, %d back)" % [off, back])


## 10. the pool's margin: `n` bodies laid by hand in view of a real Pile-On, ten a frame, near the first seat on the ground (the falls are the host's, the frames the game's). None may be taken while in view.
## Then ten more at a time, till the pool is over full: the pane must say so, or the row above could not fail. (No seed's own fight fills the pool any more: 7 at once at most, 29 December 2026.)
func _pool(n: int) -> void:
	RenderAnim.horde_poses = true
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var host: SimHost = main.host
	var pw: PaneWorld = main.pane
	var S: SimState = host.S
	var spots: Array = []            # [dx, dz] from the first seat, where the ground is in the picture
	for t in range(1500):
		host.film_in = [_pad(t), _pad(t + 4)] if t < DOWN_FROM else [_to_ground(), _to_ground()]
		main.frame(1.0 / 60.0)
		S = host.S
		if S.horde.over != 0:
			break
		if t < LAY_FROM or not pw.shadows[0].visible:
			continue
		spots = []
		for a in range(-20, 21):
			for dz in [-40.0, -20.0, 0.0, 20.0, 40.0]:
				if _in_view(pw.shadows[0].global_position + Vector3(20.0 * float(a), 0.0, dz), LAY_EDGE):
					spots.append([20.0 * float(a), dz])
		if spots.size() >= 80:
			break
	_ok(spots.size() >= 80, "the pool's margin: no stage, nothing said about it: %d places on the ground in the picture (80), at tick %d" % [spots.size(), host.ticks])
	if spots.size() < 80:
		return
	var x0: float = float(S.fighters[0].x)
	var z0: float = float(S.fighters[0].z)
	var stolen0: int = pw.fallen_stolen
	var most: int = 0
	var used: int = 0                # the match's own that lie there already
	for e in pw._fallen_at:
		used += int(not (e as Array).is_empty())
	var seq0: int = host.fallen_seq
	var laid: int = used             # all that have fallen, the match's own among them
	var by_hand: int = 0
	var full: int = -1               # pictures taken once more were laid than the pool holds
	while laid < maxi(n, RenderLook.HORDE_FALLEN_MAX) + 10:
		if laid >= n and full < 0:
			_ok(most >= mini(n, RenderLook.HORDE_FALLEN_MAX) - 5, "the pool's margin: too few cases, nothing said about it: %d pictures in view at once with %d laid" % [most, laid])
			_ok(pw.fallen_stolen == stolen0, "the pool's margin: none taken while in view with %d laid, %d in view at once (%d taken)" % [laid, most, pw.fallen_stolen - stolen0])
			notes.append("the pool's margin: %d bodies there, %d of them laid by hand, %d in view at once at the most (a pool of %d), %d taken" % [laid, by_hand, most, RenderLook.HORDE_FALLEN_MAX, pw.fallen_stolen - stolen0])
			full = 0
		for q in range(mini(10, n - laid) if laid < n else 10):
			var at: Array = spots[(by_hand * spots.size() / 80) % spots.size()]
			var x: float = SimWrap.wrap(x0 + float(at[0]) + 0.1 * float(by_hand))   # (no two at one place)
			var z: float = z0 + float(at[1])
			host.fallen_seq += 1
			host.fallen.append([host.fallen_seq, mini(2, pw.fighter_views.size() - 1), x, maxf(WorldTerrain.groundY(S, x, z), WorldWater.surfaceAt(S, x)), z, 0.0, 1.0, "dropped", 0.0, 0.0, 0.0])
			by_hand += 1
		host.film_in = [_to_ground(), _to_ground()]
		main.frame(1.0 / 60.0)
		laid = used + host.fallen_seq - seq0
		var now: int = 0
		for fv in pw.fallen_views:
			now += int(fv.visible and _in_view(fv.pivot.global_position, 0.0))
		most = maxi(most, now)
	full = pw.fallen_stolen - stolen0
	notes.append("the pool's margin: with %d laid %d were taken while in view" % [laid, full])
	_ok(full > 0, "the pool's margin: %d laid, over a pool of %d, and none said to be taken: the row above cannot fail" % [laid, RenderLook.HORDE_FALLEN_MAX])


func _run() -> void:
	await process_frame
	if OS.get_cmdline_user_args().has("--in-the-air"):
		_off_the_top()
		_finishes()
		_say_all()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pool="):
			_pool(int(a.substr(7)))
			_say_all()
			return
	# 6, and the plain match's shaders: a match without the horde, named so (in Orb's full state a match that names no mode is a Pile-On)
	var plain_su: Dictionary = main._match_setup(4)
	plain_su["horde"] = false
	main.start_match(4, {"p1": true, "p2": true}, plain_su)
	var plain: Dictionary = {}
	for t in range(240):
		main.frame(1.0 / 60.0)
		for v in main.pane.fighter_views:
			_shaders(v, plain)
	_ok(not main.host.S.hordeOn and main.pane.fallen_views.is_empty(), "off: a plain match builds no fallen pictures")
	var any_away: bool = false
	for i in range(main.host.S.fighters.size()):
		any_away = any_away or main.host.away(i)
	_ok(not any_away, "off: a plain match has no away body")
	var seen: Dictionary = {}
	_play("alone", 2400, false, -1, -1, seen)
	_play("two", 1800, true, 600, 1000, seen)
	_play("two, poses off", 900, true, -1, -1, seen, false, 4, true)   # --no-horde-poses: no lying pose from Animation, so the last pose laid on its side
	_play("two, seed 7", 900, true, -1, -1, seen, true, 7, false, 3, 5400)   # the most in view of the seeds read: the pool's margin
	_item15()
	_pool(60)
	_off_the_top()
	_finishes()
	# 5: every shader drawn in the horde is a plain match's or the warm-up's
	var warm: Dictionary = {}
	for e in RenderWarmup.SHADERS:
		warm[str(e[0])] = true
	var extra: Array = []
	for k in seen.keys():
		if not plain.has(k) and not warm.has(k):
			extra.append(k)
	notes.append("shaders: %d in the horde's bodies and pictures, %d in a plain match's; new to the horde and not warmed: %s" % [seen.size(), plain.size(), str(extra)])
	_ok(extra.is_empty(), "warm-up: a shader the horde draws that neither a plain match nor the warm-up draws")
	_say_all()


func _say_all() -> void:
	for n in notes:
		print(n)
	for d in detail:
		print("  ", d)
	for w in fails.keys():
		print("FAIL  %s (%d frames)" % [w, fails[w]])
	print("HORDE DRAW: %d check(s), %d failed" % [checks, fails.size()])
	quit(1 if fails.size() > 0 else 0)
