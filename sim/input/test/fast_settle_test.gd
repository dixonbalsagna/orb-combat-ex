extends SceneTree
## Headless checks for the adaptive settle (switches.fastSettle, off on main; strike.fastAt; docs/controls/settle-study.md; Game Design's ruling, rule-of-cool-map.md "The stick's speed" round 2): with the quick read, a stick at full as it passes
## the line is read on that tick, one still on its way after the settle; the D-pad, the arrows and the strike keys are full when pressed (R32b: the same tick as a stick snapped to full); a press in a live sim
## changes it on that tick; with the switch off, the quick read off, or no fastAt in the data, nothing moves. From the repo root:
##   godot --headless --path . --script res://sim/input/test/fast_settle_test.gd
## Exit 0 if every check passes.

const PRESS: int = 10

var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.clear_overrides()
	_data()
	_cfg(true, 0.98)
	_full_and_creeping()
	_line()
	_direction()
	_law()
	_mirrors()
	_live()
	_cfg(true, 0.98, false)
	_switch_off()
	_cfg(true, -1.0)
	_without()
	_cfg(false, 0.98)
	_off()
	print("fast_settle_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## quickRead on or off; fastAt set, or erased when below 0; the adaptive switch on or off. Right stick on, settleQuick 1, settle 2.
func _cfg(quick: bool, fast: float, adaptive: bool = true) -> void:
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = true
	sw["quickRead"] = quick
	sw["fastSettle"] = adaptive
	SimInputData.timing["switches"] = sw
	var st: Dictionary = SimInputData.timing.get("strike", {})
	st["settleQuick"] = 1
	st["settle"] = 2
	if fast < 0.0:
		st.erase("fastAt")
	else:
		st["fastAt"] = fast
	SimInputData.timing["strike"] = st
	SimInputData.clear_overrides()
	SimInputData.invalidate()


func _data() -> void:
	ok(absf(float(SimInputData.timing.get("strike", {}).get("fastAt", -1.0)) - 0.98) < 0.0001, "data: strike.fastAt is 0.98")
	ok(int(SimInputData.timing.get("strike", {}).get("settleQuick", -1)) == 1, "data: strike.settleQuick stays 1")


## The tick the strike starts (rsStart) on an arena pad whose right stick follows `path` from tick PRESS, or -1. Also returns its direction.
func _start(path: Array, preset: String = "arena") -> Dictionary:
	var l: SimLayout = SimLayout.new(SimInputData.preset(preset))
	var out: Dictionary = {"start": -1, "dir": 0}
	for t in range(PRESS + path.size() + 8):
		var v: Vector2 = Vector2.ZERO
		if t >= PRESS and t - PRESS < path.size():
			v = path[t - PRESS]
		l.axis("pad:rs", v.x, v.y)
		var i: SimIntent = l.build()
		if i.rsStart and int(out["start"]) < 0:
			out["start"] = t - PRESS
			out["dir"] = i.rsDir
		l.consumed()
	return out


func _hold(v: Vector2, n: int = 6) -> Array:
	var out: Array = []
	for k in range(n):
		out.append(v)
	return out


func _full_and_creeping() -> void:
	ok(int(_start(_hold(Vector2(1.0, 0.0)))["start"]) == 0, "full: a stick snapped to full starts on the tick it passes the line")
	var ramp2: Array = [Vector2(0.5, 0.0)] + _hold(Vector2(1.0, 0.0))
	ok(int(_start(ramp2)["start"]) == 1, "full: a two-tick push that arrives full as it passes starts then (tick 1)")
	var creep: Array = [Vector2(0.5, 0.0), Vector2(0.75, 0.0), Vector2(0.9, 0.0)] + _hold(Vector2(1.0, 0.0))
	ok(int(_start(creep)["start"]) == 2, "creeping: past the line at 0.75, it waits the settle: one tick after it passes (tick 2)")
	var short: Array = _hold(Vector2(0.9, 0.0))
	ok(int(_start(short)["start"]) == 1, "short throw: a push that never reaches full is read after the settle, as before")


func _line() -> void:
	ok(int(_start(_hold(Vector2(0.99, 0.0)))["start"]) == 0, "the line: raw 0.99 is full")
	ok(int(_start(_hold(Vector2(0.97, 0.0)))["start"]) == 1, "the line: raw 0.97 is not")
	ok(int(_start(_hold(Vector2(0.7071, 0.7071)))["start"]) == 0, "the line: it is the length that counts: a full diagonal is full")


func _direction() -> void:
	var good: bool = true
	for ang in [0.0, 90.0, 180.0, 270.0, 30.0, -30.0, 150.0, 240.0]:
		var v := Vector2(cos(deg_to_rad(ang)), sin(deg_to_rad(ang)))
		var r: Dictionary = _start(_hold(v))
		good = good and int(r["start"]) == 0 and int(r["dir"]) == SimStrikeRead.quadrant(v.x, v.y)
	ok(good, "direction: a full push at eight angles reads its quadrant on the first tick")


## The no-claw law is untouched: a face press just before still holds the strike R.
func _law() -> void:
	var rev: int = SimInputData.ti(["strike", "reverseLockout"], 8)
	var l: SimLayout = SimLayout.new(SimInputData.preset("arena"))
	var start: int = -1
	for t in range(40):
		if t == PRESS - 1:
			l.press("pad:west")
		if t == PRESS + 1:
			l.release("pad:west")
		l.axis("pad:rs", 1.0 if t >= PRESS and t < PRESS + 20 else 0.0, 0.0)
		var i: SimIntent = l.build()
		if i.rsStart and start < 0:
			start = t
		l.consumed()
	ok(start >= PRESS - 1 + rev, "law: a full push a tick after a face press waits R = %d (face at %d, start %d)" % [rev, PRESS - 1, start])


## R32b as re-worded: the D-pad, the arrows and the strike key answer on the same tick as a stick at full.
func _mirrors() -> void:
	var stick: int = int(_start(_hold(Vector2(1.0, 0.0)))["start"])
	var cases: Array = []
	var d: SimLayout = SimLayout.new(SimInputData.preset("arena"))
	d.set_mirror_dpad(true)
	cases.append(["the D-pad", d, "pad:dpad_right"])
	cases.append(["the arrows", SimLayout.new(SimInputData.preset("kb-solo")), "kb:ArrowRight"])
	cases.append(["the shared keyboard's strike key", SimLayout.new(SimInputData.preset("kb-shared-p1")), "kb:KeyB"])
	var pr: Dictionary = SimInputData.preset("arena").duplicate(true)
	pr["bindings"].append({"controls": ["pad:r3"], "action": "strike_key"})   # bound as strike_gate_test binds it
	cases.append(["a pad's strike button", SimLayout.new(pr), "pad:r3"])
	for c in cases:
		var l: SimLayout = c[1]
		var got: int = -1
		for t in range(30):
			if t == PRESS:
				l.press(String(c[2]))
			var i: SimIntent = l.build()
			if i.rsStart and got < 0:
				got = t - PRESS
			l.consumed()
		ok(got == stick and got == 0, "R32b: %s starts on the same tick as a stick at full (%d, stick %d)" % [c[0], got, stick])


## A full push in a live sim: the game takes it on that tick (press_ack and the strike's cue in the same step).
func _live() -> void:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(7, "south", true)
	hub.pad_button(7, "south", false)
	hub.take_joins()
	hub.set_humans(true, false)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, hub.setup().merged({"horde": false}))
	var a = S.fighters[0]
	var b = S.fighters[1]
	b.x = SimWrap.wrap(a.x + 110.0)
	b.y = a.y
	for t in range(240):
		SimCore.step(S, [hub.intent(0), SimIntent.new()])
		hub.consumed()
		S.out.fx.clear()
		if not SimCore.ended(S) and a.state == "free" and t > 30:
			break
	hub.pad_stick_right(7, 1.0 if SimWrap.sdx(a.x, b.x) >= 0.0 else -1.0, 0.0)
	var i: SimIntent = hub.intent(0)
	SimCore.step(S, [i, SimIntent.new()])
	var acked: bool = false
	for e in S.out.fx:
		if String(e.type) == "cue" and String(e.kind) == "press_ack" and int(e.actor) == 0:
			acked = true
	SimCore.dispose(S)
	ok(i.rsStart and acked, "live: a full push changes the sim on its own tick (rsStart %s, press_ack in that step %s)" % [str(i.rsStart), str(acked)])


## The adaptive switch off (main today): as before, with the line in the data or not.
func _switch_off() -> void:
	ok(not SimInputData.fast_settle_on(), "switch off: it reads off")
	ok(int(_start(_hold(Vector2(1.0, 0.0)))["start"]) == 1, "switch off: a full push waits the settle, as before")
	var d: SimLayout = SimLayout.new(SimInputData.preset("kb-solo"))
	var got: int = -1
	for t in range(30):
		if t == PRESS:
			d.press("kb:ArrowRight")
		var i: SimIntent = d.build()
		if i.rsStart and got < 0:
			got = t - PRESS
		d.consumed()
	ok(got == 1, "switch off: the arrows too (%d)" % got)


## The data without fastAt: as before (settle 1 under the quick read).
func _without() -> void:
	ok(int(_start(_hold(Vector2(1.0, 0.0)))["start"]) == 1, "no fastAt: a full push waits the settle, as before")
	var d: SimLayout = SimLayout.new(SimInputData.preset("kb-solo"))
	var got: int = -1
	for t in range(30):
		if t == PRESS:
			d.press("kb:ArrowRight")
		var i: SimIntent = d.build()
		if i.rsStart and got < 0:
			got = t - PRESS
		d.consumed()
	ok(got == 1, "no fastAt: the arrows too (%d)" % got)


## The switch off: the shipped settle 2, fastAt or not.
func _off() -> void:
	ok(int(_start(_hold(Vector2(1.0, 0.0)))["start"]) == 2, "off: with the quick read off a full push waits the shipped settle 2")
