extends SceneTree
## Plants the planet's turn brings close (data/render/see-through.json treesWhole; docs/rendering/pending/trees-whole), on the planet where a film showed one as a slab:
##   1. the switch: on, the trees and the small plants are asked by their foot, and nothing else is;
##   2. whole: with the view turned as in that film, no plant stands in part (some of its corners sent under the ground, the rest standing);
##   3. clear: a crown that comes forward never stands between the camera and the middle of the view, where the fight is;
##   4. rest: with the view not turned no plant is gone.
##   godot --headless --path . --script res://render/tools/trees_whole_check.gd [-- --by-corner]
## --by-corner: the rule until 2026-12-26 (each corner asked by itself): row 2 must fail.
## The rules are the shaders' (a headless run draws nothing), so row 0 reads them there: a change of theirs that isn't made here fails.
## The last line is "TREES WHOLE: N check(s) failed".

const TURNS: Array = [-0.52, -0.62, -0.72, 0.52, 0.62, 0.72]   # radians round the upright, as at ticks 400 to 430 of that film, and the other way
const LINE: float = -80.0
const NEAR := "	float l = max(clamp(plan + width, globe_line, 150.0), plan + 1.0);\n	return smoothstep(max(plan, l - width), l, now);"
const ASKED := "float now = globe_foot > 0.5 ? globe_view_z(at) : d.z * globe_r;"
const GOES := "globe_near(at.z, now, 1.0) > 0.5 || now > globe_band.z"
const BY := "return globe_place_by(w.xyz, globe_foot > 0.5 ? model[3].xyz : w.xyz);"

var main: Node
var failed: int = 0
var by_corner: bool = false


func _initialize() -> void:
	by_corner = OS.get_cmdline_user_args().has("--by-corner")
	RenderSeeThrough.data()["treesWhole"] = true   # the switch, whatever the data says: the game reads it as it starts
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	failed += 0 if cond else 1
	print(("ok   " if cond else "FAIL ") + what)


func _near(plan: float, now: float) -> float:
	var l: float = maxf(clampf(plan + 1.0, LINE, 150.0), plan + 1.0)
	return smoothstep(maxf(plan, l - 1.0), l, now)


func _gone(plan: float, now: float) -> bool:
	return _near(plan, now) > 0.5 or now > RenderLook.TILE_BAND.z


## The depth in the view of a place (x along the line from the camera's, z its depth in the plan) with the planet turned.
func _now(x: float, z: float, r: float, turn: float) -> float:
	return (sin(z / r) * cos(turn) - cos(z / r) * sin(x / r) * sin(turn)) * r


func _run() -> void:
	await process_frame
	var bend: String = FileAccess.get_file_as_string("res://render/shaders/bend.gdshaderinc").replace("\r", "")
	_ok(bend.contains(NEAR) and bend.contains(ASKED) and bend.contains(GOES) and bend.contains(BY), "the shader's rule is the one asked here")
	CoverView.record = true
	main.start_match(12345, {"p1": false, "p2": false}, {"planet": 18, "touch": 3, "planetGen": 2, "horde": false, "intro": false})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	for t in range(3):
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var P: PlanetView = main.pane.planet
	var foot: Array = []
	for m in main.pane._tiles._world_mats:
		foot.append(float(m.get_shader_parameter("globe_foot")) if m.get_shader_parameter("globe_foot") != null else 0.0)
	var mine: Array = [P._tree_mat, P._cover_mat]
	_ok(RenderSeeThrough.trees and mine.all(func(m): return m.get_shader_parameter("globe_foot") == 1.0) and foot.count(1.0) == 2, "on: the trees and the small plants alone are asked by their foot (%d of %d materials)" % [foot.count(1.0), foot.size()])
	# Every plant near the fight: [x from the camera, depth, half its width on each side].
	var cx: float = main.pane.view_cam_x
	var plants: Array = []
	for ti in range(S.trees.size()):
		var k: Array = P.trees._kinds[P.trees._at[ti]]
		var box: AABB = (k[1] as MultiMesh).mesh.get_aabb()
		var s: float = float(S.trees[ti].h) * float(k[3])
		plants.append([SimWrap.sdx(cx, S.trees[ti].x), float(P.trees._z[ti]), box.position.x * s, box.end.x * s])
	for p in P.cover.laid:
		var kind: String = p[2]
		var s: float = float(RenderCoverMeshes.DRAW_H.get(kind, 50.0)) * RenderCoverMeshes.height_scale(kind)
		var box: AABB = RenderCoverMeshes.mesh(kind, false).get_aabb()
		plants.append([SimWrap.sdx(cx, p[0]), float(p[1]), box.position.x * s, box.end.x * s])
	var trees: int = plants.slice(0, S.trees.size()).filter(func(p): return absf(p[0]) < 6000.0).size()
	plants = plants.filter(func(p): return absf(p[0]) < 6000.0)
	var r: float = main.pane._tiles._reff if main.pane._tiles._reff > 0.0 else main.pane._tiles.field.R
	var part: int = 0
	var went: int = 0
	var worst: Array = [0.0]
	for turn in TURNS:
		for p in plants:
			var f: bool = _gone(p[1], _now(p[0], p[1], r, turn))
			var a: bool = _gone(p[1], _now(p[0] + p[2], p[1], r, turn)) if by_corner else f
			var b: bool = _gone(p[1], _now(p[0] + p[3], p[1], r, turn)) if by_corner else f
			went += 1 if a and b else 0
			if a != b:
				part += 1
				if p[3] - p[2] > worst[0]:
					worst = [p[3] - p[2], p[0], p[1], turn]
	_ok(part == 0 and went > 20 and plants.size() > 20, "%d plants near the fight (%d of them trees) in %d turned views: %d stand in part, %d are gone%s" % [plants.size(), trees, TURNS.size(), part, went, "" if part == 0 else "; the widest is %.0f units across, at x %.0f, depth %.0f, turn %.2f" % worst])
	# A crown is a flat card across the line of the fight: where the turned card meets the middle of the view it is behind the fight, whatever the turn.
	var front: int = 0
	var nearest: float = -INF
	for turn in TURNS:
		for p in plants:
			var was: Vector2 = Vector2.INF   # the card's last point: (across the view, depth)
			for k in range(41):
				var x: float = p[0] + lerpf(p[2], p[3], float(k) / 40.0)
				var at := Vector2((cos(p[1] / r) * sin(x / r) * cos(turn) + sin(p[1] / r) * sin(turn)) * r, _now(x, p[1], r, turn))
				if was != Vector2.INF and (was.x <= 0.0) != (at.x <= 0.0) and not _gone(p[1], _now(p[0], p[1], r, turn)):
					var z: float = lerpf(was.y, at.y, was.x / (was.x - at.x))
					nearest = maxf(nearest, z - p[1])
					front += 1 if z > maxf(p[1], 0.0) else 0
				was = at
	_ok(front == 0 and nearest > -INF, "no crown that comes forward stands in front of the middle of the view (%d do; the nearest to it is %.0f units farther back than where it grows)" % [front, -nearest])
	var early: int = 0
	for p in plants:
		var n: float = _now(p[0], p[1], r, 0.0)
		early += 1 if _gone(p[1], n) else 0
	_ok(early == 0, "with the view not turned %d plants are gone" % early)
	print("TREES WHOLE: %d check(s) failed" % failed)
	quit(0 if failed == 0 else 1)
