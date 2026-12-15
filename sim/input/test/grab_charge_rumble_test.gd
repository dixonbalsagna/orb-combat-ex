extends SceneTree
## Headless checks for the grab-and-charges trial's pad (docs/controls/beam-struggle-rumble.md; the trial's switch is data/director/interrupts.json grabCharge.enabled, Encounter's brief 1, off on main): the plant tick
## (Encounter's charge_plant cue, "b" or "stick") is one light pulse with the charge's look, 4 ticks later and only if still held, and "Hold longer" says nothing for a stick press that lunged before it planted. The cues are
## handed to SimHaptics.requests between the hub's intent and take_haptics, as the host does each tick. From the repo root:
##   godot --headless --path . --script res://sim/input/test/grab_charge_rumble_test.gd
## Exit 0 if every check passes.

const PAD: int = 7
const AT: int = 30   # the tick the stick or button goes down in every run

var fails: int = 0
var checks: int = 0
var _had: bool = false
var _was = null


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.pin_switches_off()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = true
	sw["hapticRefused"] = true
	sw["chargeLostCue"] = true
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	var data: Dictionary = DirInterrupt.data()
	_had = data.has("grabCharge")
	_was = data.get("grabCharge")
	_cues()
	_trial(false)
	_hold_off()
	_trial(true)
	_hold_on()
	_real()
	_plant()
	_plan()
	if _had:
		data["grabCharge"] = _was
	else:
		data.erase("grabCharge")
	SimInputData.pin_switches_off()
	print("grab_charge_rumble_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _trial(on: bool) -> void:
	DirInterrupt.data()["grabCharge"] = {"enabled": on}


func _cues() -> void:
	SimHaptics.take_heard(0)
	SimHaptics.take_heard(1)
	ok(SimHaptics.requests("lunge_light", 0, 1, "lunge", 6.0).is_empty() and SimHaptics.requests("charge_plant", 1, 0, "b", 0.0).is_empty(), "cues: neither asks for a pulse by itself")
	var a: Dictionary = SimHaptics.take_heard(0)
	var b: Dictionary = SimHaptics.take_heard(1)
	ok(a["lunge"] and a["plant"] == "" and not b["lunge"] and b["plant"] == "b", "cues: each is noted for its actor's slot: %s %s" % [str(a), str(b)])
	ok(not SimHaptics.take_heard(0)["lunge"] and SimHaptics.take_heard(1)["plant"] == "", "cues: and taken once")
	SimHaptics.requests("charge_plant", 0, 1, "stick", 0.0)
	ok(SimHaptics.take_heard(0)["plant"] == "stick", "cues: a stick plant")
	ok(SimHaptics.requests("charge_plant", -1, 0, "b", 0.0).is_empty() and SimHaptics.requests("lunge_heavy", 2, 0, "lunge", 0.0).is_empty(), "cues: only slots 0 and 1")


## One pad through the hub. `stick` > 0: the right stick is out for that many ticks from AT; `b` > 0: B is held that long from AT. `cues` is {ticks after AT: [[name, text]]}, handed over after that tick's intent.
## `guard` >= 0 presses guard that many ticks after AT; `release_all` >= 0 lets everything go then. Returns {pulses: [ticks after AT of charge_plant], short: hold_short count, rows: [codes], start: the rsStart tick after AT or -99, sig: ticks B read as held}.
func _run(stick: int, b: int, cues: Dictionary, guard: int = -1, release_all: int = -1) -> Dictionary:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(PAD, "south", true)
	hub.pad_button(PAD, "south", false)
	hub.take_joins()
	hub.set_humans(true, false)
	SimHaptics.take_heard(0)
	var out := {"pulses": [], "short": 0, "rows": [], "start": -99, "sig": 0, "guarded": false}
	for t in range(AT + 60):
		if t == AT:
			if stick > 0:
				hub.pad_stick_right(PAD, 1.0, 0.0)
			if b > 0:
				hub.pad_button(PAD, "east", true)
		if stick > 0 and t == AT + stick:
			hub.pad_stick_right(PAD, 0.0, 0.0)
		if b > 0 and t == AT + b:
			hub.pad_button(PAD, "east", false)
		if guard >= 0 and t == AT + guard:
			hub.pad_button(PAD, "lb", true)
		if release_all >= 0 and t == AT + release_all:
			hub.release_all()
		var i: SimIntent = hub.intent(0)
		if i.rsStart and int(out["start"]) == -99:
			out["start"] = t - AT
		if i.sigHeld:
			out["sig"] = int(out["sig"]) + 1
		if i.guardPress:
			out["guarded"] = true
		for c in cues.get(t - AT, []):
			SimHaptics.requests(String(c[0]), 0, 1, String(c[1]), 0.0)
		for h in hub.take_haptics():
			if str(h.get("kind", "")) == "charge_plant":
				(out["pulses"] as Array).append(t - AT)
			elif str(h.get("kind", "")) == "hold_short":
				out["short"] = int(out["short"]) + 1
		for r in hub.take_refusals():
			if str(r["code"]) == "hold_short":
				(out["rows"] as Array).append("hold_short")
		hub.consumed()
	return out


func _start_tick() -> int:
	return int(_run(8, 0, {})["start"])


func _hold_off() -> void:
	ok(not SimHaptics.grab_charge_on(), "off: the switch reads off")
	var st: int = _start_tick()
	var r: Dictionary = _run(8, 0, {st: [["lunge_light", "lunge"]]})
	ok(int(r["short"]) == 1 and r["rows"] == ["hold_short"], "off (the control): a stick press that lunged still taps \"Hold longer\", as before: %s" % str(r))


func _hold_on() -> void:
	ok(SimHaptics.grab_charge_on(), "on: the switch reads on")
	var st: int = _start_tick()
	ok(st >= 0, "on: the push starts a strike (the test's own footing): %d" % st)
	for push in [8, 10]:
		var r: Dictionary = _run(push, 0, {st: [["lunge_light", "lunge"]]})
		ok(int(r["short"]) == 0 and (r["rows"] as Array).is_empty(), "on: a %d-tick press from the middle band lunged and hits: no buzz, no word: %s" % [push, str(r)])
	var heavy: Dictionary = _run(8, 0, {st: [["lunge_heavy", "lunge"]]})
	ok(int(heavy["short"]) == 0, "on: the heavy lunge too (stickLunge off lunges heavy)")
	var near: Dictionary = _run(8, 0, {})
	ok(int(near["short"]) == 1 and near["rows"] == ["hold_short"], "on: with no lunge (in reach, or far) the word is as it was: %s" % str(near))
	var before: Dictionary = _run(8, 0, {st - 3: [["lunge_light", "lunge"]]})
	ok(int(before["short"]) == 1, "on: a lunge from before this press doesn't count: %s" % str(before))
	var planted: Dictionary = _run(11, 0, {st: [["lunge_light", "lunge"]], 9: [["charge_plant", "stick"]]})
	ok(int(planted["short"]) == 1, "on: one that planted and was let go before stage 1 is still told (it was a charge let go early): %s" % str(planted))
	var again: Dictionary = _run(8, 0, {})
	ok(int(again["short"]) == 1, "on: nothing carries over to the next press")


## The same with the real director: a pad's stick press from the middle band in a live sim, its cues handed over as the host does. It holds the footing of the rule above: the lunge's cue arrives before the release.
func _real() -> void:
	DirStick.setForce(1)
	for push in [8, 10]:
		_trial(false)
		var off: Dictionary = _fight(push)
		_trial(true)
		var on: Dictionary = _fight(push)
		ok(int(off["lunge"]) >= 0 and int(off["release"]) > int(off["lunge"]), "real: a %d-tick press at 6 bh lunges, and its cue is out before the release: %s" % [push, str(off)])
		ok(int(off["short"]) == 1 and int(on["short"]) == 0, "real: trial off it taps \"Hold longer\", trial on it says nothing (%d ticks): %s / %s" % [push, str(off), str(on)])
	DirStick.setForce(-1)


func _fight(push: int) -> Dictionary:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(PAD, "south", true)
	hub.pad_button(PAD, "south", false)
	hub.take_joins()
	hub.set_humans(true, false)
	SimHaptics.take_heard(0)
	for t in range(8):
		hub.intent(0)
		hub.consumed()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 31, {"p1": false, "p2": false}, {"v2": [true, true], "intro": false, "horde": false})   # a one-on-one, whatever the data says (a pack in the way takes the lunge)
	for _k in range(5):
		SimCore.step(S, [null, null])
	var A = S.fighters[0]
	var D = S.fighters[1]
	var x1: float = SimWrap.wrap(A.x + 6.0 * 75.0)
	A.y = maxf(WorldTerrain.groundY(S, A.x), WorldTerrain.groundY(S, x1)) + 500.0
	D.y = A.y
	D.x = x1
	for f in [A, D]:
		f.ki = 100.0
		f.vx = 0.0
		f.vy = 0.0
	S.out.fx.clear()
	var out := {"lunge": -1, "release": -1, "short": 0}
	for t in range(60):
		if t == 5:
			hub.pad_stick_right(PAD, 1.0, 0.0)
		if t == 5 + push:
			hub.pad_stick_right(PAD, 0.0, 0.0)
		var i: SimIntent = hub.intent(0)
		if i.rsRelease and int(out["release"]) < 0:
			out["release"] = t
		if SimCore.step(S, [i, SimIntent.new()]):
			hub.consumed()
		for e in S.out.fx:
			if String(e.type) == "cue":
				if String(e.kind).begins_with("lunge_") and int(e.actor) == 0 and int(out["lunge"]) < 0:
					out["lunge"] = t
				SimHaptics.requests(String(e.kind), int(e.actor), int(e.target), String(e.text), float(e.amount), -1, String(e.source))
		S.out.fx.clear()
		for h in hub.take_haptics():
			if str(h.get("kind", "")) == "hold_short":
				out["short"] = int(out["short"]) + 1
	SimCore.dispose(S)
	return out


func _plant() -> void:
	var s: Dictionary = _run(30, 0, {12: [["charge_plant", "stick"]]})
	ok(s["pulses"] == [16], "plant: a held stick pulses once, 4 ticks after the plant (with the look): %s" % str(s))
	var s_early: Dictionary = _run(15, 0, {12: [["charge_plant", "stick"]]})
	ok((s_early["pulses"] as Array).is_empty(), "plant: let go inside those 4 ticks, no pulse: %s" % str(s_early))
	var bh: Dictionary = _run(0, 40, {10: [["charge_plant", "b"]]})
	ok(int(bh["sig"]) >= 30, "plant: B reads as held (sigHeld, what the director reads): %s" % str(bh["sig"]))
	ok(bh["pulses"] == [14], "plant: a held B pulses once at plant + 4: %s" % str(bh))
	var b_slow_tap: Dictionary = _run(0, 12, {10: [["charge_plant", "b"]]})
	ok((b_slow_tap["pulses"] as Array).is_empty(), "plant: a slow B tap let go at 12 never buzzes: %s" % str(b_slow_tap))
	var b_edge: Dictionary = _run(0, 14, {10: [["charge_plant", "b"]]})
	var b_just: Dictionary = _run(0, 15, {10: [["charge_plant", "b"]]})
	ok((b_edge["pulses"] as Array).is_empty() and b_just["pulses"] == [14], "plant: let go on the look's tick, nothing; a tick later, the pulse: %s / %s" % [str(b_edge["pulses"]), str(b_just["pulses"])])
	var dropped: Dictionary = _run(0, 40, {10: [["charge_plant", "b"]]}, 12)
	ok(dropped["guarded"] and (dropped["pulses"] as Array).is_empty(), "plant: a guard press drops the charge, and its pulse: %s" % str(dropped))
	var let_go: Dictionary = _run(0, 40, {10: [["charge_plant", "b"]]}, -1, 12)
	ok((let_go["pulses"] as Array).is_empty(), "plant: a pause or focus loss (release_all) drops a waiting pulse: %s" % str(let_go))
	var none: Dictionary = _run(0, 40, {})
	ok((none["pulses"] as Array).is_empty(), "plant: no cue, no pulse")


func _plan() -> void:
	var pad: Dictionary = {"kind": "pad", "id": 2}
	var p: Dictionary = SimHaptics.plan("charge_plant", pad, true, -100000, 1000)
	ok(not p.is_empty() and p["steps"].size() == 1 and int(p["steps"][0]["at"]) == 0, "plan: one step, at once (the hub holds the 4 ticks): %s" % str(p))
	var s: Array = SimHaptics.steps("charge_plant", "pad")
	ok(float(s[0]["strong"]) <= 0.35 and float(s[0]["weak"]) == 0.0, "plan: light, and on the low motor alone: %s" % str(s))
	ok(SimHaptics.plan("charge_plant", {"kind": "none"}, true, -100000, 1000).is_empty() and SimHaptics.plan("charge_plant", pad, false, -100000, 1000).is_empty(), "plan: a keyboard and the haptics option off are silent")
