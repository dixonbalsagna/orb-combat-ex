extends SceneTree
## In a Pile-On a right-stick press that was taken never buzzes "no answer". It plays real matches on two pads and hands
## each tick's events to the game's own cue loop (render/core/main.gd _haptics_from_events), so it fails if the host
## stops telling the hub what the Pile-On answered.
##   godot --headless --path . --script res://sim/input/test/horde_press_answered_test.gd

const PADS: Array = [3, 4]
const WARM: int = 150
const AFTER: int = 240       # past the hub's longest wait (strike.refuseTicksKept)

var fails: int = 0
var rows: int = 0
var _main: Node = null


func _init() -> void:
	SimInputData.load_and_apply()
	_rule()
	# the harness hears a knock when one is due: a flick the host is told nothing about
	var deaf: Dictionary = _run(true, 0, "near", 4, false)
	ok(deaf.knocks > 0, "with the cue loop left out, the wait does knock (the check can fail)", deaf)
	for seat in [0, 1]:
		for sit in ["near", "far"]:
			for press in [["flick", 4], ["hold", 60]]:
				var r: Dictionary = _run(true, seat, sit, press[1], true)
				var name: String = "Pile-On, seat %d, %s, %s" % [seat + 1, sit, press[0]]
				ok(not r.answered.is_empty(), name + ": the press was taken", r)
				ok(r.knocks == 0, name + ": no 'no answer' knock", r)
		# a second flick while the first blow is on its way: kept, and answered when it is thrown
		var k: Dictionary = _run(true, seat, "far", 4, true, 8)
		ok(k.knocks == 0, "Pile-On, seat %d, a second flick behind a blow: no knock" % (seat + 1), k)
	for press in [["flick", 4], ["hold", 60]]:
		var r: Dictionary = _run(false, 0, "near", press[1], true)
		ok(r.knocks == 0, "one on one, %s: no knock, as before" % press[0], r)
	_main.ui_hud.free()
	_main.free()
	print("horde_press_answered_test: %d/%d passed" % [rows - fails, rows])
	quit(1 if fails > 0 else 0)


func ok(cond: bool, what: String, got = null) -> void:
	rows += 1
	if not cond:
		fails += 1
		print("FAIL ", what, "" if got == null else "  got " + str(got))


## What ends the wait, and what must not: the blow's later news follows a face button's blow too.
func _rule() -> void:
	for t in ["start", "air", "off"]:
		ok(SimHaptics.horde_answers("horde_blow", t, ""), "horde_blow %s answers a press" % t)
	ok(SimHaptics.horde_answers("horde_charge", "start", "stick"), "the stick's charge starting answers it")
	for c in [["horde_blow", "land", ""], ["horde_blow", "whiff", ""], ["horde_blow", "half", ""], ["horde_charge", "start", "B"],
			["horde_charge", "release", "2"], ["horde_charge", "spoiled", ""], ["horde_lunge", "4", ""], ["horde_hold", "go", "take"]]:
		ok(not SimHaptics.horde_answers(c[0], c[1], c[2]), "%s %s does not" % [c[0], c[1]])


## One match: seat `seat` flicks or holds the right stick (for `held` ticks) when a body is near or far. host: whether the
## tick's events go to the game's cue loop. again: the tick after the first push when the stick is pushed a second time.
func _run(pile: bool, seat: int, sit: String, held: int, host: bool, again: int = -1) -> Dictionary:
	if _main == null:
		_main = load("res://render/core/main.gd").new()
		_main.ui_hud = UiHud.new()
		_main.ui_hud.opts["haptics"] = false   # no pad to shake here: only what the hub is told is read
	_main.host = SimHost.new()
	var hub: SimInputHub = _main.host.hub
	for dev in PADS:
		hub.pad_button(dev, "dpad_up", true)
		hub.pad_button(dev, "dpad_up", false)
	hub.set_humans(true, true)
	for k in range(2):
		hub.intent(k)
	hub.consumed()
	hub.take_refusals()
	var S := SimCore.createSim()
	var su: Dictionary = hub.setup()
	su.merge({"horde": pile, "intro": false}, true)
	if pile:
		su.merge({"planet": 7, "touch": 2, "planetGen": 3}, true)
	else:
		su["world"] = "arena"
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var knocks: int = 0
	var answered: Dictionary = {}
	var at: int = -1
	var t: int = 0
	while at < 0 or t < at + AFTER:
		var a = S.fighters[seat]
		if at < 0 and t >= WARM:
			if not pile:
				at = t + 1
			else:
				var o = SimRoster.opp(S, a)
				var d: float = DirBands.dist(a, o) / DirBands.BH if o != null else -1.0
				if (sit == "near" and d >= 0.0 and d < 0.7) or (sit == "far" and d > 6.0) or t > WARM + 900:
					at = t + 1
		if at >= 0 and t == at:
			hub.pad_stick_right(PADS[seat], 1.0, 0.0)
		if at >= 0 and t == at + held:
			hub.pad_stick_right(PADS[seat], 0.0, 0.0)
		if at >= 0 and again >= 0 and t == at + again:
			hub.pad_stick_right(PADS[seat], -1.0, 0.0)
		if at >= 0 and again >= 0 and t == at + again + held:
			hub.pad_stick_right(PADS[seat], 0.0, 0.0)
		var inputs: Array = [null, null]
		for k in range(2):
			hub.set_struggle(k, SimDir.inStruggle(S, S.fighters[k]), DirBeam.pushModeOf(S, S.fighters[k]) == "stick")
			hub.set_sent(k, S.fighters[k].state == "launched")
			inputs[k] = hub.intent(k)
		if SimCore.step(S, inputs):
			hub.consumed()
		if host:
			_main._haptics_from_events(S.out.fx)
		if at >= 0:
			for ev in S.out.fx:
				var actor = ev.get("actor")
				if str(ev.type) == "cue" and actor != null and int(actor) == seat and str(ev.kind) in ["horde_charge", "horde_blow", "stick_start", "stick_refused", "press_refused"]:
					answered["%s %s" % [str(ev.kind), str(ev.text)]] = true
		for r in hub.take_refusals():
			if at >= 0 and int(r["slot"]) == seat and str(r["code"]) == "no_answer":
				knocks += 1
		S.out.fx.clear()
		t += 1
	SimCore.dispose(S)
	return {"knocks": knocks, "answered": answered.keys()}
