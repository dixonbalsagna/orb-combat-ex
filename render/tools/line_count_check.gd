extends SceneTree
## What the line in front of the fighters costs a beam, counted, not timed (Rendering, 2026-12-31; docs/rendering/pending/line-keep). The sight line's 128 points (RenderTileGround._profile) are read again whenever
## the ground changed and the camera moved, which through a beam is every frame. The same match is played once for each way of reading, both seats by the computer; beams, one along the ground and one down onto it, and two craters are laid at the
## camera at set ticks, and at another two craters come and are taken back as in a rollback; then the planet turns by 40 degrees. Headless. Rows:
##   0. stage: the match had beams, new craters' floors under the line, and it turned;
##   1. match: every way of reading ends on the same match hash;
##   2. ground: a place no new crater reaches, passed over, is the ground the whole sum gives, bit for bit, as is every other;
##   3. count: fewer sums for the same shots.
##   godot --headless --path . --script res://render/tools/line_count_check.gd [-- --planet=4 --planetsize=big --seed=12345 --ticks=2400]
##   4. corners: with a triangle's corners kept (RenderTileField._corner) every place is still the whole sum's, to the bit, in every picture with a new crater, through beams, more craters and the rollbacks;
##   5. count: less than half the floor sums patch 1 leaves, for as many readings.
## --stale: what was kept is used whatever changed: row 4 must fail, and only that one.
## --tooshort: a floor is looked for only a third of its reach away: row 2 must fail.

const SHOT: int = 40   # frames from a beam's first that count as its shot

var main: Node
var S: SimState
var tg: RenderTileGround
var opt := {"planet": "4", "planetsize": "big", "seed": "12345", "ticks": "2400"}
var bad: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else ""
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _row(ok: bool, text: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", text])
	bad += int(not ok)


## The place x along the match's line.
func _at(x: float) -> Vector3:
	var fr = S.frame
	var a: float = SimWrap.sdx(float(fr.x0), x) / tg.field.R
	return (Vector3(fr.px, fr.py, fr.pz) * cos(a) + Vector3(fr.tx, fr.ty, fr.tz) * sin(a)).normalized()


func _crater(x: float, r: float) -> void:
	var on: Vector3 = _at(SimWrap.wrap(x))
	WorldStore.add(S, on.x, on.y, on.z, r, 0.4 * r, 0.2, 1.0, 0, 0, float(S.T), 0)


## A beam of the first fighter's, laid on: along the ground, or down onto it (steep enough for its strike crater), at x.
func _beam(x: float, steep: bool) -> void:
	var g: float = WorldTerrain.groundY(S, SimWrap.wrap(x))
	var from := Vector2(-500.0, 300.0) if steep else Vector2(-700.0, 30.0)
	var way: Vector2 = Vector2(0.857493, -0.514496) if steep else Vector2(1.0, 0.0)
	DirBeam.fireBeam(S, S.fighters[0], SimWrap.wrap(x + from.x), g + from.y, way.x, way.y, 640.0 if steep else 1400.0, "HORIZON CLEAVE")


## The match read one way: [its name, floor_points, every place summed up, a triangle's corners kept].
func _arm(a: Array) -> Dictionary:
	RenderNearRamp.on = false
	RenderTileField.steady_fill = true   # the fill on its work clock: the same frames for every way of reading
	RenderTileField.floor_at_points = a[1]
	RenderTileField.floors_all = a[2]
	RenderTileField.floor_short = 1.0
	RenderTileField.floor_corners = a[3]
	RenderTileField.floor_stale = opt.has("stale")
	main.start_match(int(opt.seed), {"p1": true, "p2": true}, {"horde": false, "planet": int(opt.planet), "planetSize": opt.planetsize, "touch": 3, "planetGen": 3, "intro": "skip"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	tg = main.pane._tiles
	var out: Dictionary = {"shots": 0, "in": PackedInt64Array([0, 0, 0, 0, 0]), "all": PackedInt64Array([0, 0, 0, 0, 0]), "frames": 0, "same": 0, "off": 0, "moved": 0, "floors": 0, "had": 0, "turned": false}
	if S.frame == null or tg == null or not tg.field.field_world:
		return out
	var shot: int = -1
	var beams: int = 0
	var back: Array = []
	for t in range(int(opt.ticks)):
		var x: float = main.pane.view_cam_x
		if t % 400 == 200:
			_crater(x - 120.0, 160.0)
		elif t % 400 == 212:
			_crater(x + 90.0, 110.0)
		elif t % 400 == 60 or t % 400 == 205:
			_beam(x, t % 400 == 205)
		elif t % 400 == 300:   # two that a rollback takes back 14 ticks on
			back = [S.store.duplicate(), int(S.storeN), int(S.storeHash)]
			_crater(x + 40.0, 140.0)
			_crater(x + 260.0, 90.0)
		elif t % 400 == 314:
			S.store = back[0]
			S.storeN = back[1]
			S.storeHash = back[2]
		var c0: PackedInt64Array = tg.line_count.duplicate()
		main.frame(1.0 / 60.0)
		if S.beams.size() > beams:
			shot = t
			out.shots += 1
		beams = S.beams.size()
		for q in range(5):
			var by: int = tg.line_count[q] - c0[q]
			out.all[q] += by
			if shot >= 0 and t < shot + SHOT:
				out["in"][q] += by
		out.frames += int(shot >= 0 and t < shot + SHOT)
		out.floors += int(not tg.field.floors.is_empty())
		if not a[2] and a[1] and not tg.field.floors.is_empty():
			_ground(out)
	out["hash"] = SimHash.stateHash(S)
	_turn(out)
	return out


## Row 2, in this frame: every point of the line, and as many beside it.
func _ground(out: Dictionary) -> void:
	var fd: RenderTileField = tg.field
	var kept: Array = [fd._fk_at.duplicate(), fd._fk_in.duplicate(), fd.floor_had]   # (put back below: the check's own askings mustn't save the game any)
	for d in tg._prof_at:
		for p in [d, (d + tg._sd * (170.0 / fd.R)).normalized()]:
			RenderTileField.floor_short = 0.33 if opt.has("tooshort") else 1.0
			var h: float = fd.height_at(p)
			RenderTileField.floor_short = 1.0
			RenderTileField.floors_all = true
			var want: float = fd.height_at(p)
			var fl: Array = fd.floors
			fd.floors = []
			out.moved += int(fd.height_at(p) != want)
			fd.floors = fl
			RenderTileField.floors_all = false
			out.same += 1
			out.off += int(h != want)
	out.had += fd.floor_had - int(kept[2])
	fd._fk_at = kept[0]
	fd._fk_in = kept[1]


## The planet turned by 40 degrees about the camera's place, a degree a picture, then 30 pictures standing.
func _turn(out: Dictionary) -> void:
	var fr = S.frame
	var x: float = main.pane.view_cam_x
	var a: float = SimWrap.sdx(float(fr.x0), x) / tg.field.R
	var p := Vector3(fr.px, fr.py, fr.pz)
	var t := Vector3(fr.tx, fr.ty, fr.tz)
	var mid: Vector3 = (p * cos(a) + t * sin(a)).normalized()
	var way: Vector3 = (t * cos(a) - p * sin(a)).normalized()
	fr.px = mid.x
	fr.py = mid.y
	fr.pz = mid.z
	fr.x0 = x
	main.host._marks0 = int(S.storeN)
	var was: Vector3 = tg._hd
	for k in range(1, 71):
		var by: float = deg_to_rad(float(mini(k, 40)))
		var h: Vector3 = (way * cos(by) + mid.cross(way) * sin(by)).normalized()
		fr.tx = h.x
		fr.ty = h.y
		fr.tz = h.z
		if S.swing != null:
			S.swing.active = k < 40
			S.swing.left = -(40.0 - minf(k, 40.0))
		tg.apply(main.host, x + 3.0 * maxf(k - 40.0, 0.0), Vector2(1280, 720))
	out.turned = was.dot(tg._hd) < 0.9


func _run() -> void:
	var arms: Array = [["without floor_points, every place summed up", false, true, false], ["with floor_points, every place summed up", true, true, false], ["1: places out of reach passed over (now)", true, false, false], ["1 and 3: and a triangle's corners kept", true, false, true]]
	var got: Array = []
	for a in arms:
		got.append(_arm(a))
	print("LINE COUNT: planet %s %s, seed %s, %s ticks; %d frames in shots" % [opt.planet, opt.planetsize, opt.seed, opt.ticks, got[0].frames])
	print("     a shot's 40 frames, on average: readings | ground points | floor sums | rims | store asked")
	for i in range(arms.size()):
		var n: float = maxf(got[i].shots, 1.0)
		print("     %-50s %6.1f | %8.0f | %8.0f | %7.0f | %7.0f" % [arms[i][0], got[i]["in"][0] / n, got[i]["in"][1] / n, got[i]["in"][2] / n, got[i]["in"][3] / n, got[i]["in"][4] / n])
	var last: Dictionary = got[2]
	_row(got.all(func(g: Dictionary) -> bool: return g.shots >= 3 and g.floors >= 20 and g.turned), "0. stage: %d shots, %d frames with a new crater's floor, turned: %s" % [last.shots, last.floors, last.turned])
	_row(got.all(func(g: Dictionary) -> bool: return g.get("hash", -1) == got[0].get("hash", -2)), "1. match: every way ends on the same hash")
	_row(last.same > 1000 and last.moved > 100 and last.off == 0, "2. ground: %d places, %d of them moved by a floor: %d are not what the whole sum gives, to the bit" % [last.same, last.moved, last.off])
	_row(last["in"][2] < 0.5 * got[1]["in"][2] and last["in"][0] == got[1]["in"][0], "3. count: %d floor sums in the shots, %d before, for as many readings (%d, %d)" % [last["in"][2], got[1]["in"][2], last["in"][0], got[1]["in"][0]])
	var three: Dictionary = got[3]
	_row(three.same > 1000 and three.had > 1000 and three.off == 0, "4. corners: %d places, %d corners of them at hand: %d places are not what the whole sum gives, to the bit" % [three.same, three.had, three.off])
	_row(three["in"][2] < 0.5 * last["in"][2] and three["in"][0] == last["in"][0], "5. count: %d floor sums in the shots, %d with patch 1 alone; %d rims, %d; for as many readings (%d, %d)" % [three["in"][2], last["in"][2], three["in"][3], last["in"][3], three["in"][0], last["in"][0]])
	print("LINE COUNT: %d row(s) failed" % bad)
	quit(1 if bad > 0 else 0)
