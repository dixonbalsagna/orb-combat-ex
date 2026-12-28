extends SceneTree
## The air brake from a held button, end to end (docs/controls/brake-held.md): real pad and key events into the hub, the game's own
## host (SimHost.tick, so its "you're thrown" word to the hub is in the loop) and the sim's own send (DirLaunch.doLaunch), with the
## shipped data. A sent fighter who holds LT brakes whatever RT is doing; on a Simple pad Guard held brakes. From the repo root:
##   godot --headless --path . --script res://sim/input/test/brake_held_test.gd
## Exit 0 if every check passes.

var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


## One match, the thrown fighter `slot` a human on `device` ("pad:<preset>" or "kb").
func _match(slot: int, device: String) -> SimHost:
	var h := SimHost.new()
	h.new_match(7, {"p1": slot != 0, "p2": slot != 1}, {"world": "arena", "intro": false, "horde": false, "brake": true})
	if device.begins_with("pad:"):
		h.hub.set_pad_preset(device.substr(4), slot)
	return h


func _ticks(h: SimHost, n: int) -> void:
	for k in range(n):
		h.tick(1280.0, 720.0)


func _send(h: SimHost, slot: int) -> void:
	var D = h.S.fighters[slot]
	D.y = WorldTerrain.groundY(h.S, D.x) + 900.0
	DirLaunch.doLaunch(h.S, h.S.fighters[1 - slot], D, {"ux": 0.6, "uy": 0.8}, 2400.0, false)


## Controls: [kind, name] pairs. kind "btn" a pad button, "trg" a pad trigger, "key" a key.
func _down(h: SimHost, slot: int, c: Array, on: bool) -> void:
	for x in c:
		match x[0]:
			"btn":
				h.hub.pad_button(10 + slot, x[1], on)
			"trg":
				h.hub.pad_trigger(10 + slot, x[1], 1.0 if on else 0.0)
			"key":
				h.hub.key(x[1], on)


## `before` is held for 40 ticks, then the fighter is sent, then `after` is pressed 3 ticks later and all is held. Returns
## {braked: the brake started, mask: the sent fighter's stance mask on its first braking tick (or the last sent tick)}.
func _run(slot: int, device: String, before: Array, after: Array) -> Dictionary:
	var h: SimHost = _match(slot, device)
	_ticks(h, 2)
	_down(h, slot, before, true)
	_ticks(h, 40)
	_send(h, slot)
	_ticks(h, 3)
	_down(h, slot, after, true)
	var r := {"braked": false, "mask": -1, "guard": false}
	for k in range(60):
		h.tick(1280.0, 720.0)
		var D = h.S.fighters[slot]
		if D.state != "launched" and not r.braked:
			break
		r.mask = int(D.input.stanceMask)
		r.guard = bool(D.input.guard)
		if D.brk.on:
			r.braked = true
			break
	SimCore.dispose(h.S)
	return r


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.clear_overrides()
	var lt: Array = [["trg", "lt"]]
	var rt: Array = [["trg", "rt"]]
	var b: Array = [["btn", "east"]]    # Guard on the Simple pad
	var a: Array = [["btn", "south"]]   # Dodge on the Simple pad
	var space: Array = [["key", "Space"]]
	var e: Array = [["key", "KeyE"]]
	for slot in [0, 1]:
		var p: String = "player %d, " % (slot + 1)
		# The harness proves itself: LT alone already brakes.
		ok(_run(slot, "pad:arena", [], lt).braked, p + "pad: LT alone brakes")
		# RT held as you're thrown.
		ok(_run(slot, "pad:arena", rt, lt).braked, p + "pad: RT held when thrown, then LT: brakes")
		ok(_run(slot, "pad:arena", [], rt + lt).braked, p + "pad: RT and LT pressed together once thrown: brakes")
		ok(_run(slot, "pad:arena", lt, rt).braked, p + "pad: LT held, then RT once thrown: still brakes")
		var none: Dictionary = _run(slot, "pad:arena", rt, [])
		ok(not none.braked and none.mask == 4, p + "pad: RT alone while thrown is no brake (mask %d)" % none.mask)
		# Simple pad: Guard is the brake while thrown.
		var g: Dictionary = _run(slot, "pad:simple-pad", [], b)
		ok(g.braked and g.mask == 8 and g.guard, p + "Simple: Guard held brakes (mask %d, guard %s)" % [g.mask, g.guard])
		ok(_run(slot, "pad:simple-pad", b, []).braked, p + "Simple: Guard held from before the throw brakes")
		ok(_run(slot, "pad:simple-pad", rt, b).braked, p + "Simple: RT held when thrown, then Guard: brakes")
		ok(_run(slot, "pad:simple-pad", rt, a).braked, p + "Simple: RT held when thrown, then A (dodge): brakes")
	ok(_run(0, "kb", [], space).braked, "keyboard: Space alone brakes")
	ok(_run(0, "kb", e, space).braked, "keyboard: E (power) held when thrown, then Space: brakes")
	# Left as it was: a guard pressed after LT is the newer choice, and keeps the guard.
	var lb: Dictionary = _run(0, "pad:arena", lt, [["btn", "lb"]])
	ok(not lb.braked and lb.mask == 1 and lb.guard, "pad: LB pressed after LT is the guard, not the brake (mask %d)" % lb.mask)
	# Not thrown, nothing changes: RT over LT is charging, Guard on Simple is the guard.
	for c in [["pad:arena", rt, lt, 4], ["pad:simple-pad", [], b, 1], ["pad:simple-pad", rt, b, 4], ["pad:arena", [], lt, 8]]:
		var h: SimHost = _match(0, c[0])
		_ticks(h, 2)
		_down(h, 0, c[1], true)
		_ticks(h, 20)
		_down(h, 0, c[2], true)
		_ticks(h, 20)
		var m: int = int(h.S.fighters[0].input.stanceMask)
		ok(m == int(c[3]), "not thrown, %s: mask %d, want %d" % [c[0], m, c[3]])
		SimCore.dispose(h.S)
	# Touch (parked, ADR 0011): the same rule. Simple: Guard with Power held. Full: the Dodge button held with Power.
	for c in [["touch-simple", "guard"], ["touch-full", "dodge"]]:
		for sent in [false, true]:
			var t := SimTouch.new()
			t.dp = 2.75
			t.set_preset(c[0])
			t.set_stance_oneshot(false)
			t.set_sent(sent)
			t.touch_down(1, 600.0, 300.0, "power")
			for k in range(20):
				t.build()
				t.consumed()
			t.touch_down(2, 0.0, 0.0, c[1])
			var i: SimIntent = null
			for k in range(20):
				i = t.build()
				t.consumed()
			var want: int = 8 if sent else 4
			ok(i.stanceMask == want, "%s: Power then %s, sent %s: mask %d, want %d" % [c[0], c[1], sent, i.stanceMask, want])
	print("brake_held_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
