extends SceneTree
## Headless checks for the change tap (docs/controls/target-tap.md; the target spec's step 2, docs/ep/proposals/target-feel-spec.md): a change of target that could surprise the player is one small pulse on the low
## motor of the pad of the player whose target changed. Rows: its shape (one low pulse, under 60 ms, clearly felt and never stronger than a light blow's strength and weight, the right pad only; two numbers as data); each cause the spec names (the knock for a point or a press
## from one enemy to another and a fall someone else made; quiet for a point or a press from nobody, your own fall, a leash, an escape and a dropped kept press); Audio's limits in ticks; a hit always wins (a tap never shuts a blow's or a hit's thump out of the pad, and never takes its clock); the switch off; and a real horde match
## with the director's target switch on (it needs Encounter's w11-kept-target and skips, said, without it): every tap is one eligible cue, the quiet causes play nothing, the limits hold, and the sim's hash is the same
## whether or not the taps are asked for; a change the player chose (the D-pad's previous or next target, the cue's text step) with its own lighter limits; and the player's Target tap setting (off, light, medium, strong: the kind each asks for, the numbers in data, off sends and counts nothing, the hub's setter). From the repo root:
##   godot --headless --path . --script res://sim/input/test/target_tap_test.gd
## Exit 0 if every check passes.

var fails: int = 0
var checks: int = 0
const BHU: float = 75.0
const PLAYS: Dictionary = {"power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	_switches(true)
	_shape()
	_causes()
	_limits()
	_hit_wins()
	_levels()
	_chosen()
	_switch_off()
	_real_match()
	print("target_tap_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _switches(on: bool) -> void:
	SimHaptics.set_tap_level(-1, "medium")
	SimInputData.clear_overrides()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["hapticTarget"] = on
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()
	SimHaptics.reset_target_state()


## A horde_target cue as the director sends it: actor the player whose target changed, text the cause, source "keys|had|own".
func _cue(actor: int, cause: String, had: int, own: int, tick: int, keys: String = "p4"):
	var e := SimState.FxEvent.new()
	e.type = "cue"
	e.kind = "horde_target"
	e.actor = float(actor)
	e.text = cause
	e.source = "%s|%d|%d" % [keys, had, own]
	e.tick = tick
	return e


func _shape() -> void:
	var tap: Array = SimHaptics.steps("target_tap", "pad")
	ok(tap.size() == 1, "shape: the tap is one pulse (%d steps)" % tap.size())
	var s: Dictionary = tap[0]
	ok(float(s["weak"]) == 0.0 and float(s["strong"]) > 0.0, "shape: on the low motor only (weak %.2f, strong %.2f)" % [float(s["weak"]), float(s["strong"])])
	ok(int(s["ms"]) < 60, "shape: under 60 ms (%d ms)" % int(s["ms"]))
	ok(float(s["strong"]) >= SimInputData.tf(["haptics", "padMinStrength"], 0.15), "shape: not under the least a pad feels (%.2f)" % float(s["strong"]))
	# A landed light blow: blow_land at the light's strength, as the attacker's pad plays it (event_requests: scale BLOW_STRENGTH.light).
	var light: Array = SimHaptics.steps("blow_land", "pad", float(SimHaptics.BLOW_STRENGTH["light"]))
	var w_tap: float = float(s["strong"]) * float(s["ms"])
	var w_light: float = float(light[0]["strong"]) * float(light[0]["ms"])
	var ratio: float = w_tap / w_light
	print("  the tap's low-motor weight (strength x ms) is %.2f of a light blow's (%.3f x %d ms against %.3f x %d ms)" % [ratio, float(s["strong"]), int(s["ms"]), float(light[0]["strong"]), int(light[0]["ms"])])
	ok(float(s["strong"]) <= float(light[0]["strong"]) and int(s["ms"]) <= int(light[0]["ms"]) and ratio <= 1.0, "shape: at most a light blow's strength and weight on the low motor (strength %.2f against %.2f, %d ms against %d ms, weight %.2f of it)" % [float(s["strong"]), float(light[0]["strong"]), int(s["ms"]), int(light[0]["ms"]), ratio])
	ok(float(s["strong"]) >= 0.2 and int(s["ms"]) >= 30, "shape: clearly felt, not the least a pad can show (0.2 for 30 ms or more: %.2f, %d ms)" % [float(s["strong"]), int(s["ms"])])
	# The three steps Orb can try: as the first cut was (0.15, 22 ms), 0.2 (30 ms, as built), 0.3 (30 ms): each is one low pulse and none passes the light blow.
	for trial in [[0.15, 22], [0.2, 30], [0.3, 30]]:
		SimInputData.timing["haptics"]["targetTap"]["strong"] = float(trial[0])
		SimInputData.timing["haptics"]["targetTap"]["ms"] = int(trial[1])
		SimInputData.invalidate()
		var t2: Array = SimHaptics.steps("target_tap", "pad")
		ok(t2.size() == 1 and absf(float(t2[0]["strong"]) - float(trial[0])) < 0.0001 and int(t2[0]["ms"]) == int(trial[1]) and float(t2[0]["weak"]) == 0.0, "trial: the data step %.2f for %d ms plays as that, low motor only: %s" % [float(trial[0]), int(trial[1]), str(t2)])
		ok(float(t2[0]["strong"]) <= float(light[0]["strong"]) and float(t2[0]["strong"]) * float(t2[0]["ms"]) <= w_light, "trial: %.2f for %d ms is not stronger or heavier than a light blow" % [float(trial[0]), int(trial[1])])
	SimInputData.timing["haptics"]["targetTap"]["strong"] = 0.2
	SimInputData.timing["haptics"]["targetTap"]["ms"] = 30
	SimInputData.invalidate()
	var pad: Dictionary = SimHaptics.plan("target_tap", {"kind": "pad", "id": 3}, true, -1000000, 1000)
	ok(pad.get("via", "") == "pad" and int(pad.get("id", -1)) == 3 and pad["steps"].size() == 1, "shape: a pad plays it, on its own device")
	ok(SimHaptics.plan("target_tap", {"kind": "kb", "id": -1}, true, -1000000, 1000).is_empty(), "shape: a keyboard player has no rumble: nothing")
	ok(SimHaptics.plan("target_tap", {"kind": "pad", "id": 3}, false, -1000000, 1000).is_empty(), "shape: the haptics option off silences it")
	ok(SimHaptics.plan("target_tap", {"kind": "touch", "id": 1}, true, -1000000, 1000)["steps"].size() == 1, "shape: a phone gets one short pulse")
	# Only the pad of the player whose target changed.
	var a: Array = SimHaptics.event_requests(_cue(0, "point", 1, 0, 100))
	var b: Array = SimHaptics.event_requests(_cue(1, "point", 1, 0, 100))
	ok(a.size() == 1 and int(a[0]["slot"]) == 0 and a[0]["kind"] == "target_tap" and float(a[0]["scale"]) == 1.0, "slot: a change on seat 0 taps pad 0 once: %s" % str(a))
	ok(b.size() == 1 and int(b[0]["slot"]) == 1, "slot: a change on seat 1 taps pad 1 only: %s" % str(b))
	ok(SimHaptics.event_requests(_cue(2, "point", 1, 0, 100)).is_empty() and SimHaptics.event_requests(_cue(-1, "point", 1, 0, 100)).is_empty(), "slot: a pack body or no one has no pad: nothing")
	ok(SimHaptics.kind_gap_ms("target_tap") == SimHaptics.min_gap_ms(), "shape: no gap of its own in milliseconds (its limits are in ticks): only the slot-wide %d ms" % SimHaptics.min_gap_ms())


## Each cause of the spec's table, each on its own tick far from the others, so no limit is in play.
func _causes() -> void:
	var rows: Array = [
		["point", 1, 0, true, "point, one enemy to another"],
		["point", 0, 0, false, "point, from nobody (the swing that follows carries it)"],
		["press", 1, 0, true, "press, the enemy on you (your target was far)"],
		["press", 0, 0, false, "press, from nobody"],
		["fall", 1, 0, true, "fall, someone else felled it"],
		["fall", 0, 0, true, "fall, someone else felled it, to nobody"],
		["fall", 1, 1, false, "fall, your own blow felled it (the knock-out's thud just played)"],
		["leash", 1, 0, false, "leash: none"],
		["leash", 0, 0, false, "leash from nobody: none"],
		["escape", 1, 0, false, "escape: you pressed it"],
		["escape", 0, 0, false, "escape from nobody"],
		["somethingnew", 1, 0, false, "a cause this does not know"],
	]
	var tick: int = 0
	for r in rows:
		for slot in [0, 1]:
			SimHaptics.reset_target_state()
			tick += 1000
			var got: Array = SimHaptics.event_requests(_cue(slot, String(r[0]), int(r[1]), int(r[2]), tick))
			if bool(r[3]):
				ok(got.size() == 1 and int(got[0]["slot"]) == slot and got[0]["kind"] == "target_tap", "cause: %s: one tap on pad %d" % [String(r[4]), slot])
			else:
				ok(got.is_empty(), "cause: %s: quiet on pad %d (%s)" % [String(r[4]), slot, str(got)])
	# A kept press dropped is not a target change at all (cue horde_blow air, source kept), and a shot refused is the refusal's own knock.
	var air := SimState.FxEvent.new()
	air.type = "cue"
	air.kind = "horde_blow"
	air.text = "air"
	air.source = "kept"
	air.actor = 0.0
	air.tick = 5000
	ok(SimHaptics.event_requests(air).is_empty() and SimHaptics.requests("horde_blow", 0, -1, "air", 0.0, -1, "kept").is_empty(), "cause: a kept press dropped (horde_blow air, kept): quiet")
	ok(SimHaptics.requests("horde_target", 0, -1, "point", 0.0, -1, "p4|1|0").is_empty(), "cause: the cue mapper's own call (no tick) plays nothing, so a tap is never played twice")


## Audio's limits, in sim ticks (audio/data/horde_cues.json target_limit): one in 30 for a player; a change nobody caused skips that gap but never plays within 15; no more than 2 in any 60. Counted only when it plays.
func _seq(slot: int, steps: Array) -> Array:
	SimHaptics.reset_target_state()
	var out: Array = []
	for st in steps:
		out.append(SimHaptics.event_requests(_cue(slot, String(st[1]), 1, 0, int(st[0]))).size() == 1)
	return out


func _limits() -> void:
	var r: Array = _seq(0, [[0, "point"], [10, "point"], [29, "point"], [30, "point"]])
	ok(r == [true, false, false, true], "limit: one in 30 ticks: taps at 0, 10, 29, 30 play, drop, drop, play: %s" % str(r))
	r = _seq(0, [[0, "point"], [10, "point"], [35, "point"]])
	ok(r == [true, false, true], "limit: a tap that did not play does not move the gap (0, 10, 35): %s" % str(r))
	r = _seq(0, [[0, "point"], [9, "fall"], [16, "fall"]])
	ok(r == [true, false, true], "limit: a fall nobody's blow made skips the 30-tick gap but never plays inside 15 (0, 9, 16): %s" % str(r))
	r = _seq(0, [[0, "point"], [20, "press"]])
	ok(r == [true, false], "limit: a caused change (a press) at 20 still waits for the 30: %s" % str(r))
	r = _seq(0, [[0, "point"], [30, "point"], [45, "fall"], [59, "point"], [60, "point"]])
	ok(r == [true, true, false, false, true], "limit: no more than 2 in any 60 ticks (0, 30, 45 fall, 59, 60): the third is dropped though 15 ticks have passed, and 60 plays once the first has left the window: %s" % str(r))
	SimHaptics.reset_target_state()
	var both: Array = []
	for slot in [0, 1]:
		both.append(SimHaptics.event_requests(_cue(slot, "point", 1, 0, 100)).size())
	ok(both == [1, 1], "limit: two players on one tick each get their own tap")
	SimHaptics.reset_target_state()
	SimHaptics.event_requests(_cue(0, "point", 1, 0, 5000))
	ok(SimHaptics.event_requests(_cue(0, "point", 1, 0, 3)).size() == 1, "limit: a tick that runs backwards (a new match) starts the count fresh")
	# The limits are data.
	SimInputData.timing["haptics"]["targetTap"]["gapTicks"] = 10
	SimInputData.invalidate()
	r = _seq(0, [[0, "point"], [12, "point"]])
	ok(r == [true, true], "limit: gapTicks is data (10: taps at 0 and 12 both play): %s" % str(r))
	SimInputData.timing["haptics"]["targetTap"]["gapTicks"] = 30
	SimInputData.invalidate()
	# A storm: 1,100 changes over 100 seconds, two players, the causes mixed. Over it the most in any 60 ticks is 2 and no two are closer than the gap that applies.
	var seed: int = 12345
	var played: Array = [[], []]
	var causes: Array = ["point", "press", "fall", "fall", "leash", "escape"]
	var tick: int = 0
	var cues: int = 0
	SimHaptics.reset_target_state()
	var kinds: Array = [[], []]
	for k in range(1100):
		seed = (seed * 1103515245 + 12345) & 0x7fffffff
		tick += 1 + (seed >> 8) % 11
		seed = (seed * 1103515245 + 12345) & 0x7fffffff
		var slot: int = (seed >> 8) % 2
		var cause: String = causes[(seed >> 12) % causes.size()]
		cues += 1
		if SimHaptics.event_requests(_cue(slot, cause, 1, 0, tick)).size() == 1:
			played[slot].append(tick)
			kinds[slot].append(cause == "fall")
	var worst_window: int = 0
	var gaps_ok: bool = true
	for slot in range(2):
		var p: Array = played[slot]
		for i in range(p.size()):
			var n: int = 0
			for j in range(i, p.size()):
				if int(p[j]) - int(p[i]) < 60:
					n += 1
			worst_window = maxi(worst_window, n)
			if i > 0 and int(p[i]) - int(p[i - 1]) < (15 if bool(kinds[slot][i]) else 30):
				gaps_ok = false
	print("  storm: %d changes over %d ticks, %d taps played (%d and %d), the most in any 60 ticks %d" % [cues, tick, played[0].size() + played[1].size(), played[0].size(), played[1].size(), worst_window])
	ok(played[0].size() > 20 and played[1].size() > 20 and worst_window <= 2 and gaps_ok, "limit: a storm of %d changes: both players tap, never more than 2 in 60 ticks (%d), no gap under the one that applies" % [cues, worst_window])


## A hit always wins. The pad plays one pulse per 80 ms, first come first served; a tap sets the pad's clock in the host, so the blow that lands 2 ticks later (or a partner's knock-out before your blow) used to be shut out.
## The host's clock is mimicked here exactly as render/core/main.gd keeps it (last_ms of any kind, last of the kind), and the tap must leave no mark on it for anything else.
func _hit_wins() -> void:
	var pad: Dictionary = {"kind": "pad", "id": 4}
	for hit in ["blow_land", "hit_taken", "close_surge", "launch_felt", "landing_thud"]:
		SimHaptics.reset_quiet_clock()
		var tap: Dictionary = SimHaptics.plan("target_tap", pad, true, -1000000, 1000)
		ok(not tap.is_empty(), "hit: the tap plays on a free pad")
		# the tap played at 1000 ms; the host then holds 1000 as the pad's last pulse
		var got: Dictionary = SimHaptics.plan(hit, pad, true, 1000, 1033, 0.6)
		ok(not got.is_empty() and got["via"] == "pad", "hit: %s 33 ms after a tap plays (two ticks later)" % hit)
		var same: Dictionary = SimHaptics.plan(hit, pad, true, 1000, 1000, 0.6)
		ok(not same.is_empty(), "hit: %s on the same millisecond as the tap plays" % hit)
	# the blow's own gap and the slot's clock still hold after the hit has played: no buzz.
	SimHaptics.reset_quiet_clock()
	SimHaptics.plan("target_tap", pad, true, -1000000, 1000)
	var blow: Dictionary = SimHaptics.plan("blow_land", pad, true, 1000, 1033, 0.3)
	ok(not blow.is_empty(), "hit: the blow plays through the tap")
	ok(SimHaptics.plan("hit_taken", pad, true, 1033, 1066, 0.3).is_empty(), "hit: but a second pulse inside 80 ms of the blow is dropped as ever (the clock is the blow's now)")
	ok(SimHaptics.plan("target_tap", pad, true, 1033, 1066, 1.0).is_empty(), "hit: and a tap just after a blow is dropped: the hit wins that way too")
	# the tap itself waits on the pad's clock as before.
	SimHaptics.reset_quiet_clock()
	ok(SimHaptics.plan("target_tap", pad, true, 990, 1000, 1.0).is_empty(), "hit: a tap 10 ms after any pulse still waits its 80 ms")
	ok(not SimHaptics.plan("target_tap", pad, true, 900, 1000, 1.0).is_empty(), "hit: a tap 100 ms after one plays")
	# a pad's clock set by something else is not a tap's: the slot gap still holds for it (no change for any other pair of kinds).
	SimHaptics.reset_quiet_clock()
	var lost: Dictionary = SimHaptics.plan("hit_taken", pad, true, 1000, 1033, 0.3)
	ok(lost.is_empty(), "hit: a hit 33 ms after another kind's pulse (not a tap) is dropped as before: %s" % str(lost))
	# a tap on one pad leaves another pad's clock alone.
	SimHaptics.reset_quiet_clock()
	SimHaptics.plan("target_tap", {"kind": "pad", "id": 5}, true, -1000000, 1000)
	ok(SimHaptics.plan("hit_taken", pad, true, 1000, 1033, 0.3).is_empty(), "hit: a tap on pad 5 does not open pad 4's clock")
	# through the cue path: a tap at tick t, then the light blow's damage event two ticks later, both kinds asked for the same pad.
	SimHaptics.reset_target_state()
	var tapq: Array = SimHaptics.event_requests(_cue(0, "press", 1, 0, 100))
	var d := SimState.FxEvent.new()
	d.type = "damage"
	d.kind = "light"
	d.attacker = 0.0
	d.victim = 1.0
	d.tick = 102
	var hitq: Array = SimHaptics.event_requests(d)
	ok(tapq.size() == 1 and tapq[0]["kind"] == "target_tap" and hitq.size() == 2 and hitq[0]["kind"] == "blow_land" and hitq[1]["kind"] == "hit_taken", "hit: the tap at tick 100 and the light blow at 102 are both asked for (%s, %s)" % [str(tapq), str(hitq)])
	SimHaptics.reset_quiet_clock()
	var t0: Dictionary = SimHaptics.plan(String(tapq[0]["kind"]), pad, true, -1000000, 5000, float(tapq[0]["scale"]))
	var b0: Dictionary = SimHaptics.plan(String(hitq[0]["kind"]), pad, true, 5000, 5033, float(hitq[0]["scale"]))
	ok(not t0.is_empty() and not b0.is_empty() and float(b0["steps"][0]["strong"]) > float(t0["steps"][0]["strong"]), "hit: on the pad the tap plays, then the blow plays (and it is the stronger of the two)")
	# and the other way: a partner's knock-out tap just before your blow lands (a fall, then a light blow 2 ticks later).
	SimHaptics.reset_quiet_clock()
	SimHaptics.reset_target_state()
	var fq: Array = SimHaptics.event_requests(_cue(0, "fall", 1, 0, 200))
	ok(fq.size() == 1, "hit: a partner's knock-out is a tap")
	SimHaptics.plan("target_tap", pad, true, -1000000, 8000)
	ok(not SimHaptics.plan("blow_land", pad, true, 8000, 8033, 0.3).is_empty(), "hit: your blow two ticks after a partner's knock-out tap plays")
	SimHaptics.reset_quiet_clock()


## A change the player chose: the cue horde_target with the text "step" (the D-pad's previous or next target that moved the target). Every one is answered by the fighter's turn; the tap is the back-up, rationed apart from the unchosen ones
## and far more lightly: one in 8 ticks, 4 in 60 (haptics.targetTap.chosen). With the setting Off, nothing; with no one to switch to the existing refusal knock (press_refused, source no_target).
func _chosen() -> void:
	SimHaptics.set_tap_level(-1, "medium")
	var r: Array = []
	SimHaptics.reset_target_state()
	for t in [0, 5, 9, 12, 17, 30, 40, 61]:
		r.append(SimHaptics.event_requests(_cue(0, "step", 0, 0, t)).size() == 1)
	ok(r == [true, false, true, false, true, true, false, true], "chosen: presses at 0, 5, 9, 12, 17, 30, 40, 61: the quick second (5) and the one on its heels (12) are the fighter's turn alone, the rest tap, never 5 in 60 (the fourth at 30 is the last until 61): %s" % str(r))
	# no "had" or "own" condition: a chosen change from nobody (the D-pad with no target yet) and one onto an enemy both tap.
	SimHaptics.reset_target_state()
	ok(SimHaptics.event_requests(_cue(0, "step", 0, 0, 100)).size() == 1 and SimHaptics.event_requests(_cue(1, "step", 1, 1, 100)).size() == 1, "chosen: from nobody or from an enemy, either seat: a tap")
	# counted apart from the unchosen ones, both ways.
	SimHaptics.reset_target_state()
	var a1: int = SimHaptics.event_requests(_cue(0, "point", 1, 0, 200)).size()
	var a2: int = SimHaptics.event_requests(_cue(0, "step", 1, 0, 201)).size()
	var a3: int = SimHaptics.event_requests(_cue(0, "point", 1, 0, 210)).size()
	ok(a1 == 1 and a2 == 1 and a3 == 0, "chosen: a press at 201 taps though an unchosen change tapped at 200 (apart), and the unchosen one at 210 still waits its 30 (%d %d %d)" % [a1, a2, a3])
	# the setting: Off silences them (the turn answers alone), the kind follows Soft, Medium, Strong.
	for lv in ["soft", "medium", "strong"]:
		SimHaptics.set_tap_level(-1, lv)
		SimHaptics.reset_target_state()
		var g: Array = SimHaptics.event_requests(_cue(0, "step", 0, 0, 300))
		ok(g.size() == 1 and g[0]["kind"] == {"soft": "target_tap_soft", "medium": "target_tap", "strong": "target_tap_strong"}[lv], "chosen: a press is a tap at %s's strength" % lv)
	SimHaptics.set_tap_level(-1, "off")
	SimHaptics.reset_target_state()
	ok(SimHaptics.event_requests(_cue(0, "step", 0, 0, 400)).is_empty(), "chosen: Off: nothing (the fighter's turn answers alone)")
	SimHaptics.set_tap_level(-1, "medium")
	# the numbers are data.
	SimInputData.timing["haptics"]["targetTap"]["chosen"]["gapTicks"] = 3
	SimInputData.timing["haptics"]["targetTap"]["chosen"]["mostInWindow"] = 6
	SimInputData.invalidate()
	SimHaptics.reset_target_state()
	var d: Array = []
	for t in [0, 2, 3, 6, 9, 12, 15, 18]:
		d.append(SimHaptics.event_requests(_cue(0, "step", 0, 0, t)).size() == 1)
	ok(d == [true, false, true, true, true, true, true, false], "chosen: gapTicks and mostInWindow are data (3 and 6): %s" % str(d))
	SimInputData.timing["haptics"]["targetTap"]["chosen"]["gapTicks"] = 8
	SimInputData.timing["haptics"]["targetTap"]["chosen"]["mostInWindow"] = 4
	SimInputData.invalidate()
	SimHaptics.reset_target_state()
	# With nobody to switch to: the refusal knock that exists, with a reason of its own.
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	var had_ref = sw.get("hapticRefused", false)
	sw["hapticRefused"] = true
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()
	var k: Array = SimHaptics.requests("press_refused", 0, -1, "", 0.0, -1, "no_target")
	ok(k.size() == 1 and k[0]["kind"] == "stick_refused" and k[0]["reason"] == "no_target" and int(k[0]["slot"]) == 0, "chosen: nobody to switch to is the refusal knock on that pad, reason no_target: %s" % str(k))
	ok(SimHaptics.refusal_word("no_target") != "Not now" and SimHaptics.REFUSALS["no_target"]["owner"] == "encounter", "chosen: and the reason has a word of its own for UI (%s)" % SimHaptics.refusal_word("no_target"))
	sw["hapticRefused"] = had_ref
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()


## The player's setting (options target_tap, target_tap_p2; SimInputHub.set_tap_level): off, soft, medium (the default), strong.
func _levels() -> void:
	SimHaptics.set_tap_level(-1, "medium")
	SimHaptics.reset_target_state()
	var d: Array = SimHaptics.event_requests(_cue(0, "point", 1, 0, 100))
	ok(d.size() == 1 and d[0]["kind"] == "target_tap" and SimHaptics.tap_level(0) == "medium" and SimHaptics.tap_level(1) == "medium", "level: Medium is the default and plays target_tap")
	var want: Dictionary = {"soft": "target_tap_soft", "medium": "target_tap", "strong": "target_tap_strong"}
	var tick: int = 1000
	for lv in ["soft", "medium", "strong"]:
		for slot in [0, 1]:
			SimHaptics.set_tap_level(-1, "medium")
			SimHaptics.set_tap_level(slot, lv)
			SimHaptics.reset_target_state()
			tick += 1000
			var g: Array = SimHaptics.event_requests(_cue(slot, "point", 1, 0, tick))
			var other: Array = SimHaptics.event_requests(_cue(1 - slot, "point", 1, 0, tick))
			ok(g.size() == 1 and g[0]["kind"] == want[lv] and int(g[0]["slot"]) == slot, "level: %s on seat %d plays %s" % [lv, slot, want[lv]])
			ok(other.size() == 1 and other[0]["kind"] == "target_tap", "level: and the other seat, still Medium, plays target_tap (a per-player setting)")
	# Off: nothing is sent and nothing is counted (the same change a moment later plays when it is back on).
	SimHaptics.set_tap_level(-1, "medium")
	SimHaptics.set_tap_level(0, "off")
	SimHaptics.reset_target_state()
	ok(SimHaptics.event_requests(_cue(0, "point", 1, 0, 50000)).is_empty() and SimHaptics.event_requests(_cue(0, "fall", 1, 0, 50040)).is_empty(), "level: Off sends nothing for any cause")
	ok(SimHaptics.event_requests(_cue(1, "point", 1, 0, 50000)).size() == 1, "level: Off on seat 0 does not silence seat 1")
	SimHaptics.set_tap_level(0, "medium")
	ok(SimHaptics.event_requests(_cue(0, "point", 1, 0, 50041)).size() == 1, "level: Off counted nothing: back on, the next change plays at once")
	# The setting is not match state.
	SimHaptics.set_tap_level(1, "strong")
	SimHaptics.reset_target_state()
	ok(SimHaptics.tap_level(1) == "strong", "level: a new match (reset_target_state) keeps the player's setting")
	SimHaptics.set_tap_level(1, "loud")
	ok(SimHaptics.tap_level(1) == "medium", "level: a word it does not know is Medium")
	# The hub's setter is the one the host calls.
	var hub := SimInputHub.new()
	hub.set_tap_level("soft", 1)
	ok(hub.tap_level_of(1) == "soft" and hub.tap_level_of(0) == "medium", "level: the hub's set_tap_level sets that seat's setting (the host's option change): %s %s" % [hub.tap_level_of(0), hub.tap_level_of(1)])
	hub.set_tap_level("off")
	ok(hub.tap_level_of(0) == "off" and hub.tap_level_of(1) == "off", "level: with no seat, both")
	SimHaptics.set_tap_level(-1, "medium")
	# The three strengths: one low pulse each, in data, never above a light blow, each stronger than the one before.
	var light: Array = SimHaptics.steps("blow_land", "pad", float(SimHaptics.BLOW_STRENGTH["light"]))
	var w_light: float = float(light[0]["strong"]) * float(light[0]["ms"])
	var prev: float = 0.0
	for lv in ["soft", "medium", "strong"]:
		var st: Array = SimHaptics.steps(want[lv], "pad")
		ok(st.size() == 1 and float(st[0]["weak"]) == 0.0 and float(st[0]["strong"]) > 0.0 and int(st[0]["ms"]) < 60, "level: %s is one low-motor pulse under 60 ms: %s" % [lv, str(st)])
		ok(float(st[0]["strong"]) <= float(light[0]["strong"]) and float(st[0]["strong"]) * float(st[0]["ms"]) <= w_light, "level: %s is not stronger or heavier than a light blow" % lv)
		ok(float(st[0]["strong"]) * float(st[0]["ms"]) > prev, "level: %s is felt more than the one before it (weight %.2f)" % [lv, float(st[0]["strong"]) * float(st[0]["ms"])])
		prev = float(st[0]["strong"]) * float(st[0]["ms"])
	var ls: Array = SimHaptics.steps("target_tap_soft", "pad")
	var ms_: Array = SimHaptics.steps("target_tap", "pad")
	var ss: Array = SimHaptics.steps("target_tap_strong", "pad")
	ok(is_equal_approx(float(ls[0]["strong"]), 0.15) and int(ls[0]["ms"]) == 22 and is_equal_approx(float(ms_[0]["strong"]), 0.2) and int(ms_[0]["ms"]) == 30 and is_equal_approx(float(ss[0]["strong"]), 0.3) and int(ss[0]["ms"]) == 30, "level: Soft 0.15 for 22 ms, Medium 0.2 for 30 ms (as landed), Strong 0.3 for 30 ms")
	# The numbers are data.
	SimInputData.timing["haptics"]["targetTap"]["levels"]["strong"]["strong"] = 0.25
	SimInputData.timing["haptics"]["targetTap"]["levels"]["soft"]["ms"] = 40
	SimInputData.invalidate()
	ok(is_equal_approx(float(SimHaptics.steps("target_tap_strong", "pad")[0]["strong"]), 0.25) and int(SimHaptics.steps("target_tap_soft", "pad")[0]["ms"]) == 40 and is_equal_approx(float(SimHaptics.steps("target_tap", "pad")[0]["strong"]), 0.2), "level: Soft and Strong are data (levels.strong.strong, levels.soft.ms) and move Medium not at all")
	SimInputData.timing["haptics"]["targetTap"]["levels"]["strong"]["strong"] = 0.3
	SimInputData.timing["haptics"]["targetTap"]["levels"]["soft"]["ms"] = 22
	SimInputData.invalidate()
	# A hit wins over every strength, and each plays on its own pad and not on a keyboard.
	var pad: Dictionary = {"kind": "pad", "id": 4}
	for lv in ["soft", "medium", "strong"]:
		SimHaptics.reset_quiet_clock()
		var tp: Dictionary = SimHaptics.plan(want[lv], pad, true, -1000000, 1000)
		ok(not tp.is_empty() and tp["via"] == "pad" and not SimHaptics.plan("blow_land", pad, true, 1000, 1033, 0.3).is_empty(), "level: %s plays, and a blow 33 ms after it still plays" % lv)
		ok(not SimHaptics.plan("blow_land", pad, true, 1000, 1000, 0.3).is_empty() and not SimHaptics.plan("hit_taken", pad, true, 1000, 1000, 0.3).is_empty(), "level: %s: a hit on the same millisecond as the tap (the same tick) plays, the blow and the one hit" % lv)
		ok(SimHaptics.plan(want[lv], {"kind": "kb", "id": -1}, true, -1000000, 1000).is_empty() and SimHaptics.plan(want[lv], pad, false, -1000000, 1000).is_empty(), "level: %s is nothing on a keyboard or with the haptics option off" % lv)
	SimHaptics.reset_quiet_clock()
	SimHaptics.set_tap_level(-1, "medium")


func _switch_off() -> void:
	_switches(false)
	var any: int = 0
	for cause in ["point", "press", "fall", "leash", "escape"]:
		for had in [0, 1]:
			for own in [0, 1]:
				any += SimHaptics.event_requests(_cue(0, cause, had, own, 1000 * (any + 1))).size()
	ok(any == 0, "switch: hapticTarget off, no cause taps (%d)" % any)
	SimInputData.pin_switches_off()
	ok(SimInputData.haptic_target_on() == false and SimHaptics.event_requests(_cue(0, "point", 1, 0, 100)).is_empty(), "switch: pin_switches_off puts it off with the others")
	SimInputData.load_and_apply()
	ok(SimInputData.haptic_target_on() == bool(SimInputData.timing.get("switches", {}).get("hapticTarget", false)), "switch: it reads the data's own value (off on main, on in Orb's state)")
	_switches(true)


## What the seat's pad does: a scripted pad that leans every way, mashes X, flicks the right stick, dodges and escapes (Encounter's roamer, horde_check T14).
func _near(S: SimState, s: int):
	var a = S.fighters[s]
	var best = null
	var bd: float = INF
	for k in range(2, 5):
		var M = S.fighters[k]
		if M.out or M.hd.phase == 6:
			continue
		var d: float = DirBands.dist(a, M)
		if d < bd:
			bd = d
			best = M
	return best


func _roamer(S: SimState, s: int, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[s]
	var M = _near(S, s)
	var ph: int = (t / 30) % 16
	i.mode = 0
	if M != null and DirBands.dist(a, M) > 12.0 * BHU:
		i.mx = 1.0 if SimWrap.sdx(a.x, M.x) > 0.0 else -1.0
		i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = DirBands.dist(a, M) > 20.0 * BHU
	elif ph % 2 == 0:
		i.mx = cos(float(ph / 2) * PI / 4.0)
		i.my = sin(float(ph / 2) * PI / 4.0)
		i.light = t % 30 == 20
	else:
		i.light = t % 12 == 0
	i.heavy = t % 47 == 5
	if t % 89 == 3:
		i.mode = 1
		i.light = true
	if t % 131 == 7:
		i.rsStart = true
		i.rsHeld = true
		i.rsDir = 1 + (t / 131) % 4
	elif t % 131 == 8:
		i.rsRelease = true
		i.rsDir = 1 + (t / 131) % 4
	i.dodge = t % 97 == 11
	i.escape = t % 701 == 13
	return i


## One seeded run of a horde match, the director's target switch as given. Returns what the cues said and what the tap mapping made of them; `ask` false never calls the mapping (the hash twin).
func _run(seed: int, two: bool, ticks: int, director_on: bool, ask: bool) -> Dictionary:
	DirInterrupt.data().target.enabled = director_on
	SimHaptics.reset_target_state()
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	S.horde.wave = 4
	var r := {"cues": 0, "eligible": 0, "quiet": 0, "played": 0, "bad": 0, "stray": 0, "worst": 0, "gap": true, "by": {}, "hash": ""}
	var taps: Array = [[], []]
	for t in range(ticks):
		SimCore.step(S, [_roamer(S, 0, t), _roamer(S, 1, t + 37) if two else null, null, null, null])
		var mine: Array = []
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_target":
				mine.append(e)
				r.cues += 1
				var f: PackedStringArray = String(e.source).split("|")
				var eligible: bool = int(e.actor) >= 0 and int(e.actor) <= 1 and ((String(e.text) in ["point", "press"] and f[1] == "1") or (String(e.text) == "fall" and f[2] == "0"))
				r.by[String(e.text) + ("/had" if f[1] == "1" else "/none")] = int(r.by.get(String(e.text) + ("/had" if f[1] == "1" else "/none"), 0)) + 1
				if eligible:
					r.eligible += 1
				else:
					r.quiet += 1
		if ask:
			var got: Array = []
			for e in S.out.fx:
				for q in SimHaptics.event_requests(e):
					if not String(q["kind"]).begins_with("target_tap"):
						continue   # (the blows, closes and landings of the same tick are the impact rumble's, not this tap's)
					got.append(q)
					r.played += 1
					taps[int(q["slot"])].append(t)
			# every tap is one eligible cue of this tick, on its own player's pad, and nothing else plays
			for q in got:
				var found: bool = false
				for e in mine:
					var f2: PackedStringArray = String(e.source).split("|")
					if int(e.actor) == int(q["slot"]) and ((String(e.text) in ["point", "press"] and f2[1] == "1") or (String(e.text) == "fall" and f2[2] == "0")):
						found = true
				if not found or not String(q["kind"]).begins_with("target_tap"):
					r.bad += 1
			if got.size() > 0 and mine.is_empty():
				r.stray += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if S.horde.over != 0:
			break
	for s in range(2):
		var p: Array = taps[s]
		for i in range(p.size()):
			var n: int = 0
			for j in range(i, p.size()):
				if int(p[j]) - int(p[i]) < 60:
					n += 1
			r.worst = maxi(r.worst, n)
			if i > 0 and int(p[i]) - int(p[i - 1]) < 15:
				r.gap = false
	r.hash = String(SimHash.stateHash(S)["gameplay"])
	SimCore.dispose(S)
	DirInterrupt.data().target.enabled = false
	return r


func _real_match() -> void:
	if not DirInterrupt.data().has("target"):
		print("skip  real match: the director's target switch is not here (docs/director/pending/w11-kept-target), the unit rows above stand")
		return
	var cues: int = 0
	var played: int = 0
	var quiet: int = 0
	for c in [[5, false], [6, true]]:
		var a: Dictionary = _run(c[0], c[1], 3000, true, true)
		print("  seed %d%s, 3000 ticks: %d target cues %s; %d could surprise, %d quiet; %d taps; most in 60 ticks %d" % [c[0], " (two)" if c[1] else "", a.cues, str(a.by), a.eligible, a.quiet, a.played, a.worst])
		cues += a.cues
		played += a.played
		quiet += a.quiet
		ok(a.bad == 0 and a.stray == 0, "real: seed %d: every tap is one eligible cue of its own tick on its own player's pad, none without a cue (bad %d, stray %d)" % [c[0], a.bad, a.stray])
		ok(a.worst <= 2 and a.gap, "real: seed %d: no more than 2 taps in 60 ticks (%d), none closer than 15" % [c[0], a.worst])
		var b: Dictionary = _run(c[0], c[1], 3000, true, false)
		ok(a.hash == b.hash and a.hash != "", "real: seed %d: the sim's hash is the same whether or not the taps are asked for" % c[0])
		for lv in ["soft", "strong", "off"]:
			SimHaptics.set_tap_level(-1, lv)
			var h: Dictionary = _run(c[0], c[1], 3000, true, true)
			ok(h.hash == a.hash and (lv != "off" or h.played == 0), "real: seed %d: the sim's hash is the same at %s (a setting is never in the match; off plays %d taps)" % [c[0], lv, h.played])
		SimHaptics.set_tap_level(-1, "medium")
		var off: Dictionary = _run(c[0], c[1], 3000, false, true)
		ok(off.cues == 0 and off.played == 0, "real: seed %d: the director's switch off sends no target cue and nothing taps (%d cues, %d taps)" % [c[0], off.cues, off.played])
	ok(cues > 0 and played > 0, "real: the runs said %d changes and tapped %d times" % [cues, played])
	ok(quiet > 0, "real: and the quiet causes happened (%d) and played nothing" % quiet)
	# With the hapticTarget switch off the same stream taps nothing.
	_switches(false)
	var z: Dictionary = _run(5, false, 3000, true, true)
	ok(z.cues > 0 and z.played == 0, "real: hapticTarget off, %d changes said and no tap" % z.cues)
	_switches(true)
