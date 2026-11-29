extends SceneTree
## Headless checks for the beam trial's struggle rumble (docs/controls/beam-struggle-rumble.md; the trial's switch is DirBeamPlay data space.enabled, Encounter's brief 2, off on main): a thud on each beam_pulse for both pads, a
## stronger pulse on a caught surge, a low hum for whoever's held stick moves the line (struggle_hold), a light tick for a count-in press on the pulse. Off: every cue maps as it did before. From the repo root:
##   godot --headless --path . --script res://sim/input/test/beam_trial_rumble_test.gd
## Exit 0 if every check passes.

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
	SimInputData.clear_overrides()
	var data: Dictionary = DirBeamPlay.data()
	_had = data.has("space")
	_was = data.get("space")
	_trial(false)
	_off()
	_trial(true)
	_on()
	_plan()
	if _had:
		data["space"] = _was
	else:
		data.erase("space")
	print("beam_trial_rumble_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _trial(on: bool) -> void:
	DirBeamPlay.data()["space"] = {"enabled": on}


func _surge_cue(actor: int, text: String, k: int) -> SimState.FxEvent:
	var e := SimState.FxEvent.new()
	e.type = "cue"
	e.kind = "beam_surge"
	e.actor = float(actor)
	e.target = float(1 - actor)
	e.text = text
	e.amount = 0.5
	e.k = float(k)
	return e


func _kinds(a: Array) -> Array:
	var out: Array = []
	for r in a:
		out.append("%s@%d" % [String(r["kind"]), int(r["slot"])])
	return out


func _off() -> void:
	ok(not SimHaptics.beam_trial_on(), "off: the switch reads off")
	ok(SimHaptics.requests("beam_pulse", 0, 1, "", 0.5).is_empty(), "off: a beam_pulse is silent, as before")
	ok(SimHaptics.requests("struggle_hold", 0, 1, "one", 0.5).is_empty(), "off: a struggle_hold is silent")
	var s: Array = SimHaptics.requests("beam_surge", 0, 1, "", 0.5, 0)
	ok(_kinds(s) == ["struggle_push@0", "struggle_pushed@1"], "off (the control): a surge is the light push and the pushed, as before: %s" % str(_kinds(s)))
	var sc: Array = SimHaptics.requests("beam_surge", 0, 1, "countin", 0.5, 0)
	ok(_kinds(sc) == ["struggle_push@0", "struggle_pushed@1"], "off: even a countin text maps as any surge (no trial cue exists): %s" % str(_kinds(sc)))
	ok(SimHaptics.event_requests(_surge_cue(0, "countin", 1)).is_empty(), "off: the event path says nothing for a count-in")


func _on() -> void:
	ok(SimHaptics.beam_trial_on(), "on: the switch reads on")
	var p: Array = SimHaptics.requests("beam_pulse", 0, 1, "", 0.5)
	ok(_kinds(p) == ["struggle_beat@0", "struggle_beat@1"] and absf(float(p[0]["scale"]) - 1.0) < 1e-9, "on: a pulse is a thud on both pads: %s" % str(_kinds(p)))
	var pc: Array = SimHaptics.requests("beam_pulse", 1, 0, "countin", 0.5)
	ok(_kinds(pc) == ["struggle_beat@1", "struggle_beat@0"] and absf(float(pc[0]["scale"]) - 0.6) < 1e-9, "on: a count-in pulse is softer (0.6)")
	var one: Array = SimHaptics.requests("struggle_hold", 1, 0, "one", 0.5)
	ok(_kinds(one) == ["struggle_hold@1"], "on: one holder: the hum on that pad only: %s" % str(_kinds(one)))
	var both: Array = SimHaptics.requests("struggle_hold", 0, 1, "both", 0.5)
	ok(_kinds(both) == ["struggle_hold@0", "struggle_hold@1"], "on: both hold: both hum")
	ok(SimHaptics.requests("struggle_hold", -1, 0, "one", 0.5).is_empty(), "on: no actor, no hum")
	var s: Array = SimHaptics.requests("beam_surge", 0, 1, "", 0.5, 0)
	ok(_kinds(s) == ["struggle_catch@0", "struggle_pushed@1"] and float(s[0]["scale"]) >= 0.7, "on: a caught surge is struggle_catch (never under 0.7) and the other still feels pushed: %s" % str(_kinds(s)))
	var sh: Array = SimHaptics.requests("beam_surge", 0, 1, "sharp", 0.5, 0)
	ok(sh[0]["kind"] == "struggle_catch" and float(sh[0]["scale"]) >= float(s[0]["scale"]), "on: a sharp one is at least as strong")
	ok(SimHaptics.requests("beam_surge", 0, 1, "countin", 0.5, 0).is_empty(), "on: the count-in moves nothing: nothing from the name path")
	var hit: Array = SimHaptics.event_requests(_surge_cue(0, "countin", 1))
	ok(_kinds(hit) == ["struggle_push@0"] and float(hit[0]["scale"]) < 0.5, "on: a count-in press on the pulse is a light tick on the presser only: %s" % str(_kinds(hit)))
	ok(SimHaptics.event_requests(_surge_cue(0, "countin", 0)).is_empty(), "on: a count-in press off the pulse is silent")
	ok(SimHaptics.event_requests(_surge_cue(0, "", 0)).is_empty(), "on: a real surge is the name path's only (never twice)")


func _plan() -> void:
	var pad: Dictionary = {"kind": "pad", "id": 2}
	var beat: Dictionary = SimHaptics.plan("struggle_beat", pad, true, -100000, 1000)
	ok(not beat.is_empty(), "plan: the beat plays")
	var hum: Dictionary = SimHaptics.plan("struggle_hold", pad, true, 1000, 1001)
	ok(not hum.is_empty() and int(hum["steps"][0]["at"]) == 120, "plan: the hum is accepted inside the slot gap and starts 120 ms later, after the thud: %s" % str(hum))
	var catch_: Dictionary = SimHaptics.plan("struggle_catch", pad, true, 1000, 1010)
	ok(not catch_.is_empty(), "plan: a surge right after the beat is not dropped")
	ok(SimHaptics.plan("struggle_catch", pad, true, 1010, 1100, 1.0, 1010).is_empty(), "plan: but never two catches inside 200 ms")
	var steps: Array = SimHaptics.steps("struggle_catch", "pad")
	var bs: Array = SimHaptics.steps("struggle_beat", "pad")
	ok(float(steps[0]["strong"]) > float(bs[0]["strong"]), "plan: the catch is stronger than the beat")
	var hs: Array = SimHaptics.steps("struggle_hold", "pad")
	ok(hs.size() == 1 and float(hs[0]["strong"]) <= 0.25 and float(hs[0]["weak"]) == 0.0, "plan: the hum is low and on the low motor alone: %s" % str(hs))
	# one hum never runs into the next pulse (500 ms apart, trial pulseTicks 30)
	ok(int(hs[0]["at"]) + int(hs[0]["ms"]) < 500, "plan: the hum ends before the next pulse")
