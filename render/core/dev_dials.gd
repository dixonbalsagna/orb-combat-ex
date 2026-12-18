class_name DevDials
extends RefCounted
## Orb's six dials, for their own copy only (Tools, 2026-12-14; data/dev/dials.json; docs/tools/dev-dials.md). The developer keys' (render/core/main.gd dev_keys)
## newest members: Ctrl+F3 the speed effects (VFX: off, the copies and tracers the game plays, the full pick with the flight lines; a view setting that does not touch the replay), F5 how fast a felled enemy's place refills and the new body arrives, F12 the calm picture's top speed in a fight, Ctrl+F12 the lunge camera,
## old or new, and (2026-12-17, Camera's height tilt) Ctrl+F5 how much ground the picture keeps at the bottom when flying up, Ctrl+F4 how far it may tip down. Each has three steps; a press goes to the next, Shift goes back. The step shows on the screen for a few seconds (HudView) and in the F3 readout,
## and a dial off its start step prints in the report's Settings line (UiFeedback.extra_settings), so a report says where the dials ended up.
##
## Off with the developer keys: main never makes a press reach here, and nothing here reads a file or touches anything until a dial is first pressed.
## A dial never pressed writes nothing. The arrival dial writes the pack's refill numbers into the loaded horde.json (SimHorde.data().respawn), so it is the one
## dial that changes the fight and not only the picture: while it is off its start step the match's report file is still written but says "replayExact": false (its replay would not play back),
## and in a network match it is put back to the file's own at once (two PCs on different numbers would part). The four camera dials set a plain variable on the
## split rig (Camera's: pile_top_speed, lunge_gentle, ht_horizon, ht_cap); a build whose rig has no such variable says so on the screen and does nothing.

const FILE: String = "res://data/dev/dials.json"
const NOTE_S: float = 3.0
const NAMES: Array = ["arrival", "top_speed", "lunge", "horizon", "cap", "speed"]
const RIG_VAR: Dictionary = {"top_speed": "pile_top_speed", "lunge": "lunge_gentle", "horizon": "ht_horizon", "cap": "ht_cap"}
const RIG_VALUE: Dictionary = {"top_speed": "widths", "lunge": "mode", "horizon": "value", "cap": "degrees"}   # the key of a step that holds the number the rig variable is set to

var step: Dictionary = {}        # dial name to its step, 1 to 3
var note_text: String = ""
var note_left: float = 0.0
var _d: Dictionary = {}
var _loaded: bool = false
var _touched: Dictionary = {}    # dials that have been pressed
var _file_arrival: Dictionary = {}   # horde.json's own respawn ticks and speedMul, kept the first time the arrival dial writes


func load_data() -> bool:
	if _loaded:
		return not _d.is_empty()
	_loaded = true
	if not FileAccess.file_exists(FILE):
		return false
	var j = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not (j is Dictionary) or not (j.get("dials") is Dictionary):
		return false
	for n in NAMES:
		var dd = j.dials.get(n)
		if not (dd is Dictionary) or not (dd.get("steps") is Array) or dd.steps.size() != 3:
			return false
		step[n] = int(dd.start)
	_d = j.dials
	return true


## The step a dial begins on.
func start_of(n: String) -> int:
	load_data()
	return int(_d[n].start) if _d.has(n) else 1


## A key press (main's _unhandled_input, developer keys on, no Alt). True when the key is a dial's, handled here.
func press(code: String, shift: bool, ctrl: bool, main: Node) -> bool:
	var n: String = ""
	if code == "F5":
		n = "horizon" if ctrl else "arrival"
	elif code == "F4" and ctrl:
		n = "cap"   # Ctrl+F4 did what F4 does (the feed); no key of its own, so the dial takes it
	elif code == "F12":
		n = "lunge" if ctrl else "top_speed"
	elif code == "F3" and ctrl:
		n = "speed"   # the speed effects (VFX's dash trails and the rest of the pick); plain F3 stays the frame readout
	else:
		return false
	if not load_data():
		_note("DIALS: data/dev/dials.json is missing or wrong")
		return true
	if n == "arrival" and main.host.lan != null:
		_note("ARRIVAL SPEED: not in a network match")
		return true
	step[n] = (int(step[n]) - 1 + (2 if shift else 1)) % 3 + 1
	_touched[n] = true
	apply(main)
	_note(_text(n, main))
	return true


## The dials' effects, now and each frame (main.frame): only for a dial that has been pressed.
func apply(main: Node) -> void:
	if not _loaded or _touched.is_empty():
		return
	if _touched.has("arrival"):
		if main.host.lan != null and int(step.arrival) != start_of("arrival"):
			step.arrival = start_of("arrival")   # a network match plays the file's own numbers, on both PCs
		_apply_arrival(main)
		if int(step.arrival) != start_of("arrival"):
			main.host.recorder.exact = false   # a match with other refill numbers than the file's is still reported, but its replay is flagged: it would not play back on the data
	if _touched.has("speed"):
		var hub = main.host.vfx
		if hub != null and hub.has_method("set_speed_pick"):
			hub.set_speed_pick(int(_d.speed.steps[int(step.speed) - 1].get("level", 1)))   # a view setting only: nothing the sim hashes, so a replay is still exact
	for n in RIG_VAR:
		if _touched.has(n):
			var raw = _d[n].steps[int(step[n]) - 1].get(RIG_VALUE[n], 0)
			var v = int(raw) if n == "lunge" else float(raw)
			var rig = main.split_rig
			if RIG_VAR[n] in rig and rig.get(RIG_VAR[n]) != v:
				rig.set(RIG_VAR[n], v)


func _apply_arrival(main: Node) -> void:
	var r = SimHorde.data().get("respawn")
	if not (r is Dictionary):
		return
	if _file_arrival.is_empty():
		_file_arrival = {"ticks": r.get("ticks"), "speedMul": r.get("speedMul")}
	var s: Dictionary = _d.arrival.steps[int(step.arrival) - 1]
	r["ticks"] = (float(s.ticks) if typeof(_file_arrival.ticks) == TYPE_FLOAT else int(s.ticks)) if s.has("ticks") else _file_arrival.ticks
	r["speedMul"] = float(s.speedMul) if s.has("speedMul") else _file_arrival.speedMul


## Every dial back to its start step, and the file's own numbers (the check, and a network match).
func reset(main: Node) -> void:
	for n in NAMES:
		if step.has(n):
			step[n] = start_of(n)
	apply(main)
	_touched = {}


## Whether the dial is off its start step (so a report names it).
func moved(n: String) -> bool:
	return _loaded and step.has(n) and int(step[n]) != start_of(n)


## The report's Settings parts: "dial_arrival=3" for each dial off its start step, in name order.
func settings_parts() -> PackedStringArray:
	var out := PackedStringArray()
	for n in ["arrival", "cap", "horizon", "lunge", "speed", "top_speed"]:
		if moved(n):
			out.append("dial_%s=%d" % [n, int(step[n])])
	return out


## What the F3 readout shows: all three, always (developer keys on).
func line() -> String:
	if not load_data():
		return "dials: data/dev/dials.json missing"
	var parts: PackedStringArray = []
	for n in NAMES:
		parts.append("%s %d/3 %s" % [String(_d[n].label).to_lower(), int(step[n]), String(_d[n].steps[int(step[n]) - 1].label)])
	return "dials: " + ",  ".join(parts)


## A frame's end: the note's time runs down, the dials hold (a new match, a network match).
func frame(main: Node, dt: float) -> void:
	note_left = maxf(0.0, note_left - dt)
	apply(main)


func _text(n: String, main: Node) -> String:
	var s: String = "%s  %d of 3  %s" % [String(_d[n].label), int(step[n]), String(_d[n].steps[int(step[n]) - 1].label)]
	if RIG_VAR.has(n) and not (RIG_VAR[n] in main.split_rig):
		s += "  (this build's camera has no such switch yet)"
	elif n == "arrival":
		var st: Dictionary = _d.arrival.steps[int(step.arrival) - 1]
		var r = SimHorde.data().get("respawn", {})
		s += "  (refill after %d ticks, arrives at %.1f of flat out)" % [int(r.get("ticks", 0)), float(r.get("speedMul", 0.0))]
		if int(step.arrival) != start_of("arrival"):
			s += "  - this match's replay is flagged not exact"
	return s


func _note(t: String) -> void:
	note_text = t
	note_left = NOTE_S
