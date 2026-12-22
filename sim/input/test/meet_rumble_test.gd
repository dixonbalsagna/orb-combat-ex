extends SceneTree
## Headless checks for the rumble of a body meeting a building (docs/controls/meet-rumble.md): SimHaptics.event_requests over the meet's building_hit event, for the one who is the
## body and the one who sent it. The mapping rows fabricate the event; the meet rows call the real SimMeet.meet on a built match, so a renamed field shows. From the repo root:
##   godot --headless --path . --script res://sim/input/test/meet_rumble_test.gd
## Exit 0 if every check passes.

var fails: int = 0
var checks: int = 0
var ev_tick: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _ev(text: String, actor: int, owner: int, spd: float) -> SimState.FxEvent:
	var e := SimState.FxEvent.new()
	e.type = "building_hit"
	e.text = text
	e.actor = float(actor)
	e.owner = float(owner)
	e.spd = spd
	ev_tick += 100   # each fabricated event is its own contact
	e.tick = ev_tick
	return e


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.clear_overrides()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["hapticImpact"] = true
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()
	_map()
	_shapes()
	_once()
	_real()
	print("meet_rumble_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _map() -> void:
	for out in ["through", "embed", "bounce", "stop"]:
		var r: Array = SimHaptics.event_requests(_ev(out, 1, 0, 2500.0))
		ok(r.size() == 2 and r[0]["kind"] == "meet_" + out and int(r[0]["slot"]) == 1 and r[1]["kind"] == "sent_" + out and int(r[1]["slot"]) == 0 and float(r[0]["scale"]) == 1.0 and float(r[1]["scale"]) == 1.0,
			"map: %s, sent by player 1 into player 2: meet_%s to the body, sent_%s to the sender: %s" % [out, out, out, str(r)])
	var g: Array = SimHaptics.event_requests(_ev("glance", 0, 1, 2500.0))
	ok(g.size() == 2 and g[0]["kind"] == "meet_bounce" and g[1]["kind"] == "sent_bounce" and float(g[0]["scale"]) == 0.5, "map: a glance is a bounce at half weight: %s" % str(g))
	var slow: Array = SimHaptics.event_requests(_ev("bounce", 0, 1, 100.0))
	var mid: Array = SimHaptics.event_requests(_ev("bounce", 0, 1, 2000.0))
	ok(float(slow[0]["scale"]) == 0.5 and float(mid[0]["scale"]) == 0.8, "map: scaled by the speed it came in at, never under half: %s %s" % [str(slow[0]["scale"]), str(mid[0]["scale"])])
	var pack: Array = SimHaptics.event_requests(_ev("through", 7, 0, 2000.0))
	ok(pack.size() == 1 and pack[0]["kind"] == "sent_through" and int(pack[0]["slot"]) == 0, "map: a pack body (no pad) sent by player 1: the sender's alone: %s" % str(pack))
	var lone: Array = SimHaptics.event_requests(_ev("stop", 1, -1, 2000.0))
	ok(lone.size() == 1 and lone[0]["kind"] == "meet_stop" and int(lone[0]["slot"]) == 1, "map: no sender known (-1): the body's alone, nobody is guessed: %s" % str(lone))
	ok(SimHaptics.event_requests(_ev("through", 0, 0, 2000.0)).size() == 1, "map: a sender who is the body is told once, as the body")
	ok(SimHaptics.event_requests(_ev("through", 7, 9, 2000.0)).is_empty(), "map: nobody with a pad: nothing")
	ok(SimHaptics.event_requests(_ev("", 0, 1, 2000.0)).is_empty(), "map: the brunt's own building_hit (no outcome text, the meet off) rumbles nothing, as today")
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["hapticImpact"] = false
	SimInputData.invalidate()
	ok(SimHaptics.event_requests(_ev("embed", 0, 1, 2500.0)).is_empty(), "map: with the impact rumble off, nothing")
	sw["hapticImpact"] = true
	SimInputData.invalidate()


## The shapes on a pad: the sender's lighter than the body's and low motor only; an embed the heaviest; and against the slot gap the body's plays over a building_break, the sender's waits its turn.
func _shapes() -> void:
	var pad: Dictionary = {"kind": "pad", "id": 0}
	for out in ["through", "embed", "bounce", "stop"]:
		var b: Array = SimHaptics.steps("meet_" + out, "pad", 1.0)
		var s: Array = SimHaptics.steps("sent_" + out, "pad", 1.0)
		var peakB: float = 0.0
		var peakS: float = 0.0
		var high: float = 0.0
		for x in b:
			peakB = maxf(peakB, float(x["strong"]))
		for x in s:
			peakS = maxf(peakS, float(x["strong"]))
			high = maxf(high, float(x["weak"]))
		ok(b.size() == s.size() and peakS <= 0.6 * peakB + 0.001 and high == 0.0, "shape: sent_%s has meet_%s's rhythm at about half the weight, low motor only (%s of %s)" % [out, out, str(peakS), str(peakB)])
	var span: Dictionary = {}
	for k in ["meet_through", "meet_embed", "meet_bounce", "meet_stop"]:
		var tot: float = 0.0
		for x in SimHaptics.steps(k, "pad", 1.0):
			tot += float(x["strong"]) * float(x["ms"])
		span[k] = tot
	ok(span["meet_embed"] > span["meet_through"] and span["meet_through"] > span["meet_bounce"] and span["meet_bounce"] > span["meet_stop"], "shape: weight runs embed, through, bounce, stop: %s" % str(span))
	SimHaptics.reset_quiet_clock()
	ok(not SimHaptics.plan("meet_embed", pad, true, 1000, 1000).is_empty(), "gap: the body's impact plays on the tick a building_break took the pad")
	ok(SimHaptics.plan("sent_embed", pad, true, 1000, 1000).is_empty(), "gap: the sender's echo does not push it off")
	ok(not SimHaptics.plan("sent_embed", pad, true, 1000, 1100).is_empty(), "gap: and plays 100 ms later")


## A slide sends building_hit tick after tick: one shake per body and building until it has let go for a quarter of a second.
func _once() -> void:
	SimHaptics.reset_meet_state()
	var at := func(t: int, body: int, b: int) -> int:
		var e := _ev("stop", body, 0, 2000.0)
		e.b = float(b)
		e.tick = t
		return SimHaptics.event_requests(e).size()
	var felt: int = 0
	for t in range(1000, 1030):
		felt += int(at.call(t, 7, 3))
	ok(felt == 1, "once: thirty ticks of one body on one face are one shake: %d" % felt)
	ok(int(at.call(1043, 7, 3)) == 0, "once: 14 ticks after its last touch it is still the same contact")
	ok(int(at.call(1058, 7, 3)) == 1, "once: let go for a quarter second, and it is a new one")
	ok(int(at.call(1059, 7, 4)) == 1 and int(at.call(1059, 8, 3)) == 1, "once: another building, or another body, is its own")
	ok(int(at.call(10, 7, 3)) == 1, "once: a new match's ticks start again")
	SimHaptics.reset_meet_state()


## The real call: a fighter sent into a building by the other seat, each outcome, through SimMeet.meet and the event it writes.
func _real() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": true, "p2": true}, {"intro": false, "planet": 7, "planetGen": 3, "v2": [true, true], "meet": true, "horde": false})
	var b = null
	for x in S.buildings:
		if b == null or WorldBrunt.strength(S, x, 50.0) > WorldBrunt.strength(S, b, 50.0):
			b = x
	var body = S.fighters[1]
	var by = S.fighters[0]
	var seen: Dictionary = {}
	for vi in [400.0, 1200.0, 1800.0, 2600.0, 3400.0, 6000.0]:
		b.taken = 0.0
		S.out.fx.clear()
		SimHaptics.reset_meet_state()   # (the match is not stepped, so every call is the same tick)
		var d: Dictionary = SimMeet.meet(S, body, b, 50.0, vi, 0.0, by, "end", b.x, 0.0)
		for e in S.out.fx:
			if e.type != "building_hit":
				continue
			var r: Array = SimHaptics.event_requests(e)
			ok(r.size() == 2 and r[0]["kind"] == "meet_" + String(d.outcome) and int(r[0]["slot"]) == 1 and r[1]["kind"] == "sent_" + String(d.outcome) and int(r[1]["slot"]) == 0,
				"real: at %.0f into the face the meet says %s and both pads are told so: %s" % [vi, String(d.outcome), str(r)])
			seen[String(d.outcome)] = true
	ok(seen.size() >= 3, "real: at least three outcomes came out of the real call: %s" % str(seen.keys()))
	S.out.fx.clear()
	SimHaptics.reset_meet_state()
	SimMeet.meet(S, body, b, 50.0, 2000.0, 0.0, null, "end", b.x, 0.0)
	var alone: Array = []
	for e in S.out.fx:
		if e.type == "building_hit":
			alone = SimHaptics.event_requests(e)
	ok(alone.size() == 1 and int(alone[0]["slot"]) == 1, "real: a meeting with no sender tells the body alone: %s" % str(alone))
	SimCore.dispose(S)
