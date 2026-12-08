extends SceneTree
## SCRATCH PROBE (not parked): the warm-up's drawn list with each switch state, and how long loading the boot's entry takes.
##   godot --headless --path . --script res://render/tools/warm_probe.gd -- --load-only   (a fresh process: the entry's load time, then quit)
##   godot --headless --path . --script res://render/tools/warm_probe.gd                  (the warm-up's drawn list, tile ground and look on and off)

var _cases: Array = [[false, false], [true, false], [false, true], [true, true]]
var _i: int = 0
var _w: Node = null
var _frames: int = 0
var _vp: SubViewport


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("--load-only"):
		var t0: int = Time.get_ticks_usec()
		var s = load("res://render/core/boot_entry.gd")
		print("load boot_entry.gd: %d ms (%s)" % [(Time.get_ticks_usec() - t0) / 1000, "ok" if s != null else "null"])
		var t1: int = Time.get_ticks_usec()
		load("res://render/core/warmup.gd")
		print("then warmup.gd: %d ms" % [(Time.get_ticks_usec() - t1) / 1000])
		quit(0)
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(64, 64)
	root.add_child(_vp)
	_next.call_deferred()


func _next() -> void:
	if _i >= _cases.size():
		print("WARM PROBE DONE")
		quit(0)
		return
	var c: Array = _cases[_i]
	RenderTileGround.on = c[0]
	VfxLookProfile.warm()
	VfxLookProfile._on = c[1]
	_w = RenderWarmup.new()
	root.add_child(_w)
	_w.start(_vp.world_3d if _vp.world_3d != null else _vp.find_world_3d())
	var d: Array = _w.drawn.duplicate()
	d.sort()
	print("tile ground %s, look %s: %d drawn: %s" % [c[0], c[1], d.size(), str(d)])
	_w.queue_free()
	_i += 1
	_next.call_deferred()
