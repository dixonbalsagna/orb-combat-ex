extends SceneTree
## The second at the start (render/core/ground_second.gd; docs/rendering/ground-at-the-start.md).
##   1. tiles are made before the match's first tick, and the match stands at it;
##   2. the match is the same, to its hash, with it and without it;
##   3. by the clock on the wall, as in play, it's over within the second, three times on this machine and once on a slow one (each step held up 150 ms), there with fewer tiles;
##   4. with time to spare it ends by itself, when nothing is wanted any more.
##
##   godot --headless --path . --script res://render/tools/start_second_check.gd [-- --off]   (without it: row 1 must fail)

const GroundSecond := preload("res://render/core/ground_second.gd")
const TICKS: int = 240
const LEAST: int = 5        # tiles; the proof on the big planets made 14
const WAIT_MS: float = 1000.0

var main: Node
var fails: int = 0


func _initialize() -> void:
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	fails += 0 if cond else 1


## A match begun with the second on or off: [what the second told, the tick it stands at, its hash after TICKS]
func _match(on: bool, ticks: int) -> Array:
	GroundSecond.on = on
	GroundSecond.told = {}
	main.start_match(4, {"p1": true, "p2": true}, {"horde": true, "intro": false, "planet": 4, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	var at: int = main.host.S.tick
	for t in range(ticks):
		main.frame(1.0 / 60.0)
	return [GroundSecond.told.duplicate(), at, str(SimHash.stateHash(main.host.S).gameplay), int(main.host.S.tick)]


func _run() -> void:
	await process_frame
	var on: bool = "--off" not in OS.get_cmdline_user_args()
	RenderTileField.steady_fill = true
	var a: Array = _match(on, TICKS)
	print("     told: the second is %s: %s" % ["on" if on else "OFF", str(a[0])])
	_ok(int(a[0].get("tiles", 0)) >= LEAST and a[1] <= 1, "1. %d tiles made before the first tick (%d at least); the match stands at tick %d as the load ends" % [int(a[0].get("tiles", 0)), LEAST, a[1]])
	var b: Array = _match(false, TICKS)
	_ok(a[2] == b[2] and a[3] == b[3] and b[0].is_empty(), "2. the match with it and without it: %s and %s at ticks %d and %d" % [a[2], b[2], a[3], b[3]])
	RenderTileField.steady_fill = false
	var c: Array = _match(on, 0)
	var walls: Array = [float(c[0].get("wall_ms", 9999.0))]
	for _k in range(2):
		walls.append(float(_match(on, 0)[0].get("wall_ms", 9999.0)))
	GroundSecond.drag_us = 150000
	var d: Array = _match(on, 0)
	GroundSecond.drag_us = 0
	walls.append(float(d[0].get("wall_ms", 9999.0)))
	_ok(float(walls.max()) <= WAIT_MS and int(d[0].get("steps", 0)) >= 2 and int(d[0].get("steps", 0)) < int(c[0].get("steps", 0)), "3. on the wall clock it's over after %s ms (%.0f at most, each of them), the last of them held up: %d steps and %d tiles there; the first %.0f ms, %d steps, %d tiles" % [
		", ".join(walls.map(func(w: float) -> String: return "%.0f" % w)), WAIT_MS, int(d[0].get("steps", 0)), int(d[0].get("tiles", 0)), float(c[0].get("wall_ms", -1.0)), int(c[0].get("steps", 0)), int(c[0].get("tiles", 0))])
	RenderTileField.steady_fill = true
	GroundSecond.limit_us = 60000000
	var e: Array = _match(on, 0)
	GroundSecond.limit_us = 0
	_ok(e[0].get("why", "") == "nothing more is wanted", "4. with a minute's work allowed it ends by itself: %s" % str(e[0]))
	print("START SECOND: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
