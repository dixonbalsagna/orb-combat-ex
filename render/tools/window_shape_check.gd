extends SceneTree
## A window that changes shape while the picture stands still (a pause, a still camera) has ground to its new edges in the frame it changes (docs/rendering/ground-openings.md). The tiles were chosen again
## only when the camera moved, turned or zoomed, or a tile came: made wider, the picture had no ground at its sides till then. Headless, the match paused, its ground ready:
## for each new shape, the tiles drawn in its first frame against those a fresh choice draws there: none may be missing.
##   godot --headless --path . --script res://render/tools/window_shape_check.gd [-- --as-before]   (--as-before: as until 2026-12-27: must fail)

const SHAPES: Array[Vector2i] = [Vector2i(2560, 720), Vector2i(1280, 720), Vector2i(1280, 540), Vector2i(1680, 720)]

var main: Node
var vpn: SubViewport
var tg: RenderTileGround
var fails: int = 0


func _initialize() -> void:
	RenderTileGround.shape_seen = not ("--as-before" in OS.get_cmdline_user_args())
	RenderTileField.steady_fill = true
	RenderTileField.steady_slice = 200000
	RenderTileField.steady_room = false
	vpn = SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _frame(run: bool = false) -> void:
	main.host.paused = not run
	main.host.film_in = [SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)


func _settle() -> bool:
	var quiet: int = 0
	for k in range(4000):
		_frame()
		quiet = quiet + 1 if tg.field.at_rest() else 0
		if quiet >= 8:
			return true
	return false


func _run() -> void:
	await process_frame
	main.started = true
	main.start_match(4, {"p1": true, "p2": true}, {"planet": 4, "intro": "skip", "horde": false})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	RenderTileGround.pause_still = false   # (the ground's work goes on in the pause, so that only the shape changes below)
	for k in range(120):
		_frame(true)
	tg = main.pane._tiles
	_ok(_settle(), "the match paused, its ground ready")
	RenderTileGround.pause_still = true
	_frame()
	var wider: int = 0
	for q in SHAPES:
		var had: int = tg._mesh_at.size()
		vpn.size = q
		_frame()
		var first: Dictionary = tg._mesh_at.duplicate()
		tg._walk_v = -1   # a fresh choice, the camera where it was
		_frame()
		var gone: int = 0
		for k in tg._mesh_at:
			gone += int(not first.has(k))
		wider += int(tg._mesh_at.size() > had)
		_ok(gone == 0, "%d x %d: %d of the picture's %d tiles missing in its first frame" % [q.x, q.y, gone, tg._mesh_at.size()])
	_ok(wider > 0, "some new shape needs more tiles than the one before it (%d of %d)" % [wider, SHAPES.size()])
	print("WINDOW SHAPE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
