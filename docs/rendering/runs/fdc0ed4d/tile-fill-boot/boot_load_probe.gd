extends SceneTree
## SCRATCH PROBE (not parked): how long loading the boot's entry takes in a fresh process, then each of its STEPS in order, as boot_entry.gd
## loads them one a frame. Names no class itself, so nothing is loaded before the clock starts.
##   godot --headless --path . --script res://render/tools/boot_load_probe.gd


func _initialize() -> void:
	var t0: int = Time.get_ticks_usec()
	var s: Script = load("res://render/core/boot_entry.gd")
	var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	print("boot_entry.gd: %.0f ms" % ms)
	var steps: Array = s.get_script_constant_map().get("STEPS", [])
	var parts: PackedStringArray = []
	var all: float = ms
	for p in steps:
		if not ResourceLoader.exists(p):
			continue
		var t1: int = Time.get_ticks_usec()
		load(p)
		var m: float = float(Time.get_ticks_usec() - t1) / 1000.0
		all += m
		parts.append("%s %.0f" % [str(p).get_file(), m])
	var t2: int = Time.get_ticks_usec()
	load("res://render/main.tscn")
	var mm: float = float(Time.get_ticks_usec() - t2) / 1000.0
	print("steps (ms): " + ", ".join(parts))
	print("the longest step: %.0f ms; then main.tscn %.0f ms; all %.0f ms" % [_longest(parts), mm, all + mm])
	quit(0)


func _longest(parts: PackedStringArray) -> float:
	var m: float = 0.0
	for x in parts:
		m = maxf(m, float(x.get_slice(" ", 1)))
	return m
