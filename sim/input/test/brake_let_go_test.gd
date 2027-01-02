extends SceneTree
## The skid's let-go and the dig's rumble (docs/controls/brake-let-go.md): real pad, key and touch events into the hub and the game's
## own host, both switches on for the test only. The sim's side of the skid is Simulation's and isn't checked here. From the repo root:
##   godot --headless --path . --script res://sim/input/test/brake_let_go_test.gd
## Exit 0 if every check passes.

var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _match(slot: int, device: String) -> SimHost:
	var h := SimHost.new()
	h.new_match(7, {"p1": slot != 0, "p2": slot != 1}, {"world": "arena", "intro": false, "horde": false, "brake": false})
	if device.begins_with("pad:"):
		h.hub.set_pad_preset(device.substr(4), slot)
	return h


## Run n ticks and count the times the fighter's intent turned its let-go on.
func _ticks(h: SimHost, n: int, slot: int = 0) -> int:
	var got: int = 0
	for k in range(n):
		var was: bool = h.S.fighters[slot].input.brakeLetGo
		h.tick(1280.0, 720.0)
		if h.S.fighters[slot].input.brakeLetGo and not was:
			got += 1
	return got


func _down(h: SimHost, slot: int, c: Array, on: bool) -> void:
	for x in c:
		match x[0]:
			"btn":
				h.hub.pad_button(10 + slot, x[1], on)
			"trg":
				h.hub.pad_trigger(10 + slot, x[1], 1.0 if on else 0.0)
			"key":
				h.hub.key(x[1], on)


## `held` goes down and stays; the fighter is thrown; then `c` is pressed, held 20 ticks and let go. Returns the let-goes seen.
func _run(slot: int, device: String, held: Array, c: Array, together: bool = false, throw: bool = true) -> int:
	var h: SimHost = _match(slot, device)
	var n: int = _ticks(h, 2, slot)
	if not together:
		_down(h, slot, held, true)
		n += _ticks(h, 20, slot)
	if throw:
		_throw(h, slot)
		n += _ticks(h, 3, slot)
	_down(h, slot, held + c if together else c, true)
	n += _ticks(h, 20, slot)
	_down(h, slot, held + c if together else c, false)
	n += _ticks(h, 10, slot)
	SimCore.dispose(h.S)
	return n


## The sim's own send, high enough that the flight outlasts the row (the air brake is off in these matches).
func _throw(h: SimHost, slot: int) -> void:
	var D = h.S.fighters[slot]
	D.y = WorldTerrain.groundY(h.S, D.x) + 1800.0
	DirLaunch.doLaunch(h.S, h.S.fighters[1 - slot], D, {"ux": 0.6, "uy": 0.8}, 2400.0, false)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.clear_overrides()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	var lt: Array = [["trg", "lt"]]
	var rt: Array = [["trg", "rt"]]
	var lb: Array = [["btn", "lb"]]
	var b: Array = [["btn", "east"]]
	var a: Array = [["btn", "south"]]

	# Off: nothing, and the packed intent never carries bit 42.
	sw["skidSignals"] = false
	SimInputData.timing["switches"] = sw
	ok(_run(0, "pad:arena", [], lt) == 0, "switch off: letting LT go says nothing")
	sw["skidSignals"] = true

	for slot in [0, 1]:
		var p: String = "player %d, " % (slot + 1)
		ok(_run(slot, "pad:arena", [], lt) == 1, p + "pad: letting LT go says it once")
		ok(_run(slot, "pad:arena", rt, lt) == 1, p + "pad: with RT held, letting LT go still says it")
		ok(_run(slot, "pad:arena", lt, rt) == 0, p + "pad: letting RT go over a held LT is nothing")
		ok(_run(slot, "pad:arena", lt, lb) == 0, p + "pad: letting LB go over a held LT is nothing")
		ok(_run(slot, "pad:arena", [], rt + lt, true) == 0, p + "pad: LT and RT together are a transformation, not a let-go")
		ok(_run(slot, "pad:simple-pad", [], b) == 1, p + "Simple: letting Guard go says it")
		ok(_run(slot, "pad:simple-pad", rt, b) == 1, p + "Simple: with RT held, letting Guard go says it")
		ok(_run(slot, "pad:simple-pad", [], a) == 0, p + "Simple: letting A (dodge) go is nothing: the button is Guard")
		ok(_run(slot, "pad:arena", [], lt, false, false) == 1, p + "pad: said when not thrown too: whether it counts is the sim's")
		ok(_old_hold(slot, "pad:arena", lt) == [1, 1], p + "pad: a hold from before the throw counts like any other")
		ok(_old_hold(slot, "pad:simple-pad", b) == [1, 1], p + "Simple: the same for Guard")
	ok(_run(0, "kb", [], [["key", "Space"]]) == 1, "keyboard: letting Space go says it")
	_held_signal(lt, rt, b, a)
	ok(_run(0, "kb", [], [["key", "Shift"]]) == 0, "keyboard: letting Shift (guard) go is nothing")

	# A toggle: the finger coming off is nothing, the second press is the let-go.
	var h: SimHost = _match(0, "pad:arena")
	_ticks(h, 2)
	_down(h, 0, lt, true)
	_ticks(h, 2)
	h.hub.set_hold_style("dodge", "toggle", 0)
	_throw(h, 0)
	_down(h, 0, lt, false)
	_ticks(h, 5)
	_down(h, 0, lt, true)
	_ticks(h, 5)
	var first: int = _ticks(h, 2)
	_down(h, 0, lt, false)
	var off: int = _ticks(h, 10)
	_down(h, 0, lt, true)
	var second: int = _ticks(h, 10)
	_down(h, 0, lt, false)
	var after: int = _ticks(h, 10)
	ok(first == 0 and off == 0 and second == 1 and after == 0, "toggle: only the second press says it (%d %d %d %d)" % [first, off, second, after])
	SimCore.dispose(h.S)

	_toggle_at_throw("pad:arena", lt, "dodge", "pad: LT")
	_toggle_at_throw("pad:simple-pad", b, "guard", "Simple: Guard")
	_toggle_at_throw("kb", [["key", "Space"]], "dodge", "keyboard: Space")
	_toggle_not_brake()

	# Every way a hold ends that isn't the player's finger.
	for way in ["lost pad", "lost focus", "pause", "style back to hold"]:
		h = _match(0, "pad:arena")
		_ticks(h, 2)
		_throw(h, 0)
		_ticks(h, 2)
		if way == "style back to hold":
			_down(h, 0, lt, true)
			_ticks(h, 2)
			h.hub.set_hold_style("dodge", "toggle", 0)
			_down(h, 0, lt, false)
			_down(h, 0, lt, true)
			_ticks(h, 2)
			_down(h, 0, lt, false)
			_ticks(h, 2)
			_down(h, 0, lt, true)
			_down(h, 0, lt, false)
			_ticks(h, 2)
		_down(h, 0, lt, true)
		_ticks(h, 20)
		var n: int = 0
		match way:
			"lost pad":
				h.hub.pad_disconnected(10)
			"lost focus":
				h.hub.release_all()
			"pause":
				_down(h, 0, lt, false)   # let go while the game is paused: the pause drops the edges when it ends
				h.hub.resume()
			"style back to hold":
				_down(h, 0, lt, false)   # toggled on, so the finger leaves it on
				n += _ticks(h, 2)
				h.hub.set_hold_style("dodge", "hold", 0)
		n += _ticks(h, 20)
		ok(n == 0, "%s: no let-go (%d)" % [way, n])
		SimCore.dispose(h.S)

	# A tick the sim doesn't step (hit-stop) keeps it; the step that takes it spends it.
	var lay := SimLayout.new(SimInputData.preset("arena"))
	lay.analog("pad:lt", 1.0)
	lay.build()
	lay.consumed()
	lay.analog("pad:lt", 0.0)
	var one: bool = lay.build().brakeLetGo
	var two: bool = lay.build().brakeLetGo
	lay.consumed()
	ok(one and two and not lay.build().brakeLetGo, "a frozen tick keeps the let-go, a taken one spends it")

	var i := SimIntent.new()
	i.brakeLetGo = true
	var back: SimIntent = SimIntent.unpack(SimIntent.pack(i))
	ok(back != null and back.brakeLetGo and SimIntent.canon(i).brakeLetGo and SimIntent.pack(SimIntent.new()) == SimIntent.pack(SimIntent.new()) and (SimIntent.pack(SimIntent.new()) >> 42) & 1 == 0, "the record carries it in bit 42")
	_pause(sw)
	_touch()
	_rumble(sw)
	print("brake_let_go_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## A pause, a lost window or an unplugged pad, with the fighter thrown (GD, 23 December): the brake's button is read again from the finger when the game goes on.
var _finger: Dictionary = {}   # control id -> the finger is on it, for the hub's finger_fn


func _finger_on(_device: int, control: String) -> bool:
	return bool(_finger.get(control, false))


## A match with the fighter thrown (no air brake, so the flight goes on) and the brake's button held. `c` is the key or pad control, `id` its control id.
func _thrown(device: String, c: Array, id: String, throw: bool = true) -> SimHost:
	var h := SimHost.new()
	h.new_match(7, {"p1": false, "p2": true}, {"world": "arena", "intro": false, "horde": false, "brake": false})
	if device.begins_with("pad:"):
		h.hub.set_pad_preset(device.substr(4), 0)
	h.hub.finger_fn = _finger_on
	_finger = {}
	_ticks(h, 2)
	if device.begins_with("pad:"):
		h.hub.pad_button(10, "l3", true)
		h.hub.pad_button(10, "l3", false)
	if throw:
		var D = h.S.fighters[0]
		D.y = WorldTerrain.groundY(h.S, D.x) + 1800.0
		DirLaunch.doLaunch(h.S, h.S.fighters[1], D, {"ux": 0.6, "uy": 0.8}, 2400.0, false)
	_ticks(h, 3)
	_down(h, 0, c, true)
	_finger[id] = true
	_ticks(h, 3)
	return h


## What the fighter's intent shows over n ticks: [digging on the last tick, let-goes, dodge edges].
func _watch(h: SimHost, n: int) -> Array:
	var let: int = 0
	var edges: int = 0
	for k in range(n):
		var was: bool = h.S.fighters[0].input.brakeLetGo
		h.tick(1280.0, 720.0)
		var i = h.S.fighters[0].input
		if i.brakeLetGo and not was:
			let += 1
		if i.dodge:
			edges += 1
	var last = h.S.fighters[0].input
	return [(int(last.stanceMask) & 8) != 0, let, edges]


func _pause(sw: Dictionary) -> void:
	var lt: Array = [["trg", "lt"]]
	var cases: Array = [["pad:arena", lt, "pad:lt", "pad: LT"], ["pad:simple-pad", [["btn", "east"]], "pad:east", "Simple: Guard"], ["kb", [["key", "Space"]], "kb:Space", "keyboard: Space"]]
	for c in cases:
		for still in [true, false]:
			var h: SimHost = _thrown(c[0], c[1], c[2])
			ok(h.S.fighters[0].state == "launched" and (int(h.S.fighters[0].input.stanceMask) & 8) != 0, "%s: thrown and held before the pause" % c[3])
			h.hub.release_all()   # the pause menu opening (or the window lost)
			h.hub.release_all()   # and again: a lost window opens the menu too
			if not still:
				_finger[c[2]] = false
				_down(h, 0, c[1], false)
			h.hub.resume()
			var after: Array = _watch(h, 4)
			if still:
				_finger[c[2]] = false
				_down(h, 0, c[1], false)
				var off: Array = _watch(h, 4)
				ok(after[0] and after[1] == 0 and after[2] == 0, "%s still down after a pause: the same hold, no new press (%s)" % [c[3], str(after)])
				ok(off[1] == 1, "%s: and its let-go still counts (%d)" % [c[3], off[1]])
			else:
				ok(not after[0] and after[1] == 0, "%s let go during a pause: the dig stops, and no let-go (%s)" % [c[3], str(after)])
			SimCore.dispose(h.S)

	# A toggle that was on stays on, with no finger on it; the second press is still the let-go.
	var h: SimHost = _thrown("pad:arena", [], "pad:lt")
	h.hub.set_hold_style("dodge", "toggle", 0)
	_ticks(h, 1)
	_down(h, 0, lt, true)
	_ticks(h, 1)
	_down(h, 0, lt, false)
	_ticks(h, 1)
	_finger = {}   # the finger is off it: the toggle holds it
	h.hub.release_all()
	h.hub.resume()
	var t1: Array = _watch(h, 3)
	_down(h, 0, lt, true)
	var t2: Array = _watch(h, 3)
	ok(t1[0] and t1[1] == 0 and t2[1] == 1, "a toggle that was on stays on, and its second press is the let-go (%s %s)" % [str(t1), str(t2)])
	SimCore.dispose(h.S)

	# An unplugged pad: the same pad comes back, LT still pulled.
	for still in [true, false]:
		h = _thrown("pad:arena", lt, "pad:lt")
		h.hub.release_all()
		h.hub.pad_disconnected(10)
		_finger["pad:lt"] = still
		h.hub.pad_button(10, "south", true)   # the press that brings it back
		h.hub.pad_button(10, "south", false)
		h.hub.resume()
		var back: Array = _watch(h, 4)
		ok(back[0] == still and back[1] == 0, "unplugged pad back, LT %s: digging %s, %d let-go(es)" % ["down" if still else "up", back[0], back[1]])
		SimCore.dispose(h.S)

	# Only the thrown fighter's brake: not thrown, a pause lets go as it always did; landed or a new match by the time it goes on, nothing is taken up; with the switch off, nothing is.
	h = _thrown("pad:arena", lt, "pad:lt", false)
	h.hub.release_all()
	h.hub.resume()
	ok(not _watch(h, 3)[0], "not thrown: a pause lets LT go, as before")
	SimCore.dispose(h.S)
	h = _thrown("pad:arena", lt, "pad:lt")
	h.hub.release_all()
	h.S.fighters[0].state = "free"
	h.hub.resume()
	ok(not _watch(h, 3)[0], "no longer thrown when the game goes on: not taken up")
	SimCore.dispose(h.S)
	sw["skidSignals"] = false
	h = _thrown("pad:arena", lt, "pad:lt")
	h.hub.release_all()
	h.hub.resume()
	ok(not _watch(h, 3)[0], "switch off: a pause lets LT go, as before")
	SimCore.dispose(h.S)
	sw["skidSignals"] = true

	# The keys' names go there and back with the host's own table.
	var all: bool = true
	for code in ["Space", "Period", "Shift", "Semicolon", "KeyE", "KeyQ", "Digit3", "Slash"]:
		var e := InputEventKey.new()
		e.physical_keycode = SimInputNames.keycode(code)
		all = all and RenderKeys.code(e) == code
	ok(all, "the key names read back as the host names them")


## A toggle on before the throw: the throw switches it off with no let-go, then the first press digs and the second lets go. One
## toggled on in the flight stays until the next send.
func _toggle_at_throw(device: String, c: Array, action: String, name: String) -> void:
	var h: SimHost = _match(0, device)
	_wake(h, device)
	h.hub.set_hold_style(action, "toggle", 0)
	_ticks(h, 2)
	_tap(h, c)
	ok(h.S.fighters[0].input.brakeHeld, name + " toggled on before the throw: held")
	_throw(h, 0)
	var n: int = _ticks(h, 30)
	ok(not h.S.fighters[0].input.brakeHeld and n == 0, "%s: the throw switches the toggle off, with no let-go (%d)" % [name, n])
	n = _tap(h, c)
	n += _ticks(h, 20)
	ok(h.S.fighters[0].input.brakeHeld and n == 0, "%s: the first press after digs, and stays on (%d)" % [name, n])
	ok(_tap(h, c) == 1 and not h.S.fighters[0].input.brakeHeld, name + ": the second press is the let-go")
	_tap(h, c)
	_throw(h, 0)
	n = _ticks(h, 5)
	ok(not h.S.fighters[0].input.brakeHeld and n == 0, "%s: sent again, it is switched off again (%d)" % [name, n])
	SimCore.dispose(h.S)


## A pad is only the hub's once it has pressed something (L3 does nothing here): the hold styles go to it from then on.
func _wake(h: SimHost, device: String) -> void:
	if device.begins_with("pad:"):
		h.hub.pad_button(10, "l3", true)
		h.hub.pad_button(10, "l3", false)
		_ticks(h, 2)


## Only the skid's button: a toggled guard on LB (Arena) is left on.
func _toggle_not_brake() -> void:
	var h: SimHost = _match(0, "pad:arena")
	_wake(h, "pad:arena")
	h.hub.set_hold_style("guard", "toggle", 0)
	_ticks(h, 2)
	_tap(h, [["btn", "lb"]])
	_throw(h, 0)
	_ticks(h, 5)
	ok((int(h.S.fighters[0].input.stanceMask) & SimStance.DEFENSIVE) != 0, "a toggled guard on LB is not the skid's button: it stays")
	SimCore.dispose(h.S)


## Press and let go, two ticks each. Returns the let-goes seen.
func _tap(h: SimHost, c: Array) -> int:
	_down(h, 0, c, true)
	var n: int = _ticks(h, 2)
	_down(h, 0, c, false)
	return n + _ticks(h, 2)


## Held before the throw: [let-goes when it is let go, let-goes after pressing again and letting go].
func _old_hold(slot: int, device: String, c: Array) -> Array:
	var h: SimHost = _match(slot, device)
	_ticks(h, 2, slot)
	_down(h, slot, c, true)
	_ticks(h, 20, slot)
	_throw(h, slot)
	_ticks(h, 3, slot)
	_down(h, slot, c, false)
	var first: int = _ticks(h, 5, slot)
	_down(h, slot, c, true)
	_ticks(h, 5, slot)
	_down(h, slot, c, false)
	var second: int = _ticks(h, 5, slot)
	SimCore.dispose(h.S)
	return [first, second]


## brakeHeld: the finger on the brake's button, whatever else is held, thrown or not.
func _held_now(device: String, c: Array) -> bool:
	var h: SimHost = _match(0, device)
	_ticks(h, 2)
	_down(h, 0, c, true)
	_ticks(h, 5)
	var on: bool = h.S.fighters[0].input.brakeHeld
	_down(h, 0, c, false)
	_ticks(h, 3)
	on = on and not h.S.fighters[0].input.brakeHeld
	SimCore.dispose(h.S)
	return on


func _held_signal(lt: Array, rt: Array, b: Array, a: Array) -> void:
	var lb: Array = [["btn", "lb"]]
	ok(_held_now("pad:arena", lt), "held: LT")
	ok(_held_now("pad:arena", rt + lt), "held: LT and RT together (a transformation's chord)")
	ok(_held_now("pad:arena", lt + lb), "held: LT with LB")
	ok(_held_now("pad:simple-pad", b), "held: Guard on Simple")
	ok(_held_now("pad:simple-pad", rt + b), "held: Guard on Simple with RT")
	ok(_held_now("kb", [["key", "Space"]]), "held: Space")
	ok(not _held_now("pad:arena", rt) and not _held_now("pad:simple-pad", a), "held: not RT alone, nor A on Simple")


func _touch() -> void:
	for c in [["touch-simple", "guard", 1], ["touch-full", "dodge", 1]]:
		for way in ["finger", "focus"]:
			var t := SimTouch.new()
			t.dp = 2.75
			t.set_preset(c[0])
			t.set_stance_oneshot(false)
			t.touch_down(2, 0.0, 0.0, c[1])
			var held: bool = false
			for k in range(10):
				held = t.build().brakeHeld
				t.consumed()
			ok(held, "%s: %s held" % [c[0], c[1]])
			if way == "finger":
				t.touch_up(2)
			else:
				t.release_all()
			var got: int = 0
			for k in range(10):
				if t.build().brakeLetGo:
					got += 1
				t.consumed()
			var want: int = c[2] if way == "finger" else 0
			ok(got == want, "%s: %s on %s: %d let-go(es), want %d" % [c[0], way, c[1], got, want])
	var f := SimTouch.new()
	f.dp = 2.75
	f.set_preset("touch-full")
	f.touch_down(1, 200.0, 800.0, "stick")
	f.build()
	f.consumed()
	f.touch_move(1, 900.0, 800.0)
	f.touch_up(1)
	var flicked: bool = false
	var dodged: bool = false
	for k in range(10):
		var i: SimIntent = f.build()
		flicked = flicked or i.brakeLetGo
		dodged = dodged or i.dodge
		f.consumed()
	ok(dodged and not flicked, "touch-full: a flick dodges and is no let-go (dodge %s, let-go %s)" % [dodged, flicked])


func _e(text: String, n: int, actor: int = 0) -> Dictionary:
	return {"type": "skid", "text": text, "kind": "up", "n": n, "actor": actor}


func _level(p: Dictionary) -> String:
	if p.is_empty():
		return ""
	var s: Dictionary = p["steps"][0]
	if float(s["strong"]) > 0.0:
		return "heavy"
	return "light" if float(s["weak"]) > 0.0 else "stop"


func _rumble(sw: Dictionary) -> void:
	var pad := {"kind": "pad", "id": 10}
	sw["hapticSkid"] = false
	SimHaptics.reset_skid_state()
	SimHaptics.event_requests(_e("dig_on", 1))
	ok(SimHaptics.skid_frame(0, 10, pad, true, 1000, -10000).is_empty(), "rumble, switch off: nothing")
	sw["hapticSkid"] = true
	SimHaptics.reset_skid_state()
	SimHaptics.event_requests(_e("dig_on", 1))
	var p: Dictionary = SimHaptics.skid_frame(0, 10, pad, true, 1000, -10000)
	ok(_level(p) == "heavy" and p["id"] == 10 and float(p["steps"][0]["seconds"]) > 0.15, "rumble: a dig is heavy")
	ok(SimHaptics.skid_frame(0, 11, pad, true, 1050, -10000).is_empty(), "rumble: not renewed before its time")
	ok(_level(SimHaptics.skid_frame(0, 17, pad, true, 1100, -10000)) == "heavy", "rumble: renewed while the dig goes on")
	ok(SimHaptics.skid_frame(0, 17, pad, true, 1500, -10000).is_empty(), "rumble: a paused sim renews nothing")
	SimHaptics.event_requests(_e("open", 1))
	ok(_level(SimHaptics.skid_frame(0, 18, pad, true, 1510, -10000)) == "light", "rumble: once a let-go would work, the heavy motor stops")
	SimHaptics.event_requests(_e("close", 1))
	ok(_level(SimHaptics.skid_frame(0, 19, pad, true, 1520, -10000)) == "heavy", "rumble: heavy again if it closes")
	ok(SimHaptics.skid_frame(0, 30, pad, true, 2000, 1900).is_empty(), "rumble: a blow's pulse plays first")
	ok(_level(SimHaptics.skid_frame(0, 40, pad, true, 2100, 1900)) == "heavy", "rumble: and the dig comes back after it")
	var later: Dictionary = _e("open", 1)
	later["kind"] = "takeoff"
	SimHaptics.event_requests(later)
	ok(_level(SimHaptics.skid_frame(0, 41, pad, true, 2200, -10000)) == "heavy", "rumble: a later step's window is not the get-up's")
	SimHaptics.event_requests(_e("dig_off", 1))
	ok(_level(SimHaptics.skid_frame(0, 42, pad, true, 2210, -10000)) == "stop" and SimHaptics.skid_frame(0, 43, pad, true, 2400, -10000).is_empty(), "rumble: off the dig it stops, once")
	SimHaptics.event_requests(_e("dig_on", 2))
	ok(_level(SimHaptics.skid_frame(0, 50, pad, true, 3000, -10000)) == "heavy", "rumble: the next send's dig starts heavy, whatever the last one reached")
	var th: Array = SimHaptics.event_requests(_e("fall", 2))
	ok(th.size() == 1 and th[0]["kind"] == "landing_thud" and SimHaptics.skid_frame(0, 51, pad, true, 3010, 3010).is_empty(), "rumble: a failed stand is one thud, and nothing cuts it")
	SimHaptics.event_requests(_e("open", 3, 1))
	SimHaptics.event_requests(_e("dig_on", 3, 1))
	ok(_level(SimHaptics.skid_frame(1, 60, {"kind": "pad", "id": 11}, true, 4000, -10000)) == "light", "rumble: LT pressed after the window opened is light at once, on player two's pad")
	ok(_level(SimHaptics.skid_frame(1, 61, {"kind": "pad", "id": 11}, false, 4100, -10000)) == "stop", "rumble: the haptics option off stops it")
	ok(SimHaptics.skid_frame(1, 62, {"kind": "keyboard", "id": -1}, true, 4200, -10000).is_empty(), "rumble: nothing on a keyboard")
	SimHaptics.event_requests(_e("dig_on", 4))
	SimHaptics.skid_frame(0, 70, pad, true, 5000, -10000)
	ok(_level(SimHaptics.skid_frame(0, 1, pad, true, 5200, -10000)) == "stop", "rumble: a new match ends it")
	sw["hapticSkid"] = false
