extends SceneTree
## The negative self-test of the mode smoke probe's guard (Legal RL-341): the probe must refuse to run, before any press, unless the display server is headless. A windowed Godot is never started for
## this (the project's rule), so the probe's `display_override` stands in for one: it can only make the probe refuse. Run: godot --headless --path . -s res://qa/smoke/modes_guard_selftest.gd
## Exit 0 passed, 1 failed. Without the guard in modes_probe.gd the first three rows fail.

var fails: int = 0


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails += 1


func _initialize() -> void:
	var probe_script: GDScript = load("res://qa/smoke/modes_probe.gd")
	print("mode smoke guard")
	for seen in ["Windows", "X11", "wayland"]:
		var p = probe_script.new()
		p.set("display_override", seen)
		p.call("_ready")
		p.call("_tap", JOY_BUTTON_A)
		p.call("_process", 0.016)
		_check(p.get("refused") == true and p.get("presses") == 0 and (p.get("_releases") as Array).is_empty(), "a display server called %s is refused and nothing is pressed (refused %s, presses %s)" % [seen, str(p.get("refused")), str(p.get("presses"))])
		p.free()
	var q = probe_script.new()
	_check(q.call("display_ok") == true, "this headless run itself passes the guard")
	q.set("display_override", "headless")
	_check(q.call("display_ok") == true, "the override cannot be needed: naming headless changes nothing")
	q.free()
	print("mode smoke guard %s" % ("passed" if fails == 0 else "FAILED (%d)" % fails))
	quit(0 if fails == 0 else 1)
