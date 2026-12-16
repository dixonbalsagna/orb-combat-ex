extends SceneTree
## Headless checks for warn_behind (docs/controls/haptics.md; docs/design/rulings-2026-12-13.md section 5): Pile-On's warning for a blow from behind, rare, and every one felt. Its shape (incoming_low's knock twice), that the
## slot-wide gap never drops it, that it never takes the pad's clock (so the hit after it plays), and that the haptics option, a keyboard and incoming_low are as they were. The host's clock is mimicked as
## render/core/main.gd keeps it: the last pulse of any kind on the slot, and the last of this kind. What asks for the kind is one line in SimHaptics.requests, checked at the end on real two-seat Pile-On minutes with the director's rear rule on. From the repo root:
##   godot --headless --path . --script res://sim/input/test/warn_behind_test.gd
## Exit 0 if every check passes.

var fails: int = 0
var checks: int = 0
const PAD: Dictionary = {"kind": "pad", "id": 4}


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	_shape()
	_never_dropped()
	_never_in_the_way()
	_match()
	print("warn_behind_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## The director's own warnings, with the rear rule on (set here, and put back): three two-seat Pile-On minutes, every request through the planner with the host's clock. Every warning from behind asks for this kind, and every one plays.
func _match() -> void:
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	var was_in = sw.get("hapticIncoming", false)
	var was_im = sw.get("hapticImpact", false)
	sw["hapticIncoming"] = true
	sw["hapticImpact"] = true
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()
	var rear: Dictionary = SimHorde.data().play.rear
	var was = rear["enabled"]
	rear["enabled"] = true
	var warned: Array = [0, 0]
	var asked: Array = [0, 0]
	var played: Array = [0, 0]
	var others: int = 0
	for seed_ in [21, 22, 23]:
		var su: Dictionary = {"power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true], "horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed_, {"p1": false, "p2": false}, su)
		var last: Array = [-1000000, -1000000]
		var last_kind: Array = [{}, {}]
		SimHaptics.reset_quiet_clock()
		for t in range(3600):
			for s in range(SimHorde.seats):
				S.fighters[s].hp = S.fighters[s].maxhp
			SimCore.step(S, [_hunter(S, 0, t), _hunter(S, 1, t + 7), null, null, null])
			var now: int = int(float(t) * 1000.0 / 60.0)
			for e in S.out.fx:
				var name: String = String(e.kind) if String(e.type) == "cue" else String(e.type)
				if name == "horde_wind" and String(e.source) == "behind":
					warned[0 if String(e.text) == "p1" else 1] += 1
				var reqs: Array = SimHaptics.requests(name, int(e.actor), int(e.target), String(e.text), float(e.amount), -1, String(e.source))
				reqs.append_array(SimHaptics.event_requests(e))
				for r in reqs:
					var k: String = String(r["kind"])
					var sl: int = int(r["slot"])
					if k == "warn_behind":
						asked[sl] += 1
					else:
						others += 1
					if SimHaptics.plan(k, {"kind": "pad", "id": sl}, true, int(last[sl]), now, float(r["scale"]), int(last_kind[sl].get(k, -1000000))).is_empty():
						continue
					last[sl] = now
					last_kind[sl][k] = now
					if k == "warn_behind":
						played[sl] += 1
			S.out.fx.clear()
			S.out.feed.clear()
		SimCore.dispose(S)
	print("real: three minutes each seat: warned from behind %s, asked %s, played %s, other pulses asked %d" % [str(warned), str(asked), str(played), others])
	ok(warned[0] >= 3 and warned[1] >= 3, "real: the director warns both seats from behind (%s)" % str(warned))
	ok(asked == warned, "real: every warning from behind asks for the rear warning on its own seat's pad (%s of %s)" % [str(asked), str(warned)])
	ok(played == asked and others > 0, "real: every one plays, among the fight's other pulses (%s of %s)" % [str(played), str(asked)])
	rear["enabled"] = was
	sw["hapticIncoming"] = was_in
	sw["hapticImpact"] = was_im
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()
	SimHaptics.reset_quiet_clock()


## A seat that closes on the nearest pack body and hits it (haptics_test's).
func _hunter(S: SimState, s: int, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[s]
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var M = S.fighters[k]
		if M.out or M.hd.phase == 6:
			continue
		var d: float = DirBands.dist(a, M)
		if d < bd:
			bd = d
			best = M
	if best == null:
		return i
	var dx: float = SimWrap.sdx(a.x, best.x)
	if bd > DirHorde.lungeReach(S) * 0.7:
		i.mx = 1.0 if dx > 0.0 else -1.0
		i.my = clampf((best.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = absf(dx) > 1500.0
	if bd <= DirHorde.lungeReach(S) and t % 15 == 0:
		i.light = true
	return i


func _plan(kind: String, last_ms: int, now_ms: int, last_kind_ms: int = -1000000, scale: float = 1.0) -> Dictionary:
	return SimHaptics.plan(kind, PAD, true, last_ms, now_ms, scale, last_kind_ms)


func _shape() -> void:
	var w: Array = SimHaptics.steps("warn_behind", "pad")
	var low: Array = SimHaptics.steps("incoming_low", "pad")
	ok(w.size() == 2, "shape: two knocks (%d)" % w.size())
	var same: bool = true
	for s in w:
		same = same and float(s["weak"]) == float(low[0]["weak"]) and float(s["strong"]) == float(low[0]["strong"]) and int(s["ms"]) == int(low[0]["ms"])
	ok(same, "shape: each knock is incoming_low's (%s against %s)" % [str(w), str(low)])
	ok(int(w[1]["at"]) > int(w[0]["at"]) + int(w[0]["ms"]) and int(w[1]["at"]) + int(w[1]["ms"]) <= 160, "shape: the second comes after the first has ended, and it is over within 160 ms")
	ok(SimHaptics.steps("warn_behind", "handheld").size() == 2, "shape: a phone gets two")
	ok(SimHaptics.plan("warn_behind", {"kind": "kb", "id": -1}, true, -1000000, 1000).is_empty(), "shape: a keyboard player has no rumble: nothing")
	ok(SimHaptics.plan("warn_behind", PAD, false, -1000000, 1000).is_empty(), "shape: the haptics option off silences it")
	ok(SimHaptics.plan("warn_behind", PAD, true, -1000000, 1000)["steps"].size() == 2, "shape: a pad plays both")


func _never_dropped() -> void:
	# Whatever played just before, on the same millisecond, 10, 33 and 79 ms before: the warning plays. (incoming_low, the kind it replaces here, is dropped.)
	for before in ["blow_land", "hit_taken", "target_tap", "incoming_low", "charge_broken", "launch_felt", "stick_refused"]:
		for ago in [0, 10, 33, 79]:
			ok(not _plan("warn_behind", 1000, 1000 + int(ago)).is_empty(), "never dropped: %d ms after %s" % [ago, before])
	ok(_plan("incoming_low", 1000, 1033).is_empty(), "never dropped: and incoming_low, which it takes over from, IS dropped 33 ms after another pulse: that is what this is for")
	ok(_plan("warn_behind", 1000, 1010, 1000).is_empty(), "never dropped: its own second asking 10 ms on is the same warning, not a second one")
	ok(not _plan("warn_behind", 9000, 9000, 1000).is_empty(), "never dropped: the next one, 8 s on, plays")


func _never_in_the_way() -> void:
	for after in ["blow_land", "hit_taken", "close_surge", "launch_felt", "landing_thud", "charge_broken", "incoming_high"]:
		SimHaptics.reset_quiet_clock()
		var warn: Dictionary = _plan("warn_behind", -1000000, 1000)
		ok(not warn.is_empty(), "the hit after it: the warning plays first")
		# the host now holds 1000 as the pad's last pulse
		ok(not _plan(after, 1000, 1000, -1000000, 0.6).is_empty() and not _plan(after, 1000, 1033, -1000000, 0.6).is_empty(), "the hit after it: %s on the same millisecond and 33 ms on plays" % after)
	# once a hit has played, the clock is the hit's again.
	SimHaptics.reset_quiet_clock()
	_plan("warn_behind", -1000000, 1000)
	ok(not _plan("blow_land", 1000, 1033, -1000000, 0.3).is_empty(), "the hit after it: the blow plays through the warning")
	ok(_plan("hit_taken", 1033, 1066, -1000000, 0.3).is_empty(), "the hit after it: a second pulse inside 80 ms of the blow is dropped as ever")
	# the change tap does not push in on a warning.
	SimHaptics.reset_quiet_clock()
	_plan("warn_behind", -1000000, 2000)
	ok(_plan("target_tap", 2000, 2033).is_empty(), "the hit after it: the change tap, a back-up, waits its 80 ms: the warning is not cut by it")
	# another pad is untouched.
	SimHaptics.reset_quiet_clock()
	SimHaptics.plan("warn_behind", {"kind": "pad", "id": 5}, true, -1000000, 1000)
	ok(_plan("hit_taken", 1000, 1033, -1000000, 0.3).is_empty(), "the hit after it: a warning on pad 5 does not open pad 4's clock")
	SimHaptics.reset_quiet_clock()
