extends SceneTree
## The base of World's check scripts (World, 2026-11-28): a check cannot hang a gate. A script error stops _init before the run is ended, and a headless SceneTree that nobody quits runs for ever (probe.gd held every
## gate that way). So a check ends with end_check() instead of quit(). If the first frame arrives without it, the run ends here, as a failure, with a verdict line the gates read (tools/gate.mjs --verdict).
## An endless loop inside a check would still hang it: no frame arrives.

var _ended: bool = false


func end_check(code: int = 0) -> void:
	_ended = true
	quit(code)


func _process(_delta: float) -> bool:
	if not _ended:
		print("the script stopped before its end (see SCRIPT ERROR above)")
		print("EXIT GUARD: 1 check(s) failed")
		quit(1)
	return true
