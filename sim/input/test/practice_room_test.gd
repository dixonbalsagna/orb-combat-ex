extends SceneTree
## The slide practice room's input side (docs/controls/skid-practice-room.md): the three rumbles, the D-pad inside the room only, and the kept rumble outside it. From the repo root:
##   godot --headless --path . --script res://sim/input/test/practice_room_test.gd
## Exit 0 if every check passes.

const PAD: int = 3
const TO: Dictionary = {"kind": "pad", "id": 3}

var fails: int = 0
var checks: int = 0
var n_send: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print("ok    " if c else "FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.clear_overrides()
	var sw: Dictionary = SimInputData.timing["switches"]
	for s in sw.keys():
		if typeof(sw[s]) == TYPE_BOOL:
			sw[s] = true   # in memory only: the D-pad's own moves are on, so swallowing them means something
	SimInputData.invalidate()
	SimHaptics.reset_skid_state()
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(PAD, "south", true)
	hub.pad_button(PAD, "south", false)
	_tick(hub)

	# the D-pad
	var outside: bool = false
	for d in ["dpad_left", "dpad_right", "dpad_down", "dpad_up"]:
		outside = outside or _dpad_moves(hub, d)
	ok(outside, "out of the room the D-pad still says its own moves")
	hub.set_practice_room(true)
	ok(hub.skid_rumble() == {"id": "light", "name": "Goes light", "liked": false, "liked_id": ""}, "the room opens on Goes light, nothing kept (%s)" % str(hub.skid_rumble()))
	for d in ["dpad_left", "dpad_right", "dpad_down", "dpad_up"]:
		ok(not _dpad_moves(hub, d), "in the room %s says no move" % d)
	hub.set_skid_liked("")
	hub.set_practice_room(false)
	hub.set_practice_room(true)
	_dpad(hub, "dpad_right")
	ok(str(hub.skid_rumble()["name"]) == "Two ticks", "right: Two ticks")
	_dpad(hub, "dpad_right")
	ok(str(hub.skid_rumble()["name"]) == "Off", "right again: Off")
	_dpad(hub, "dpad_right")
	ok(str(hub.skid_rumble()["name"]) == "Goes light", "and round to Goes light")
	_dpad(hub, "dpad_left")
	ok(str(hub.skid_rumble()["name"]) == "Off", "left goes the other way")
	_dpad(hub, "dpad_left")
	_dpad(hub, "dpad_up")
	ok(hub.skid_rumble() == {"id": "ticks", "name": "Two ticks", "liked": true, "liked_id": "ticks"}, "up keeps the one showing (%s)" % str(hub.skid_rumble()))
	_dpad(hub, "dpad_right")
	ok(str(hub.skid_rumble()["liked_id"]) == "ticks" and not bool(hub.skid_rumble()["liked"]), "trying another leaves the kept one")
	hub.set_practice_room(false)
	ok(SimHaptics.skid_pick(0) == "ticks" and SimHaptics.skid_pick(1) == "light", "out of the room the kept one is player one's; player two keeps the game's")
	SimHaptics.reset_skid_state()
	ok(SimHaptics.skid_liked(0) == "ticks", "a new match keeps it")

	# what the hands get, outside the room
	var got: Array = _slide("light")
	ok(got[0] == ["heavy"] and got[1] == ["light"], "Goes light: heavy, then light (%s)" % str(got))
	got = _slide("ticks")
	ok(got[0] == ["heavy"] and got[1] == ["rest", "tick", "rest", "tick", "rest", "heavy"], "Two ticks: heavy, then rest, tick, rest, tick, rest, heavy again (%s)" % str(got))
	got = _slide("off")
	ok(got[0].is_empty() and got[1].is_empty(), "Off: no dig rumble (%s)" % str(got))
	ok(not SimHaptics.skid_event_requests(_ev("fall", "up")).is_empty(), "Off keeps the failed stand's thud")

	# a change in the room is heard from the next slide, not the one under way
	SimHaptics.reset_skid_state()
	hub.set_practice_room(true)
	hub.set_skid_liked("")
	SimHaptics.set_skid_room(0, true)
	SimHaptics.skid_event_requests(_ev("dig_on", ""))
	var before: String = _name(SimHaptics.skid_frame(0, 10, TO, true, 1000, -100000))
	SimHaptics.skid_room_step(0, -1)   # to Off, mid-slide
	var during: String = _name(SimHaptics.skid_frame(0, 20, TO, true, 1200, -100000))
	SimHaptics.skid_event_requests(_ev("stop", ""))
	SimHaptics.skid_frame(0, 30, TO, true, 1400, -100000)
	SimHaptics.skid_event_requests(_ev("dig_on", ""))
	var after: String = _name(SimHaptics.skid_frame(0, 40, TO, true, 1600, -100000))
	ok(before == "heavy" and during == "heavy" and after == "", "a change mid-slide waits for the next one (%s, %s, %s)" % [before, during, after])
	hub.set_practice_room(false)
	hub.set_skid_liked("nonsense")
	ok(SimHaptics.skid_pick(0) == "light", "an unknown saved value is none")
	print("practice_room_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _tick(hub) -> SimIntent:
	var i: SimIntent = hub.intent(0)
	hub.intent(1)
	hub.consumed()
	return i


## Presses a D-pad button and lets go over a few ticks; true if any record differed from the resting one (or a target command was told).
func _dpad_moves(hub, name: String) -> bool:
	for k in range(40):
		_tick(hub)
	var rest: int = SimIntent.pack(_tick(hub))
	var moved: bool = false
	hub.pad_button(PAD, name, true)
	for k in range(30):
		if k == 4:
			hub.pad_button(PAD, name, false)
		var i: SimIntent = _tick(hub)
		if SimIntent.pack(i) != rest or i.taunt != 0 or i.targetCmd != 0:
			moved = true
	return moved


func _dpad(hub, name: String) -> void:
	hub.pad_button(PAD, name, true)
	_tick(hub)
	hub.pad_button(PAD, name, false)
	_tick(hub)


func _ev(text: String, kind: String):
	var e := SimState.FxEvent.new()
	e.type = "skid"
	e.text = text
	e.kind = kind
	e.actor = 0
	e.n = n_send
	return e


func _name(plan: Dictionary) -> String:
	if plan.is_empty():
		return ""
	var st: Dictionary = plan["steps"][0]
	if is_equal_approx(float(st["weak"]), 0.0) and is_equal_approx(float(st["strong"]), 0.0):
		return "rest"
	if float(st["seconds"]) < 0.1:
		return "tick"
	return "heavy" if float(st["strong"]) > 0.3 else "light"


## One slide with `style` kept: what the pad is sent while a let-go would not work, then once it would (each new thing once).
func _slide(style: String) -> Array:
	SimHaptics.reset_skid_state()
	SimHaptics.set_skid_liked(0, style)
	n_send += 1
	SimHaptics.skid_event_requests(_ev("dig_on", ""))
	var heard: Array = [[], []]
	var ms: int = 1000
	for t in range(100):
		if t == 40:
			SimHaptics.skid_event_requests(_ev("open", "up"))
		var p: String = _name(SimHaptics.skid_frame(0, t, TO, true, ms, -100000))
		var half: int = 0 if t < 40 else 1
		if p != "" and (heard[half].is_empty() or heard[half].back() != p):
			heard[half].append(p)
		ms += 16
	SimHaptics.skid_event_requests(_ev("stop", ""))
	SimHaptics.skid_frame(0, 101, TO, true, ms, -100000)
	return heard
