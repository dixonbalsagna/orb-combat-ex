extends SceneTree
## Headless checks for the horde's two refusals and its two pad reads (docs/controls/pending/horde-refusals; Encounter's horde chain, docs/sim/pending/horde-first-size): horde_sig (the signature, or the stick's beam,
## pressed in a horde match) and horde_grab (the grab) each knock the presser's pad once and say themselves; a seat put down sags its own pad; a pack blow winding up behind a seat is a low thud on that seat's pad.
## No new words: both refusals read the table's existing "Not now". The end-to-end rows need the horde chain applied and skip, said, without it. From the repo root:
##   godot --headless --path . --script res://sim/input/test/horde_refusals_test.gd
## Exit 0 if every check passes.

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
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = true
	sw["hapticRefused"] = true
	sw["hapticImpact"] = true
	sw["hapticIncoming"] = true
	sw["chargeLostCue"] = false
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	_table()
	_refusals()
	_reads()
	_gates()
	_end_to_end(0)   # Pile-On beams off (horde.json beams.enabled, forced here so the row reads the same in either state): the stick's beam is refused
	_end_to_end(1)   # Pile-On beams on: the stick's beam is let through, so no horde_sig refusal comes from the stick; the grab is refused all the same
	DirHorde.setBeamsForce(-1)
	print("horde_refusals_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _req(name: String, actor: int, text: String, source: String) -> Array:
	return SimHaptics.requests(name, actor, -1, text, 0.0, -1, source)


func _table() -> void:
	for code in ["horde_sig", "horde_grab"]:
		ok(SimHaptics.REFUSALS.has(code), "table: %s is a row" % code)
		ok(String(SimHaptics.REFUSALS[code]["owner"]) == "encounter", "table: %s is Encounter's" % code)
		ok(SimHaptics.refusal_code(code) == code, "table: %s passes as itself" % code)
		ok(SimHaptics.refusal_word(code) == SimHaptics.refusal_word("other") and SimHaptics.refusal_word(code) == "Not now", "table: %s suggests the existing word, no new word" % code)


func _refusals() -> void:
	for code in ["horde_sig", "horde_grab"]:
		var p: Array = _req("press_refused", 0, "", code)
		ok(p.size() == 1 and p[0]["kind"] == "stick_refused" and int(p[0]["slot"]) == 0 and p[0]["reason"] == code, "refusal: a press_refused cue with source %s knocks seat 0 once, reason %s: %s" % [code, code, str(p)])
		var p1: Array = _req("press_refused", 1, "", code)
		ok(p1.size() == 1 and int(p1[0]["slot"]) == 1 and p1[0]["reason"] == code, "refusal: and seat 1's own pad for seat 1")
	var s: Array = _req("stick_refused", 0, "right", "horde_sig")
	ok(s.size() == 1 and s[0]["kind"] == "stick_refused" and s[0]["reason"] == "horde_sig" and int(s[0]["slot"]) == 0, "refusal: the stick's beam (stick_refused, direction right, source horde_sig) knocks once, reason horde_sig: %s" % str(s))
	# Both cues the stick path sends in one tick: two requests, and the planner's 80 ms gap keeps one knock on the pad.
	var both: Array = _req("press_refused", 0, "", "horde_sig") + _req("stick_refused", 0, "right", "horde_sig")
	var tgt: Dictionary = {"kind": "pad", "dev": 7}
	var first: Dictionary = SimHaptics.plan("stick_refused", tgt, true, -1000000, 1000)
	var second: Dictionary = SimHaptics.plan("stick_refused", tgt, true, 1000, 1000)
	ok(both.size() == 2 and not first.is_empty() and second.is_empty(), "refusal: the stick path's two cues in one tick make one knock on the pad (the second falls inside the slot gap)")


func _reads() -> void:
	var d: Array = _req("horde_down", 0, "", "")
	ok(d.size() == 1 and d[0]["kind"] == "charge_lapsed" and int(d[0]["slot"]) == 0 and not d[0].has("reason"), "read: a seat put down sags its own pad (charge_lapsed): %s" % str(d))
	var d1: Array = _req("horde_down", 1, "", "")
	ok(d1.size() == 1 and int(d1[0]["slot"]) == 1, "read: and only seat 1's pad for seat 1")
	ok(_req("horde_down", 2, "", "").is_empty() and _req("horde_down", -1, "", "").is_empty(), "read: a pack body put down (a slot over 1) has no pad: nothing")
	var rear: Dictionary = SimHorde.data().play.rear   # the director's rear rule: these rows set it themselves, both ways
	var was = rear["enabled"]
	rear["enabled"] = false
	var w: Array = _req("horde_wind", 5, "p1", "behind")
	ok(w.size() == 1 and w[0]["kind"] == "incoming_low" and int(w[0]["slot"]) == 0, "read: rear rule off, a pack blow winding up behind seat p1 is a low thud on pad 0: %s" % str(w))
	rear["enabled"] = true
	var r: Array = _req("horde_wind", 5, "p1", "behind")
	ok(r.size() == 1 and r[0]["kind"] == "warn_behind" and int(r[0]["slot"]) == 0, "read: rear rule on, it is the rear warning on pad 0: %s" % str(r))
	ok(_req("horde_wind", 5, "p1", "").is_empty(), "read: rear rule on, a blow not from the rear third (source empty) knocks nothing")
	rear["enabled"] = was
	var w2: Array = _req("horde_wind", 5, "p2", "behind")
	ok(w2.size() == 1 and int(w2[0]["slot"]) == 1, "read: behind seat p2 is pad 1")
	ok(_req("horde_wind", 5, "p1", "").is_empty(), "read: a blow in front of the seat (source empty) is on the screen: nothing")
	ok(_req("horde_wind", 5, "", "behind").is_empty() and _req("horde_wind", 5, "pack", "behind").is_empty(), "read: a wind-up that names no seat: nothing")
	# Every other horde cue is silent: the pack's blows are felt through the damage events (hit_taken, blow_land), and the rest is the screen's and Audio's.
	for name in ["horde_wave", "horde_arrive", "horde_pack", "horde_blow", "horde_fall", "horde_worn", "horde_last", "horde_up", "horde_join", "horde_leave", "horde_rest", "horde_lone", "horde_over"]:
		ok(_req(name, 0, "", "").is_empty() and _req(name, 5, "p1", "behind").is_empty(), "read: the cue %s knocks nothing" % name)


func _gates() -> void:
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["hapticRefused"] = false
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()
	ok(_req("press_refused", 0, "", "horde_sig").is_empty() and _req("stick_refused", 0, "right", "horde_sig").is_empty(), "gates: with the refusal cues off, a horde refusal knocks nothing")
	sw["hapticRefused"] = true
	sw["hapticImpact"] = false
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()
	ok(_req("horde_down", 0, "", "").is_empty(), "gates: with the impact rumble off, a seat put down sags nothing")
	sw["hapticImpact"] = true
	sw["hapticIncoming"] = false
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()
	ok(_req("horde_wind", 5, "p1", "behind").is_empty(), "gates: with the incoming cue off, a blow behind is silent")
	sw["hapticIncoming"] = true
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()
	ok(_req("horde_wind", 5, "p1", "behind").size() == 1, "gates: and on again, it reads")


## A real horde match: a stick beam pushed with the signature held, the signature and the grab pressed, then each cue the director sent read through the mapping.
func _end_to_end(beams: int) -> void:
	DirHorde.setBeamsForce(beams)
	var S := SimCore.createSim()
	var su: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "v2": [true, true]}
	SimCore.newMatch(S, 5, {"p1": false, "p2": true}, su)
	if not S.get("hordeOn"):
		print("skip  end to end: the horde chain is not applied here (S.hordeOn absent), the unit rows above stand")
		SimCore.dispose(S)
		return
	var seen: Dictionary = {"press_sig": 0, "stick_sig": 0, "press_grab": 0}
	var knocks: Dictionary = {"sig": 0, "grab": 0}
	for t in range(240):
		var i := SimIntent.new()
		match t:
			40:
				i.rsStart = true
				i.rsHeld = true
				i.rsMask = 2
				i.rsDir = 1
			41:
				i.rsHeld = true
				i.rsMask = 2
				i.rsDir = 1
			42:
				i.rsRelease = true
				i.rsMask = 2
				i.rsDir = 1
			90:
				i.mode = 1
				i.sig = true
			140:
				i.mode = 0
				i.context = true
		SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			if e.type != "cue":
				continue
			var kind: String = String(e.kind)
			if kind != "press_refused" and kind != "stick_refused":
				continue
			if String(e.source) == "horde_sig":
				seen["press_sig" if kind == "press_refused" else "stick_sig"] += 1
			elif String(e.source) == "horde_grab" and kind == "press_refused":
				seen["press_grab"] += 1
			else:
				continue
			for r in SimHaptics.requests(kind, int(e.actor), -1, String(e.text), 0.0, -1, String(e.source)):
				if String(r["kind"]) == "stick_refused":
					knocks["sig" if String(e.source) == "horde_sig" else "grab"] += 1
					ok(int(r["slot"]) == int(e.actor) and r["reason"] == String(e.source), "e2e: the %s cue reads as a knock to seat %d, reason %s" % [kind, int(e.actor), String(e.source)])
		S.out.fx.clear()
		S.out.feed.clear()
	print("  e2e cues seen: ", str(seen), " knocks: ", str(knocks))
	if beams == 0:
		ok(int(seen["press_sig"]) + int(seen["stick_sig"]) > 0 and int(knocks["sig"]) > 0, "e2e: the stick's beam, pushed in a horde match with Pile-On beams off, is refused and knocked (horde_sig)")
	elif DirBeamSpace.on():
		ok(int(seen["stick_sig"]) == 0, "e2e: with Pile-On beams on, the stick's beam is not refused (no horde_sig from the stick): %s" % str(seen))
	ok(int(seen["press_grab"]) > 0 and int(knocks["grab"]) > 0, "e2e: the grab, pressed in a horde match (beams %d), is refused and knocked (horde_grab)" % beams)
	SimCore.dispose(S)
