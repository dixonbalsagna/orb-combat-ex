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
	_gaps()
	_live()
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


## The struggle's pulses arrive within a few ticks of each other; none is lost to the 80 ms slot gap. Times are the host's milliseconds.
func _gaps() -> void:
	SimHaptics.reset_quiet_clock()
	var pad: Dictionary = {"kind": "pad", "id": 2}
	var pushed: Dictionary = SimHaptics.plan("struggle_pushed", pad, true, 1000, 1017, 1.0)
	ok(not pushed.is_empty() and int(pushed["steps"][0]["at"]) == 63, "gap: a push against you a tick after the beat starts when the gap ends (63 ms later), not dropped: %s" % str(pushed))
	var alone: Dictionary = SimHaptics.plan("struggle_pushed", pad, true, 1000, 1200, 1.0)
	ok(int(alone["steps"][0]["at"]) == 0, "gap: and with the pad free it plays at once")
	var tick: Dictionary = SimHaptics.plan("struggle_push", pad, true, 1000, 1017, 0.4)
	ok(not tick.is_empty() and int(tick["steps"][0]["at"]) == 63, "gap: the count-in's tick for a press just after the pulse plays after the thud")
	var early: Dictionary = SimHaptics.plan("struggle_push", pad, true, -100000, 2000, 0.4)
	var beat: Dictionary = SimHaptics.plan("struggle_beat", pad, true, 2000, 2067, 1.0)
	ok(not early.is_empty() and not beat.is_empty() and int(beat["steps"][0]["at"]) == 0, "gap: a press just before the pulse never shuts the beat out: %s" % str(beat))
	var late: Dictionary = SimHaptics.plan("struggle_beat", pad, true, 3000, 3067, 1.0)
	ok(not late.is_empty() and int(late["steps"][0]["at"]) == 13, "gap: a beat just after a push against you still comes (13 ms later), so the rhythm is never lost")
	var lose: Dictionary = SimHaptics.plan("struggle_lose", pad, true, 4000, 4017)
	ok(not lose.is_empty() and int(lose["steps"][0]["at"]) == 0, "gap: the loser's end plays at once, over whatever was playing: %s" % str(lose))
	ok(SimHaptics.plan("launch_felt", pad, true, 4017, 4017).is_empty(), "gap: and the launch on the same tick adds no second knock")
	ok(SimHaptics.plan("launch_open", pad, true, 5000, 5017).is_empty(), "gap (the control): any other kind inside 80 ms is still dropped")
	var phone: Dictionary = SimHaptics.plan("struggle_pushed", {"kind": "touch", "id": -1}, true, 6000, 6017, 1.0)
	ok(not phone.is_empty() and int(phone["steps"][0]["at"]) == 63, "gap: a phone's follows the same way")
	var again: Dictionary = SimHaptics.plan("struggle_pushed", pad, true, 7000, 7017, 1.0)
	ok(int(again["steps"][0]["at"]) == 63 and SimHaptics.steps("struggle_pushed", "pad")[0]["at"] == 0, "gap: the delay is the plan's own: the data's steps are untouched")


## Real struggles through the live director, every cue and event handed to the pads as the host does (render/core/main.gd), on a tick clock.
var _now: int = 0
var _last: Array = [-100000, -100000]
var _last_of: Array = [{}, {}]
var _asked: Array = [{}, {}]
var _played: Array = [{}, {}]
var _firer: int = -1


func _ask(slot: int, kind: String, scale: float) -> void:
	if slot < 0 or slot > 1:
		return
	_asked[slot][kind] = int(_asked[slot].get(kind, 0)) + 1
	var plan: Dictionary = SimHaptics.plan(kind, {"kind": "pad", "id": slot}, true, int(_last[slot]), _now, scale, int(_last_of[slot].get(kind, -1000000)))
	if plan.is_empty():
		return
	_last[slot] = _now
	_last_of[slot][kind] = _now
	_played[slot][kind] = int(_played[slot].get(kind, 0)) + 1


func _hand(S: SimState) -> String:
	var ended: String = ""
	for e in S.out.fx:
		var name: String = String(e.kind) if String(e.type) == "cue" else String(e.type)
		if name == "beam_window" or name == "launcher_open" or name == "transform_ready":
			continue
		if name == "beam_struggle":
			_firer = int(e.actor)
			continue
		if name == "beam_end":
			ended = String(e.text)
		for r in SimHaptics.requests(name, int(e.actor), int(e.target), String(e.text), float(e.amount), _firer, String(e.source)):
			_ask(int(r["slot"]), String(r["kind"]), float(r["scale"]))
		for r in SimHaptics.event_requests(e):
			_ask(int(r["slot"]), String(r["kind"]), float(r["scale"]))
	S.out.fx.clear()
	S.out.feed.clear()
	return ended


## Slot 0 flicks toward on the tick after each pulse; slot 1 does nothing, or (answers) flicks four ticks after it.
func _struggle(seed: int, answers: bool) -> String:
	_last = [-100000, -100000]
	_last_of = [{}, {}]
	_asked = [{}, {}]
	_played = [{}, {}]
	_firer = -1
	SimHaptics.reset_quiet_clock()
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, {"intro": false, "v2": [true, true], "horde": false})
	var f: Array = [S.fighters[0], S.fighters[1]]
	for x in f:
		x.act.v2 = true
		x.hp = 100000.0
		x.ki = 100.0
	f[1].x = SimWrap.wrap(f[0].x + 1500.0)
	f[1].y = f[0].y
	for _k in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	var ex = DirExchange.newEx(f[0], f[1], "sig")
	f[0].state = "locked"
	f[1].state = "locked"
	S.dirS.ex = ex
	S.dirS.exN += 1
	ex.n = S.dirS.exN
	DirBeamSpace.meetMid = 0.5
	DirBeam.startClash(S, ex, "", 0.0)
	DirBeamSpace.meetMid = -1.0
	_hand(S)
	var right: bool = SimWrap.sdx(f[0].x, f[1].x) >= 0.0
	var toward: Array = [SimStrikeRead.RIGHT if right else SimStrikeRead.LEFT, SimStrikeRead.LEFT if right else SimStrikeRead.RIGHT]
	var flicks: Array = [{}, {}]
	var ended: String = ""
	for t in range(500):
		_now = int(round((t + 1) * 1000.0 / 60.0))
		var ins: Array = []
		for slot in [0, 1]:
			var a := SimIntent.new()
			if slot == 0 or answers:
				a.rsDir = toward[slot]
				a.rsStart = flicks[slot].has(S.tick + 1)
				a.rsHeld = a.rsStart
			ins.append(a)
		SimCore.step(S, ins)
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "beam_pulse":
				flicks[0][S.tick + 1] = true
				flicks[1][S.tick + 4] = true
		var got: String = _hand(S)
		if got != "":
			ended = got
			break
	SimCore.dispose(S)
	return ended


func _lost(slot: int, kind: String) -> int:
	return int(_asked[slot].get(kind, 0)) - int(_played[slot].get(kind, 0))


func _live() -> void:
	var data: Dictionary = DirBeamPlay.data()
	var space: Dictionary = (_was as Dictionary).duplicate(true) if _was is Dictionary else {}
	space["enabled"] = true
	data["space"] = space
	var won: String = _struggle(3, false)
	ok(won == "overwhelmed", "real: one side flicks and the other does nothing: the struggle ends overwhelmed (%s)" % won)
	ok(int(_asked[1].get("struggle_lose", 0)) == 1 and _lost(1, "struggle_lose") == 0, "real: the loser's end reaches his pad: asked %d, played %d" % [int(_asked[1].get("struggle_lose", 0)), int(_played[1].get("struggle_lose", 0))])
	ok(int(_asked[1].get("struggle_pushed", 0)) >= 3 and _lost(1, "struggle_pushed") == 0, "real: every push against him reaches his pad: asked %d, lost %d" % [int(_asked[1].get("struggle_pushed", 0)), _lost(1, "struggle_pushed")])
	_struggle(3, true)
	var lost: int = 0
	for slot in [0, 1]:
		for k in ["struggle_beat", "struggle_pushed", "struggle_catch", "struggle_hold"]:
			lost += _lost(slot, k)
	ok(int(_asked[0].get("struggle_pushed", 0)) >= 3 and lost == 0, "real: with both flicking, no beat, catch, hum or push is lost on either pad (%d lost)" % lost)
