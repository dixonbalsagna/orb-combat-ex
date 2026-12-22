extends SceneTree
## The throw's press (docs/controls/the-throw-press.md): stick and key shapes fed through the input hub into a duel on the arena, each counted as
## THROWN (Encounter's cue stick_full_send, direction toward, from the presser) or NOT. A shape that should throw and doesn't, or one that shouldn't
## and does, fails. It reads the press only: where the send goes (through the air today, along the ground with Encounter's switch) is printed, not judged.
## The shapes are made by hand; no real thumb is recorded in them. A recorded one can be fed in:
##   godot --headless --path . --script res://sim/input/test/throw_press_test.gd [-- --shapes=res://path.json]
## with [{"name": ..., "expect": "thrown" | "not", "samples": [[x, y], ...]}], one sample a tick, x toward the rival and y up, raw stick units.

const PAD: int = 7
const MARGIN: int = 10       # a full hold is let go this many ticks after the top stage is due
const AFTER: int = 90        # ticks run after a shape ends, for the blow to land

var fails: int = 0
var checks: int = 0
var thrown: int = 0
var held_off: int = 0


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
	sw["quickRead"] = true
	sw["hapticLadder"] = true
	sw["hapticStages"] = true
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	ok(DirStick.on() and DirBeamMove.strikeOn() and DirStick.fullSendOn(), "the right stick, the plain hold's stages and the full send are on (without them this check reads nothing)")
	var file: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shapes="):
			file = a.substr(9)
	if file != "":
		_from_file(file)
	else:
		_pad_shapes()
		_tiers()
		_pad_holds()
		_keys()
		ok(thrown > 0 and held_off > 0, "both counts are above zero (a count of zero is no result): thrown %d, not %d" % [thrown, held_off])
	print("throw_press_test: %d checks, %d failed; thrown %d, not thrown %d" % [checks, fails, thrown, held_off])
	quit(1 if fails > 0 else 0)


# ---- shapes: one Vector2 a tick, x toward the rival and y up --------------------------------------------------------

## `n` ticks at `deg` (0 toward, 90 up, 180 away), `mag` of the stick's travel.
func _at(deg: float, n: int, mag: float = 1.0) -> Array:
	var out: Array = []
	for i in range(n):
		out.append(Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * mag)
	return out


## `n` ticks sweeping from one angle and push to another.
func _sweep(d0: float, d1: float, m0: float, m1: float, n: int) -> Array:
	var out: Array = []
	for i in range(n):
		var u: float = float(i + 1) / float(n)
		var a: float = deg_to_rad(lerpf(d0, d1, u))
		out.append(Vector2(cos(a), sin(a)) * lerpf(m0, m1, u))
	return out


## A thumb that won't keep still: the angle walks 25 degrees either side and the push between 0.75 and full.
func _wobble(n: int) -> Array:
	var out: Array = []
	for i in range(n):
		var a: float = deg_to_rad(25.0 * sin(float(i) * 0.37))
		out.append(Vector2(cos(a), sin(a)) * (0.875 + 0.125 * sin(float(i) * 0.91)))
	return out


# ---- one run -------------------------------------------------------------------------------------------------------

func _match(side: float, tier: int, humans2: bool = false) -> Array:
	var hub := SimInputHub.new()
	hub.set_humans(true, humans2)
	var su: Dictionary = hub.setup()
	su["intro"] = false
	su["world"] = "arena"
	su["horde"] = false
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var a = S.fighters[0]
	var b = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.ki = 100.0
		f.hp = 100000.0
	a.tier = tier
	a.power = 50.0
	b.x = SimWrap.wrap(a.x + side * 58.0)
	a.y = WorldTerrain.groundY(S, a.x, a.z)
	b.y = WorldTerrain.groundY(S, b.x, b.z)
	return [S, hub]


## The ticks from the push to the top stage for this fighter at this tier (Encounter's data).
func _top_ticks(tier: int) -> int:
	var m: Array = _match(1.0, tier)
	var n: int = DirBeamMove.stageCount((m[0] as SimState).fighters[0])
	SimCore.dispose(m[0])
	return int(DirBeamMove.strikeCfg().stageTicks[n - 1])


## Runs ticks of `feed` (a Callable(hub, tick, side)) and says what the presser's side did: {"thrown", "full", "names", "plan"}.
func _play(side: float, tier: int, len_: int, feed: Callable, kb: bool = false, two: bool = false) -> Dictionary:
	var m: Array = _match(side, tier, two)
	var S: SimState = m[0]
	var hub: SimInputHub = m[1]
	if not kb:
		hub.pad_button(PAD, "south", true)
		hub.pad_button(PAD, "south", false)
		hub.take_joins()
		hub.set_humans(true, false)
	var quiet := SimIntent.new()
	for k in range(14):   # the joining press is spent, and the pair stands
		hub.intent(0)
		hub.consumed()
		SimCore.step(S, [quiet, quiet])
		S.out.fx.clear()
		S.out.feed.clear()
	var r := {"thrown": false, "full": "", "names": {}, "plan": "", "thuds": []}
	SimHaptics.reset_stage_state()
	for t in range(len_ + AFTER):
		feed.call(hub, t, side)
		S.fighters[0].ki = 100.0
		if SimCore.step(S, [hub.intent(0), quiet]):
			hub.consumed()
		for e in S.out.fx:
			var nm: String = String(e.kind) if String(e.type) == "cue" else String(e.type)
			if int(e.actor) == 0 and (nm.begins_with("stick_") or nm.begins_with("beam_")):
				if not r.names.has(nm):
					r.names[nm] = "%s@%d" % [String(e.text) if String(e.type) == "cue" else "", t]
			if nm == "stick_stage" and int(e.actor) == 0:
				for q in SimHaptics.stage_event_requests(e):
					if String(q.kind) == "ladder_3":
						r.thuds.append(t)
			if nm == "stick_full_send" and int(e.actor) == 0:
				r.full = "%s %s" % [String(e.text), String(e.source)]
				r.thrown = String(e.text) == "toward"
			if String(e.type) == "launch_plan" and int(e.target) == 1 and r.plan == "":
				r.plan = String(e.chosen)
		S.out.fx.clear()
		S.out.feed.clear()
		if r.full != "":
			break
	SimCore.dispose(S)
	return r


func _judge(name_: String, expect: String, r: Dictionary) -> void:
	if r.thrown:
		thrown += 1
	else:
		held_off += 1
	var said: String = "%s | %s%s" % ["THROWN" if r.thrown else "not", ("full send %s, %s" % [r.full, r.plan]) if r.full != "" else "no full send", "" if r.full != "" else " " + str(r.names)]
	print("  %-58s %s" % [name_, said])
	if expect != "info":
		ok(r.thrown == (expect == "thrown"), "%s: expected %s, got %s" % [name_, expect, said])


## A pad shape on the right stick, with button or trigger changes at given ticks: [[tick, "b" | "t", name, down], ...].
func _pad(side: float, tier: int, samples: Array, events: Array = []) -> Dictionary:
	var feed := func(hub: SimInputHub, t: int, d: float) -> void:
		for e in events:
			if int(e[0]) == t:
				if String(e[1]) == "b":
					hub.pad_button(PAD, String(e[2]), bool(e[3]))
				else:
					hub.pad_trigger(PAD, String(e[2]), 1.0 if bool(e[3]) else 0.0)
		var v: Vector2 = samples[t] if t < samples.size() else Vector2.ZERO
		hub.pad_stick_right(PAD, v.x * d, v.y)
	return _play(side, tier, samples.size(), feed)


func _pad_shapes() -> void:
	var tier: int = 3
	var top: int = _top_ticks(tier)
	var h: int = top + MARGIN
	print("tier %d: the top stage is due %d ticks after the push" % [tier, top])
	var yes: Array = [
		["straight toward, held to the top", _at(0, h)],
		["15 degrees up", _at(15, h)],
		["15 degrees down", _at(-15, h)],
		["30 degrees up", _at(30, h)],
		["30 degrees down", _at(-30, h)],
		["44 degrees up", _at(44, h)],
		["44 degrees down", _at(-44, h)],
		["only 74% of the way out", _at(0, h, 0.74)],
		["a slow push (half a second), then held", _sweep(0, 0, 0.0, 1.0, 30) + _at(0, h)],
		["relaxes to 55% and stays there", _at(0, 10) + _at(0, h, 0.55)],
		["wobbles 25 degrees either way", _wobble(h)],
		["rolls past toward into straight down, held", _at(0, 6) + _sweep(0, -90, 1.0, 1.0, 10) + _at(-90, h)],
		["comes up from below while still pushing out", _sweep(-70, 0, 0.0, 1.0, 8) + _at(0, h)],
		["held twice as long as needed", _at(0, top * 2)],
	]
	var no: Array = [
		["a flick", _at(0, 2)],
		["a tap held a moment", _at(0, 8)],
		["let go just before the top", _at(0, top - 8)],
		["a 65% push, held", _at(0, h, 0.65)],
		["46 degrees up", _at(46, h)],
		["46 degrees down", _at(-46, h)],
		["straight up", _at(90, h)],
		["straight down", _at(-90, h)],
		["away", _at(180, h)],
		["away and 30 degrees down", _at(-150, h)],
		["slips back to 45% part way", _at(0, top / 2) + _at(0, h, 0.45)],
		["down first, then rolled round to toward", _at(-90, 6) + _sweep(-90, 0, 1.0, 1.0, 8) + _at(0, h)],
		["slammed to the rim from below and swung round", _sweep(-80, 0, 1.0, 1.0, 6) + _at(0, h)],
	]
	for side in [1.0, -1.0]:
		print("rival on the %s" % ("right" if side > 0.0 else "left"))
		for row in yes:
			_judge(row[0], "thrown", _pad(side, tier, row[1]))
		for row in no:
			_judge(row[0], "not", _pad(side, tier, row[1]))
	# never let go: the stick is still out when the run ends
	var forever: Callable = func(hub: SimInputHub, _t: int, d: float) -> void:
		hub.pad_stick_right(PAD, d, 0.0)
	_judge("held and never let go", "not", _play(1.0, tier, top + 120, forever))


func _tiers() -> void:
	for tier in [1, 2, 4]:
		var top: int = _top_ticks(tier)
		print("tier %d: the top stage is due %d ticks after the push" % [tier, top])
		_judge("tier %d, straight toward, held to the top" % tier, "thrown", _pad(1.0, tier, _at(0, top + MARGIN)))
		_judge("tier %d, 30 degrees down, held to the top" % tier, "thrown", _pad(-1.0, tier, _at(-30, top + MARGIN)))
		_judge("tier %d, let go just before the top" % tier, "not", _pad(1.0, tier, _at(0, top - 8)))
		_thud(tier, top)
	_thud(3, _top_ticks(3))


## "Keep it there until the pad thuds": one thud, when the top stage is reached, and none for a hold let go before it.
func _thud(tier: int, top: int) -> void:
	var full: Dictionary = _pad(1.0, tier, _at(0, top + MARGIN))
	var short_: Dictionary = _pad(1.0, tier, _at(0, top - 8))
	print("  tier %d: the pad thuds at tick %s (the top is due %d after the push)" % [tier, str(full.thuds), top])
	ok(full.thuds.size() == 1 and int(full.thuds[0]) >= top - 2 and int(full.thuds[0]) <= top + 4, "tier %d: one thud, as the top stage is reached: %s, due %d" % [tier, str(full.thuds), top])
	ok(short_.thuds.is_empty(), "tier %d: no thud for a hold let go before the top: %s" % [tier, str(short_.thuds)])


## The presses beside it.
func _pad_holds() -> void:
	var tier: int = 3
	var top: int = _top_ticks(tier)
	var h: int = top + MARGIN
	var full: Array = _at(0, h)
	print("with another press")
	_judge("X tapped part way", "thrown", _pad(1.0, tier, full, [[30, "b", "west", true], [33, "b", "west", false]]))
	_judge("B tapped part way", "thrown", _pad(1.0, tier, full, [[30, "b", "east", true], [33, "b", "east", false]]))
	_judge("LB pressed part way (the guard drops the charge)", "not", _pad(1.0, tier, full, [[30, "b", "lb", true]]))
	_judge("LT pressed part way (the dodge drops the charge)", "not", _pad(1.0, tier, full, [[30, "t", "lt", true]]))
	var late: Array = _at(0, 0) + _sweep(0, 0, 0.0, 0.0, 12) + full   # twelve ticks of rest first, for the other press to be down
	_judge("RB held, then the push (that is the beam)", "not", _pad(1.0, tier, late, [[0, "b", "rb", true]]))
	_judge("RT held, then the push (the stick is inert)", "not", _pad(1.0, tier, late, [[0, "t", "rt", true]]))
	_judge("LB and RB held, then the push", "not", _pad(1.0, tier, late, [[0, "b", "lb", true], [0, "b", "rb", true]]))
	print("recorded, not judged")
	_judge("LB already held, then the push", "info", _pad(1.0, tier, late, [[0, "b", "lb", true]]))
	_judge("LT already held, then the push", "info", _pad(1.0, tier, late, [[0, "t", "lt", true]]))
	_judge("B held 12 ticks, then the push, B still down", "info", _pad(1.0, tier, late, [[0, "b", "east", true]]))
	var full_b: Array = _sweep(0, 0, 0.0, 0.0, 60) + full
	_judge("B held a whole second, then the push", "info", _pad(1.0, tier, full_b, [[0, "b", "east", true]]))


## Keys by tick: [[tick, code, down], ...], codes as toward or away from the rival ("T" and "A" are swapped in for the side).
func _keyb(side: float, tier: int, len_: int, events: Array, two: bool, fwd: String, back: String) -> Dictionary:
	var feed := func(hub: SimInputHub, t: int, d: float) -> void:
		for e in events:
			if int(e[0]) == t:
				var code: String = String(e[1])
				if code == "T":
					code = fwd if d > 0.0 else back
				hub.key(code, bool(e[2]))
	return _play(side, tier, len_, feed, true, two)


func _keys() -> void:
	var tier: int = 3
	var top: int = _top_ticks(tier)
	var h: int = top + MARGIN
	for side in [1.0, -1.0]:
		print("keyboard, one player, rival on the %s" % ("right" if side > 0.0 else "left"))
		var solo := func(rows: Array, len_: int) -> Dictionary:
			return _keyb(side, tier, len_, rows, false, "ArrowRight", "ArrowLeft")
		_judge("the arrow toward them, held to the top", "thrown", solo.call([[0, "T", true], [h, "T", false]], h))
		_judge("the arrow tapped", "not", solo.call([[0, "T", true], [3, "T", false]], 3))
		_judge("the arrow let go just before the top", "not", solo.call([[0, "T", true], [top - 8, "T", false]], top))
		_judge("down and toward pressed together (reads down)", "not", solo.call([[0, "ArrowDown", true], [0, "T", true], [h, "T", false], [h, "ArrowDown", false]], h))
		_judge("up and toward pressed together (reads up)", "not", solo.call([[0, "ArrowUp", true], [0, "T", true], [h, "T", false], [h, "ArrowUp", false]], h))
		_judge("toward first, down added later", "thrown", solo.call([[0, "T", true], [6, "ArrowDown", true], [h, "T", false], [h, "ArrowDown", false]], h))
		print("keyboard, two players, rival on the %s" % ("right" if side > 0.0 else "left"))
		var pair := func(rows: Array, len_: int) -> Dictionary:
			return _keyb(side, tier, len_, rows, true, "KeyD", "KeyA")
		_judge("the strike key with toward, held to the top", "thrown", pair.call([[0, "T", true], [0, "KeyB", true], [h, "KeyB", false], [h, "T", false]], h))
		_judge("the strike key alone (no direction is toward)", "thrown", pair.call([[0, "KeyB", true], [h, "KeyB", false]], h))
		_judge("the strike key with down", "not", pair.call([[0, "KeyS", true], [0, "KeyB", true], [h, "KeyB", false], [h, "KeyS", false]], h))
		_judge("the strike key with down and toward", "not", pair.call([[0, "KeyS", true], [0, "T", true], [0, "KeyB", true], [h, "KeyB", false], [h, "KeyS", false], [h, "T", false]], h))
		_judge("the strike key tapped", "not", pair.call([[0, "KeyB", true], [3, "KeyB", false]], 3))


func _from_file(path: String) -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	ok(d is Array and not (d as Array).is_empty(), "the shapes file is a list with at least one shape")
	if not (d is Array):
		return
	for row in d:
		var s: Array = []
		for p in row.samples:
			s.append(Vector2(float(p[0]), float(p[1])))
		_judge(String(row.name), String(row.expect), _pad(1.0, int(row.get("tier", 3)), s))
