extends SceneTree
## DrawnPlace (drawn_place.gd, where a body is drawn on the screen) against three things it does not read:
##   picture   player one's hair in captured frames of the web build (docs/rendering/runs/26180fe2f/calm-panes, main at 26180fe2f): the middle row within NEAR px across, every one within FAR (the head sways)
##   flat      the negative control: the same points by the flat sum, the one the camera used until 2026-12-13. High up it must miss by over 150 px, or the rows prove nothing
##   lens      the engine's own unproject_position through a real CameraRig, straight and pitched, with the focus plane at 0 and off it, within 0.1 px
##   shader    the lines it copies still stand in the shaders, and the planet is drawn at its true radius
##   bash tools/godot-run.sh --headless --path . --script res://render/tools/drawn_place_check.gd
const NEAR: float = 3.0
const FAR: float = 20.0
const HAIR: float = 66.0      # the middle of the hair, above the feet
## [cam_x, cam_y, cam_z, the player's x, y, his depth; the hair in the picture, px], 1280 by 720, no pitch. The first five about 219 body heights up, the rest 27 to 53.
const SEEN: Array = [
	[78194.5, 16027.3, 0.4267, 78988.9, 16310.5, 0.0, 1202.1, 365.0], [78491.3, 16141.3, 0.4298, 79135.4, 16444.3, 0.0, 1102.6, 345.8], [78431.8, 16217.7, 0.4548, 79122.1, 16485.5, 0.0, 1164.3, 355.7],
	[78615.7, 16274.4, 0.5507, 79108.2, 16490.9, 0.0, 1094.8, 349.6], [78674.4, 16300.8, 0.605, 79127.5, 16495.2, 0.0, 1099.3, 350.1],
	[69267.4, 2970.4, 0.5393, 68568.7, 3055.3, 0.0, 216.6, 426.8], [70130.5, 2161.3, 0.4408, 69438.5, 2394.1, 0.0, 289.0, 378.0], [69816.2, 2008.2, 0.7818, 69701.2, 2023.1, 0.0, 542.9, 441.9],
	[66599.2, 3168.8, 0.4298, 65493.9, 3251.1, 0.0, 101.7, 452.4], [67820.2, 3093.6, 0.4398, 66934.5, 3166.9, 0.0, 216.0, 448.6], [71484.8, 3990.2, 0.8594, 71486.8, 3995.4, 0.0, 639.7, 434.3],
]
const HIGH: int = 5
const LINES: Array = [
	["res://render/shaders/bend.gdshaderinc", ["float xr = w.x / globe_r;", "float zr = w.z / globe_r;", "vec3 d = vec3(cz * sin(xr), cz * cos(xr), sin(zr));", "float rr = globe_r + y;", "return vec4(rr * d.x, rr * d.y - globe_r, rr * d.z, 1.0);"]],
	["res://render/shaders/ortho.gdshaderinc", ["ca = proj * (view * globe_place(anchor));", "vec4 c = ca + vec4(proj[0][0] * d.x, proj[1][1] * d.y, 0.0, 0.0);"]],
]
var fails: int = 0


func _row(name: String, ok: bool, said: String) -> void:
	print("%s  %s: %s" % ["ok   " if ok else "FAIL ", name, said])
	fails += 0 if ok else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fr := SplitFrame.new()
	var miss: Array = []
	var tall: Array = []
	var flat: Array = []
	var cam: Array = []
	for r in SEEN:
		fr.cam_x[0] = r[0]
		fr.cam_y[0] = r[1]
		fr.cam_z[0] = r[2]
		var q: Vector2 = DrawnPlace.at(fr, 0, r[3], r[4], r[5], HAIR)
		miss.append(absf(q.x - r[6]))
		tall.append(absf(q.y - r[7]))
		flat.append(absf(SimWrap.sdx(r[0], r[3]) * r[2] + 640.0 - r[6]))
		cam.append(fr.screen_pos(0, r[3], r[4] + HAIR, r[5]).distance_to(q))
	var mid: Array = miss.duplicate()
	mid.sort()
	_row("picture", mid[mid.size() / 2] < NEAR and mid[-1] < FAR and tall.max() < FAR, "%d points, the middle one %.1f px out across, the worst %.1f; up and down %.1f at most" % [SEEN.size(), mid[mid.size() / 2], mid[-1], tall.max()])
	_row("flat", flat.slice(0, HIGH).min() > 150.0, "the flat sum misses the high ones by %.0f px or more, the others by up to %.0f" % [flat.slice(0, HIGH).min(), flat.slice(HIGH).max()])
	print("      (for the record: SplitFrame.screen_pos is up to %.0f px from where these are drawn)" % cam.max())
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	root.add_child(vp)
	var rig := CameraRig.new()
	vp.add_child(rig)
	await process_frame
	var worst: float = 0.0
	var n: int = 0
	for pitch in [0.0, 8.0, -8.0, 20.0]:
		for focus in [0.0, 140.0, -90.0]:
			for z in [0.3, 0.6, 1.1]:
				fr.cam_x[0] = 153000.0   # (the seam is inside the view)
				fr.cam_y[0] = 2500.0
				fr.cam_z[0] = z
				fr.pitch = pitch
				fr.focus_z[0] = focus
				rig.frame(2500.0, z, Vector2.ZERO, 720.0, pitch, focus)
				for p in [Vector3(-400.0, 2450.0, 0.0), Vector3(900.0, 2900.0, 0.0), Vector3(150.0, 2300.0, -260.0), Vector3(-700.0, 3000.0, 180.0)]:
					var a: float = p.x / (SimConst.W / TAU)
					var b: float = p.z / (SimConst.W / TAU)
					var h: float = SimConst.W / TAU + p.y
					var w := Vector3(h * cos(b) * sin(a), h * cos(b) * cos(a) - SimConst.W / TAU, h * sin(b))
					worst = maxf(worst, rig.unproject_position(w).distance_to(DrawnPlace.at(fr, 0, SimWrap.wrap(153000.0 + p.x), p.y, p.z)))
					n += 1
	_row("lens", worst < 0.1, "%d points through the engine's camera, %.4f px out at most" % [n, worst])
	var gone: Array = []
	for e in LINES:
		var text: String = FileAccess.get_file_as_string(e[0])
		for l in e[1]:
			if not text.contains(l):
				gone.append("%s: %s" % [e[0].get_file(), l])
	_row("shader", gone.is_empty() and RenderTileGround.share == 1.0, "the copied lines stand, the planet is drawn at its true radius" if gone.is_empty() and RenderTileGround.share == 1.0 else "read DrawnPlace again: %s, share %.2f" % [str(gone), RenderTileGround.share])
	print("DRAWN PLACE CHECK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
