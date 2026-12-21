extends SceneTree
## Headless checks for the four target actions (docs/controls/target-actions.md; timing.json switches.targetActions, off; the target spec's step 4, docs/ep/proposals/target-and-partner-spec.md section 9): previous target, next target,
## partner and call, named actions that every preset binds in its `targetBindings` (the D-pad on a pad, keys on the keyboards). Code reads the action, never a control: the layout turns a press into the action's edge, the hub
## reports it per slot, and which control sends it is a line of data. Rows: the data (the four actions are in actions.json; every pad and keyboard preset binds each once, on no control it already uses); off, nothing is bound
## and every record is what it always was; on, each control gives its action and nothing else (no stance, blow or move; the intent is the same integer); an edge lasts until a step takes it and a held control does not repeat it;
## the swapped hand moves them with the hand; the D-pad mirror of the strike stick keeps its priority; a rebinding in data moves the action; the hub gives each slot its own, on the solo keyboards, the shared keyboard and pads.
## From the repo root:
##   godot --headless --path . --script res://sim/input/test/target_actions_test.gd
## Second cut (the EP's amendments): the chord stand-in for a pad that strikes on the D-pad (Back held and a direction); the move stick's last push kept a few ticks after a press (the claw rule); the four in Remap;
## a D-pad press on a pad that has just come back is swallowed.
## Exit 0 if every check passes.

var fails: int = 0
var checks: int = 0
const ACTIONS: Array = ["target_prev", "target_next", "target_partner", "target_call"]
## The first bindings, by preset: control to action (the spec's step 4: the D-pad on a pad; keys on the keyboards).
const TABLE: Dictionary = {
	"arena": {"pad:dpad_left": "target_prev", "pad:dpad_right": "target_next", "pad:dpad_down": "target_partner", "pad:dpad_up": "target_call"},
	"simple-pad": {"pad:dpad_left": "target_prev", "pad:dpad_right": "target_next", "pad:dpad_down": "target_partner", "pad:dpad_up": "target_call"},
	"kb-solo": {"kb:KeyU": "target_prev", "kb:KeyO": "target_next", "kb:KeyH": "target_partner", "kb:KeyM": "target_call"},
	"kb-solo-swapped": {"kb:KeyJ": "target_prev", "kb:KeyL": "target_next", "kb:KeyK": "target_partner", "kb:KeyI": "target_call"},
	"kb-shared-p1": {"kb:Digit1": "target_prev", "kb:KeyC": "target_next", "kb:Tab": "target_partner", "kb:Digit2": "target_call"},
	"kb-shared-p2": {"kb:Digit8": "target_prev", "kb:Digit9": "target_next", "kb:Digit0": "target_partner", "kb:Digit7": "target_call"},
}


## The pad that strikes on the D-pad (the mirror on) has the D-pad's directions for its strike, so the four go to Back held and a direction: no pad is left without a button for any of them.
const PADS: Array = ["arena", "simple-pad"]
const CHORDS: Dictionary = {"pad:dpad_left": "target_prev", "pad:dpad_right": "target_next", "pad:dpad_down": "target_partner", "pad:dpad_up": "target_call"}


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	_sw(false, false)
	_data()
	_bind_dpad()
	_off()
	_sw(false, true)
	_on()
	_edges()
	_swapped()
	_rebind()
	_sw(true, true)
	_mirror()
	_chords()
	_hub_mirror()
	_sw(false, true)
	_claw()
	_remap()
	_returning()
	_hub()
	_sw(true, true)
	_bits()
	_sw(false, false)
	_hub_off()
	print("target_actions_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## The right stick switch and the target switch; everything else that changes a record is left as the data has it.
func _sw(right: bool, target: bool) -> void:
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = right
	sw["targetActions"] = target
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()


func _layout(id: String) -> SimLayout:
	return SimLayout.new(SimInputData.preset(id))


func _raw(id: String) -> Dictionary:
	for p in SimInputData.presets.values():
		if str(p.get("id", "")) == id:
			return p
	return {}


func _same_record(a: SimIntent, b: SimIntent) -> bool:
	return SimIntent.pack(a) == SimIntent.pack(b) and SimIntent.pack2(a) == SimIntent.pack2(b)


func _data() -> void:
	SimInputData.ensure()
	var ids: Array = []
	var f := FileAccess.open("res://data/input/actions.json", FileAccess.READ)
	var j = JSON.parse_string(f.get_as_text())
	for a in j["actions"]:
		ids.append(str(a["id"]))
	for a in ACTIONS:
		ok(ids.has(a), "data: actions.json has %s" % a)
	var tf := FileAccess.open("res://data/input/timing.json", FileAccess.READ)
	var tj = JSON.parse_string(tf.get_as_text())
	ok(tj["switches"].has("targetActions") and not bool(tj["switches"]["targetActions"]), "data: switches.targetActions is in timing.json and off")
	for id in TABLE:
		var p: Dictionary = _raw(id)
		if PADS.has(id):
			ok(not p.has("targetBindings"), "data: %s ships no target action on a button (Orb, 2026-12-19: the D-pad is the taunts'; the clicks are target_clicks_test)" % id)
			continue
		var tb: Array = p.get("targetBindings", [])
		var seen_a: Dictionary = {}
		var seen_c: Dictionary = {}
		var clash: bool = false
		var chord_n: int = 0
		for b in tb:
			seen_a[str(b["action"])] = true
			if b["controls"].size() == 1:
				seen_c[str(b["controls"][0])] = true
				ok(TABLE[id].get(str(b["controls"][0]), "") == str(b["action"]), "data: %s binds %s to %s" % [id, str(b["controls"]), str(b["action"])])
			else:
				chord_n += 1
				ok(str(b["controls"][0]) == "pad:back" and CHORDS.get(str(b["controls"][1]), "") == str(b["action"]), "data: %s's chord %s is %s" % [id, str(b["controls"]), str(b["action"])])
		ok(seen_a.size() == 4 and seen_c.size() == 4 and tb.size() == 4 + chord_n, "data: %s binds each of the four once on a control of its own (%d bindings)" % [id, tb.size()])
		ok(chord_n == (4 if id == "arena" else 0), "data: %s has %d chords (a pad that strikes on the D-pad: Back and a direction; Arena only, the Simple layout has no strike to share the D-pad with)" % [id, chord_n])
		for ob in p.get("bindings", []):
			for c in ob["controls"]:
				if seen_c.has(str(c)):
					clash = true
		ok(not clash, "data: %s: no target control is one the preset's own bindings already use" % id)
		if p.has("strikeBindings"):
			var clash2: bool = false
			for sb in p["strikeBindings"]:
				for c in sb["controls"]:
					if seen_c.has(str(c)) and str(sb["action"]) != "strike_mirror":
						clash2 = true
			ok(not clash2, "data: %s: nor one of its strike controls (the D-pad is shared with the strike mirror only, which keeps priority)" % id)
		var reserved: bool = false
		for c in seen_c:
			var s2: String = str(c)
			if ["kb:KeyN", "kb:KeyT", "kb:KeyY", "kb:KeyP", "kb:Escape"].has(s2) or s2.begins_with("kb:F") and s2.length() <= 6 and s2.substr(4).is_valid_int():
				reserved = true
		ok(not reserved, "data: %s uses no key the system keeps (N, T, Y, P, Escape, F-keys)" % id)
	for id in ["touch-simple", "touch-full"]:
		ok(not _raw(id).has("targetBindings"), "data: %s has none (touch is parked)" % id)
	# The two players on the shared keyboard never share a key.
	var shared: bool = false
	for c in TABLE["kb-shared-p1"]:
		if TABLE["kb-shared-p2"].has(c):
			shared = true
	ok(not shared, "data: the two shared-keyboard players have their own four keys")


## No shipped pad preset binds the four any more. A player can still give them buttons, and the mechanism (bindings, the Back chords under the D-pad mirror, the swap, the
## claw rule) is read here with the D-pad set the pads shipped with until 2026-12-19, put on the loaded presets and their swapped twins.
func _bind_dpad() -> void:
	for id in PADS:
		for swapped in [false, true]:
			var p: Dictionary = _raw(SimSwap.swapped_id(id) if swapped else id)
			var tb: Array = []
			for c in CHORDS:
				tb.append({"controls": [SimSwap.control(c) if swapped else c], "action": CHORDS[c]})
			if id == "arena":
				for c in CHORDS:
					tb.append({"controls": [SimSwap.control("pad:back") if swapped else "pad:back", SimSwap.control(c) if swapped else c], "action": CHORDS[c]})
			p["targetBindings"] = tb
	SimInputData.invalidate()


## Off: nothing is bound, and a press of the very control is nothing.
func _off() -> void:
	for id in TABLE:
		var p: Dictionary = SimInputData.preset(id)
		var any: bool = false
		for b in p.get("bindings", []):
			if ACTIONS.has(str(b["action"])):
				any = true
		ok(not any, "off: %s carries no target action in its bindings" % id)
		for c in TABLE[id]:
			var l: SimLayout = _layout(id)
			ok(not l.has_control(c), "off: %s does not own %s" % [id, c])
			var base: SimIntent = _layout(id).build()
			l.press(c)
			var i: SimIntent = l.build()
			ok(l.target_edges.is_empty() and _same_record(i, base), "off: a press of %s gives no target action and no change in the record" % c)
	# A key nothing uses and a D-pad press are what they were: the same intent as a layout nobody pressed.
	var l1: SimLayout = _layout("arena")
	l1.press("pad:dpad_left")
	ok(_same_record(l1.build(), _layout("arena").build()), "off: the D-pad press is no change in the record (the mirror is off)")
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	var rest := SimInputHub.new()
	rest.set_humans(true, false)
	hub.key("KeyU", true)
	hub.key("KeyH", true)
	hub.key("KeyM", true)
	ok(_same_record(hub.intent(0), rest.intent(0)), "off: U, H and M are nothing on the solo keyboard (the other layouts' keys, the shared keyboard's, do not reach slot 0)")
	ok(hub.target_actions_of(0).is_empty() and hub.target_actions_of(1).is_empty(), "off: the hub reports no target action")


func _on() -> void:
	for id in TABLE:
		var p: Dictionary = SimInputData.preset(id)
		var n: int = 0
		for b in p.get("bindings", []):
			if ACTIONS.has(str(b["action"])):
				n += 1
		ok(n == (8 if id == "arena" else 4) and not p.has("targetBindings"), "on: %s's four (and its chords) are joined to its bindings (%d)" % [id, n])
		for c in TABLE[id]:
			var action: String = TABLE[id][c]
			var l: SimLayout = _layout(id)
			var rest: SimIntent = _layout(id).build()
			ok(l.has_control(c), "on: %s owns %s" % [id, c])
			ok(l.press(c), "on: %s: pressing %s is taken" % [id, c])
			var i: SimIntent = l.build()
			ok(l.target_edges == [action], "on: %s: %s is %s: %s" % [id, c, action, str(l.target_edges)])
			ok(_same_record(i, rest), "on: %s: %s changes nothing in the intent (no stance, blow, move or wait)" % [id, c])
	# Held, a control does not repeat; let go and pressed again, it does.
	var l: SimLayout = _layout("arena")
	l.press("pad:dpad_right")
	l.build()
	l.consumed()
	l.build()
	ok(l.target_edges.is_empty(), "edge: spent by a step, a held D-pad right is not a second press")
	l.press("pad:dpad_right")
	l.build()
	ok(l.target_edges.is_empty(), "edge: a repeat press event of a held control is not a second press")
	l.release("pad:dpad_right")
	l.consumed()
	l.press("pad:dpad_right")
	l.build()
	ok(l.target_edges == ["target_next"], "edge: let go and pressed again is a new press")


func _edges() -> void:
	var l: SimLayout = _layout("arena")
	l.press("pad:dpad_down")
	l.press("pad:dpad_left")
	l.press("pad:dpad_up")
	l.press("pad:dpad_right")
	l.build()
	ok(l.target_edges == ACTIONS, "edge: all four on one tick come in the actions' order: %s" % str(l.target_edges))
	# An edge waits for a step (a tick the sim did not take shows it again), then is spent, and a pause drops it.
	l.build()
	ok(l.target_edges == ACTIONS, "edge: a build with no step between shows them again, as every edge does")
	l.consumed()
	l.build()
	ok(l.target_edges.is_empty(), "edge: and a step spends them")
	l.release("pad:dpad_down")
	l.press("pad:dpad_down")
	l.drop_edges()
	l.build()
	ok(l.target_edges.is_empty(), "edge: a press during a pause is dropped, like every press")
	# Other buttons never make one; a target press never reads as a blow: the face buttons and the shoulders are what they were.
	var f: SimLayout = _layout("arena")
	f.press("pad:west")
	var i: SimIntent = f.build()
	ok(i.light and f.target_edges.is_empty(), "edge: X is a light and no target action")
	# A press and the waited count of another edge are independent.
	var g: SimLayout = _layout("arena")
	g.press("pad:dpad_left")
	g.press("pad:west")
	var ig: SimIntent = g.build()
	ok(ig.light and ig.waited == 0 and g.target_edges == ["target_prev"], "edge: a D-pad press and a blow on one tick are both there, the blow's record unchanged")
	# reset
	var r: SimLayout = _layout("arena")
	r.press("pad:dpad_up")
	r.release_all()
	r.build()
	ok(r.target_edges.is_empty(), "edge: release_all lets go of a pending press")


## The left-handed swap moves the actions with the hand: the D-pad's go to the face buttons, as everything on the D-pad does.
func _swapped() -> void:
	var sw_id: String = SimSwap.swapped_id("arena")
	var l: SimLayout = _layout(sw_id)
	l.press("pad:west")
	l.build()
	ok(l.target_edges == ["target_prev"], "swap: in the swapped Arena the previous target is on the face button where the D-pad's left was (west): %s" % str(l.target_edges))
	var l2: SimLayout = _layout(sw_id)
	l2.press("pad:dpad_left")
	var i2: SimIntent = l2.build()
	ok(l2.target_edges.is_empty() and i2.light, "swap: and the D-pad's left is the light attack there")
	var names: Dictionary = {"pad:north": "target_call", "pad:south": "target_partner", "pad:east": "target_next", "pad:west": "target_prev"}
	var all_ok: bool = true
	for c in names:
		var l3: SimLayout = _layout(sw_id)
		l3.press(c)
		l3.build()
		all_ok = all_ok and l3.target_edges == [names[c]]
	ok(all_ok, "swap: the four face buttons carry the four actions in the swapped preset")


## Which control sends an action is a line of data: a preset that binds another one gives the same edge, and the code never names a control.
func _rebind() -> void:
	var p: Dictionary = {"id": "x", "device": "pad", "players": 1, "bindings": [
		{"controls": ["pad:ls"], "action": "move"},
		{"controls": ["pad:west"], "action": "target_next"},
		{"controls": ["pad:rb"], "action": "target_partner"},
		{"controls": ["pad:r3"], "action": "target_call"},
		{"controls": ["pad:back"], "action": "target_prev"},
	]}
	var l := SimLayout.new(p)
	ok(l.has_control("pad:west") and l.has_control("pad:rb") and not l.has_control("pad:dpad_left"), "rebind: the controls are the preset's, the D-pad is not one of them here")
	for pair in [["pad:west", "target_next"], ["pad:rb", "target_partner"], ["pad:r3", "target_call"], ["pad:back", "target_prev"]]:
		var m := SimLayout.new(p)
		m.press(str(pair[0]))
		m.build()
		ok(m.target_edges == [pair[1]], "rebind: %s sends %s" % [pair[0], pair[1]])
	var k := SimLayout.new({"id": "y", "device": "kb", "players": 1, "bindings": [{"controls": ["kb:KeyZ"], "action": "target_call"}]})
	k.press("kb:KeyZ")
	k.build()
	ok(k.target_edges == ["target_call"], "rebind: a key does the same")
	# A target action needs one control: a chord of two is not an action's binding and sends nothing.
	var ch := SimLayout.new({"id": "z", "device": "pad", "players": 1, "bindings": [{"controls": ["pad:lb", "pad:west"], "action": "target_next"}]})
	ch.press("pad:lb")
	ch.press("pad:west")
	ch.build()
	ok(ch.target_edges.is_empty(), "rebind: a chord is not a binding of a target action")


## The D-pad mirror of the strike stick (a setting, for a pad with no right stick) has priority: while it is on the D-pad is the strike stick and carries no target action.
func _mirror() -> void:
	var l: SimLayout = _layout("arena")
	l.set_mirror_dpad(false)
	l.press("pad:dpad_left")
	l.build()
	ok(l.target_edges == ["target_prev"], "mirror: with the mirror off the D-pad's left is the previous target (right stick switch on)")
	var m: SimLayout = _layout("arena")
	m.set_mirror_dpad(true)
	m.press("pad:dpad_left")
	m.build()
	ok(m.target_edges.is_empty(), "mirror: with the mirror on it is the strike stick's left, and no target action")
	ok(m.has_control("pad:dpad_left"), "mirror: the control is still the layout's (it is the strike)")
	var k: SimLayout = _layout("kb-solo")
	k.set_mirror_dpad(true)
	k.press("kb:KeyU")
	k.build()
	ok(k.target_edges == ["target_prev"], "mirror: a keyboard has no D-pad, so the mirror never takes its keys")
	m.set_mirror_dpad(false)
	m.release_all()
	m.press("pad:dpad_right")
	m.build()
	ok(m.target_edges == ["target_next"], "mirror: and turned off again, the D-pad is the target action again")


## The intent's target command (SimIntent.targetCmd, bits 27 to 29 of the second word, and the level bit targetManual, 30; the park's target-record patch). Without it in SimIntent this says so and skips; with it
## it checks that the layout writes them only with the right stick on (the second word is its), that they are edges, and that the hub's record carries them. Counted either way as one row.
func _bits() -> void:
	var probe := SimIntent.new()
	if not ("targetCmd" in probe):
		ok(true, "bits: SimIntent has no target command yet (the record patch is not applied): the edges are the hub's only (skipped, said)")
		print("  bits: skipped, SimIntent has no target command")
		return
	# One 3-bit command (bits 27 to 29) and a level bit (30) in a word 31 bits wide: the four actions are commands 1 to 4, in the actions' order.
	var want: Dictionary = {"target_prev": SimIntent.TARGET_PREV, "target_next": SimIntent.TARGET_NEXT, "target_partner": SimIntent.TARGET_PARTNER, "target_call": SimIntent.TARGET_CALL}
	for a in want:
		var l: SimLayout = _layout("arena")
		l.set_mirror_dpad(false)
		var c: String = ""
		for k in TABLE["arena"]:
			if TABLE["arena"][k] == a:
				c = k
		l.press(c)
		var i: SimIntent = l.build()
		ok(i.targetCmd == int(want[a]) and not i.targetManual, "bits: %s is command %d" % [a, int(want[a])])
		ok(SimIntent.pack2(i) == (int(want[a]) << 27), "bits: and the second word is that command alone (%d)" % SimIntent.pack2(i))
		var j := SimIntent.new()
		ok(SimIntent.unpack2(SimIntent.pack2(i), j) and j.targetCmd == int(want[a]) and not j.targetManual, "bits: it unpacks to the same command")
		ok(SimIntent.pack(i) == SimIntent.pack(_layout("arena").build()), "bits: and the first word is the same as with no press")
		ok(SimIntent.pack2(SimIntent.canon(i)) == SimIntent.pack2(i), "bits: canon keeps it")
		var cp := SimIntent.new()
		SimIntent.applyIntent(cp, i)
		ok(SimIntent.pack2(cp) == SimIntent.pack2(i), "bits: applyIntent copies it")
		l.consumed()
		ok(SimIntent.pack2(l.build()) == 0, "bits: a step spends it")
		SimIntent.clearIntent(cp)
		ok(SimIntent.pack2(cp) == 0, "bits: clearIntent clears it")
	# Every value of the field and the level bit round-trip, alone and beside the field below (dodgeHeld, bit 26), and a bit above the word is refused.
	for v in range(8):
		var s := SimIntent.new()
		s.targetCmd = v
		s.dodgeHeld = true
		var r := SimIntent.new()
		ok(SimIntent.pack2(s) == ((v << 27) | (1 << 26)) and SimIntent.unpack2(SimIntent.pack2(s), r) and r.targetCmd == v and r.dodgeHeld and not r.targetManual, "bits: command %d beside dodgeHeld" % v)
	var m := SimIntent.new()
	m.targetManual = true
	var mr := SimIntent.new()
	ok(SimIntent.pack2(m) == (1 << 30) and SimIntent.unpack2(1 << 30, mr) and mr.targetManual and mr.targetCmd == 0, "bits: the level bit (30) alone, reserved for the clicks' auto-target")
	ok(SimIntent.pack(m) == SimIntent.pack(SimIntent.new()), "bits: and neither field touches the first word")
	ok(SimIntent.BITS2 == 31 and not SimIntent.unpack2(1 << 31, SimIntent.new()), "bits: the second word is 31 bits and a bit above is refused")
	# Two actions on one tick: the first of previous, next, partner, call is the command (the layout's order; the hub still reports both edges).
	var two: SimLayout = _layout("arena")
	two.set_mirror_dpad(false)
	two.press("pad:dpad_right")
	two.press("pad:dpad_up")
	var ti: SimIntent = two.build()
	ok(ti.targetCmd == SimIntent.TARGET_NEXT and two.target_edges == ["target_next", "target_call"], "bits: next and call on one tick: the command is next, both edges reach the hub: %d %s" % [ti.targetCmd, str(two.target_edges)])
	# The right stick off: the command rides its word, so no command is written and the record is what it always was.
	_sw(false, true)
	var off: SimLayout = _layout("arena")
	off.set_mirror_dpad(false)
	off.press("pad:dpad_left")
	var oi: SimIntent = off.build()
	ok(oi.targetCmd == 0 and SimIntent.pack2(oi) == 0 and off.target_edges == ["target_prev"], "bits: the right stick off: no command in the record, the hub still has the edge")
	_sw(true, true)


func _hub_mirror() -> void:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.set_mirror("on", 0)
	hub.pad_button(5, "south", true)
	hub.pad_button(5, "south", false)
	hub.intent(0)   # the hub hands the layout its mirror setting at each intent, as it does every tick of a match
	hub.consumed()
	hub.pad_button(5, "back", true)
	hub.pad_button(5, "dpad_up", true)
	hub.intent(0)
	ok(hub.mirror_on(0) and hub.target_actions_of(0) == ["target_call"] and hub.target_mod_used_of(0), "hub mirror: Back and D-pad up is the call on a pad that strikes on the D-pad, and the hints mark is up: %s %s" % [str(hub.target_actions_of(0)), str(hub.target_mod_used_of(0))])
	hub.consumed()
	hub.pad_button(5, "dpad_up", false)
	hub.pad_button(5, "back", false)
	hub.intent(0)
	ok(not hub.target_mod_used_of(0) and hub.target_actions_of(0).is_empty(), "hub mirror: and with Back let go the mark is down and nothing is pressed")
	var plain := SimInputHub.new()
	plain.set_humans(true, false)
	plain.pad_button(5, "back", true)
	plain.pad_button(5, "dpad_up", true)
	plain.intent(0)
	ok(plain.target_actions_of(0) == ["target_call"] and not plain.target_mod_used_of(0), "hub mirror: with the mirror off the D-pad alone is the call and Back used nothing")


## The pad that strikes on the D-pad: the four go to Back held and a direction, the D-pad's strike does not fire under the modifier, and no pad is left without a button.
func _chords() -> void:
	for pair in [["arena", false], ["arena-swapped", true]]:
		var id: String = pair[0]
		var names: Dictionary = CHORDS
		if bool(pair[1]):
			names = {"pad:west": "target_prev", "pad:east": "target_next", "pad:south": "target_partner", "pad:north": "target_call"}
		for c in names:
			var l: SimLayout = _layout(id)
			l.set_mirror_dpad(true)
			ok(l.press("pad:back"), "chord: %s: Back is a control of the layout while the mirror strikes on the D-pad" % id)
			l.press(c)
			var i: SimIntent = l.build()
			var first: Array = l.target_edges.duplicate()
			var fired: bool = i.rsStart or i.rsHeld
			for k in range(5):
				l.consumed()
				var ik: SimIntent = l.build()
				fired = fired or ik.rsStart or ik.rsHeld
			ok(first == [names[c]], "chord: %s: Back and %s are %s with the mirror on: %s" % [id, c, names[c], str(first)])
			ok(not fired and l.target_mod_used, "chord: %s: and the D-pad's strike does not fire under Back for as long as it is held (six ticks; the modifier is marked used)" % id)
			l.release(c)
			l.release("pad:back")
			ok(not l.target_mod_used, "chord: %s: the mark goes with Back (the host's hints toggle on Back waits for it)" % id)
	# Without Back the D-pad is a strike, as the mirror always was.
	var m: SimLayout = _layout("arena")
	m.set_mirror_dpad(true)
	m.press("pad:dpad_left")
	var struck: bool = false
	for k in range(4):
		var im: SimIntent = m.build()
		struck = struck or im.rsStart or im.rsHeld
		m.consumed()
	ok(struck and m.target_edges.is_empty(), "chord: with no Back the D-pad's left is the strike's, and no action")
	# With the mirror off the chord is not live (the plain D-pad is): one press, one action.
	var o: SimLayout = _layout("arena")
	o.set_mirror_dpad(false)
	o.press("pad:back")
	o.press("pad:dpad_right")
	o.build()
	ok(o.target_edges == ["target_next"] and not o.target_mod_used, "chord: with the mirror off the D-pad alone is the action, the chord adds nothing")
	# The four are all reachable on a pad with the mirror on (none stranded), and the Simple layout never shares its D-pad.
	var reach: Dictionary = {}
	for c in CHORDS:
		var r: SimLayout = _layout("arena")
		r.set_mirror_dpad(true)
		r.press("pad:back")
		r.press(c)
		r.build()
		for a in r.target_edges:
			reach[a] = true
	ok(reach.size() == 4, "chord: all four actions are reachable on a pad whose D-pad strikes (none stranded)")
	var sp: SimLayout = _layout("simple-pad")
	sp.set_mirror_dpad(true)
	sp.press("pad:dpad_up")
	sp.build()
	ok(sp.target_edges == ["target_call"], "chord: the Simple layout has no strike on the D-pad, so its D-pad stays the actions")


## The claw rule: a press of a target action from a pad keeps the move stick's last push for a few ticks (a thumb that leaves the stick for the D-pad would stop the fighter).
func _claw() -> void:
	var keep: int = SimInputData.ti(["target", "keepStickTicks"], 6)
	var l: SimLayout = _layout("arena")
	l.axis("pad:ls", 1.0, 0.0)
	var i0: SimIntent = l.build()
	ok(i0.mx == 1.0, "claw: the stick pushed right moves right")
	l.consumed()
	l.axis("pad:ls", 0.0, 0.0)
	l.press("pad:dpad_right")
	var held: Array = []
	for k in range(keep + 3):
		held.append(l.build().mx)
		l.consumed()
	var n_kept: int = 0
	for v in held:
		if v == 1.0:
			n_kept += 1
	ok(n_kept == keep and held[keep - 1] == 1.0 and held[keep] == 0.0, "claw: the last push stands for %d ticks after the press, then the stick is as it is (%s)" % [keep, str(held)])
	# No press: the stick let go is at rest at once.
	var q: SimLayout = _layout("arena")
	q.axis("pad:ls", 1.0, 0.0)
	q.build()
	q.consumed()
	q.axis("pad:ls", 0.0, 0.0)
	ok(q.build().mx == 0.0, "claw: with no target press a stick let go is at rest at once")
	# A push long past is not revived by a press.
	var f: SimLayout = _layout("arena")
	f.axis("pad:ls", 1.0, 0.0)
	f.build()
	f.consumed()
	f.axis("pad:ls", 0.0, 0.0)
	for k in range(40):
		f.build()
		f.consumed()
	f.press("pad:dpad_left")
	ok(f.build().mx == 0.0, "claw: a push from long ago is not kept by a press")
	# The press does not hold a stick the thumb is still on, nor a stick pushed the other way.
	var g: SimLayout = _layout("arena")
	g.axis("pad:ls", 1.0, 0.0)
	g.build()
	g.consumed()
	g.press("pad:dpad_down")
	g.axis("pad:ls", -1.0, 0.0)
	ok(g.build().mx == -1.0, "claw: a new push replaces the kept one")
	# A keyboard has no thumb to move: its movement keys are held keys.
	var k: SimLayout = _layout("kb-solo")
	k.press("kb:KeyD")
	k.build()
	k.consumed()
	k.release("kb:KeyD")
	k.press("kb:KeyO")
	ok(k.build().mx == 0.0, "claw: a keyboard's released movement key stops at once (nothing to keep)")


## Remap: the four are ordinary bindings once the switch is on, a player can move each, and the layout's own checks find nothing wrong with them.
func _remap() -> void:
	for id in ["arena", "simple-pad", "kb-solo", "kb-solo-swapped", "kb-shared-p1", "kb-shared-p2"]:
		var p: Dictionary = SimInputData.preset(id)
		var rows: Array = SimInputRemap.listing(p)
		var got: Dictionary = {}
		var fixed_n: int = 0
		for r in rows:
			if ACTIONS.has(str(r["action"])):
				if bool(r["fixed"]):
					fixed_n += 1
				else:
					got[str(r["action"])] = r
		ok(got.size() == 3 and not got.has("target_partner"), "remap: %s lists previous, next and call as rows a player can change, and no Head for partner (%d)" % [id, got.size()])
		ok(fixed_n == (3 if id == "arena" else 0), "remap: %s's chords are listed as fixed rows (%d): the screen shows them, a rebind never changes them" % [id, fixed_n])
		var probs: Array = SimInputRemap.check_bindings(p)
		var mine: int = 0
		for pr in probs:
			if ACTIONS.has(str(pr.get("action", ""))):
				mine += 1
		ok(mine == 0, "remap: %s: the layout's own checks (conflict, reserved, device) find nothing wrong with the four (%s)" % [id, str(probs)])
	# A rebind: the next target moves to a free control, the old one is free, and the diff carries only it.
	var kb: Dictionary = SimInputData.preset("kb-solo")
	var res: Dictionary = SimInputRemap.rebind(kb, "target_next", null, 0, ["kb:KeyB"])
	ok(bool(res["ok"]), "remap: target_next moves to B on the solo keyboard: %s" % str(res.get("error", "")))
	var moved: Dictionary = res["preset"]
	var l := SimLayout.new(moved)
	l.press("kb:KeyB")
	l.build()
	ok(l.target_edges == ["target_next"], "remap: and B sends it")
	var l2 := SimLayout.new(moved)
	l2.press("kb:KeyO")
	l2.build()
	ok(l2.target_edges.is_empty(), "remap: and O no longer does")
	var d: Array = SimInputRemap.diff(SimInputData.original("kb-solo"), moved)
	ok(d.size() == 1 and str(d[0]["action"]) == "target_next" and d[0]["controls"] == ["kb:KeyB"], "remap: the saved file carries just that one: %s" % str(d))
	# A conflict is named, not silently shared.
	var bad: Dictionary = SimInputRemap.rebind(kb, "target_next", null, 0, ["kb:KeyJ"])
	ok(not bool(bad["ok"]) and str(bad.get("conflict", {}).get("action", "")) == "light", "remap: J is the light attack's: refused, and it names it")
	# A pad's: the call to a free button.
	var pad: Dictionary = SimInputData.preset("arena")
	var pr: Dictionary = SimInputRemap.rebind(pad, "target_call", null, 0, ["pad:l3"])
	ok(bool(pr["ok"]) or str(pr.get("conflict", {}).get("action", "")) != "", "remap: the pad's call can be moved (or the screen is told what is in the way)")


## A D-pad press on a pad that has just come back is swallowed, as A is: it is not a target action.
func _returning() -> void:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(5, "south", true)
	hub.pad_button(5, "south", false)
	hub.intent(0)
	hub.consumed()
	hub.pad_disconnected(5)
	hub.set_humans(true, false)
	hub.pad_button(5, "dpad_right", true)   # the press that brings it back
	var i: SimIntent = hub.intent(0)
	ok(hub.target_actions_of(0).is_empty(), "return: the D-pad press that brings a lost pad back is no target action: %s" % str(hub.target_actions_of(0)))
	hub.consumed()
	hub.pad_button(5, "dpad_right", false)
	hub.pad_button(5, "dpad_right", true)
	hub.intent(0)
	ok(hub.target_actions_of(0) == ["target_next"], "return: the next press is: %s" % str(hub.target_actions_of(0)))


func _tick(hub: SimInputHub, slot: int) -> SimIntent:
	var i: SimIntent = hub.intent(slot)
	return i


func _hub() -> void:
	# One human on the keyboard.
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	ok(hub.key("KeyU", true), "hub: U is a key of the solo keyboard (previous target)")
	var i: SimIntent = hub.intent(0)
	ok(hub.target_actions_of(0) == ["target_prev"] and hub.target_actions_of(1).is_empty(), "hub: slot 0 has the previous target, slot 1 nothing: %s" % str(hub.target_actions_of(0)))
	ok(not i.light and not i.heavy and i.mx == 0.0 and i.my == 0.0, "hub: and the record has nothing else")
	hub.consumed()
	hub.key("KeyU", false)
	hub.key("KeyM", true)
	hub.intent(0)
	ok(hub.target_actions_of(0) == ["target_call"], "hub: M is the call")
	hub.consumed()
	hub.key("KeyM", false)
	# A pad.
	var hp := SimInputHub.new()
	hp.set_humans(true, false)
	hp.pad_button(5, "dpad_down", true)
	hp.intent(0)
	ok(hp.device_of(0) == "pad" and hp.target_actions_of(0) == ["target_partner"], "hub: a pad's D-pad down is the partner for the slot that holds it: %s" % str(hp.target_actions_of(0)))
	hp.consumed()
	hp.pad_button(5, "dpad_down", false)
	hp.pad_button(5, "dpad_right", true)
	hp.intent(0)
	ok(hp.target_actions_of(0) == ["target_next"], "hub: D-pad right is the next target")
	# Two pads: each gives its own slot its action.
	var h2 := SimInputHub.new()
	h2.set_humans(true, true)
	h2.pad_button(3, "west", true)
	h2.pad_button(7, "west", true)
	h2.consumed()
	h2.pad_button(3, "west", false)
	h2.pad_button(7, "west", false)
	h2.pad_button(7, "dpad_left", true)
	h2.intent(0)
	h2.intent(1)
	ok(h2.target_actions_of(0).is_empty() and h2.target_actions_of(1) == ["target_prev"], "hub: two pads: pad 7's D-pad left is slot 1's previous target and slot 0's nothing")
	# The shared keyboard: each player has their own four keys.
	var hs := SimInputHub.new()
	hs.set_humans(true, true)
	hs.key("KeyF", true)
	hs.key("Digit1", true)
	hs.key("KeyH", true)
	hs.key("Digit9", true)
	hs.intent(0)
	hs.intent(1)
	ok(hs.target_actions_of(0) == ["target_prev"] and hs.target_actions_of(1) == ["target_next"], "hub: the shared keyboard: 1 is the left player's previous target, 9 the right player's next: %s %s" % [str(hs.target_actions_of(0)), str(hs.target_actions_of(1))])
	hs.consumed()
	hs.intent(0)
	hs.intent(1)
	ok(hs.target_actions_of(0).is_empty() and hs.target_actions_of(1).is_empty(), "hub: and a step spends them")
	# Swapped solo keyboard.
	var hw := SimInputHub.new()
	hw.set_humans(true, false)
	hw.set_hand_layout("swapped", 0)
	hw.key("KeyL", true)
	hw.intent(0)
	ok(hw.target_actions_of(0) == ["target_next"], "hub: the swapped keyboard's own key (L) is the next target: %s" % str(hw.target_actions_of(0)))


func _hub_off() -> void:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(5, "dpad_down", true)
	var i: SimIntent = hub.intent(0)
	ok(hub.target_actions_of(0).is_empty(), "hub off: the D-pad down is no partner")
	var hk := SimInputHub.new()
	hk.set_humans(true, false)
	ok(not hk.key("Digit1", true) and not hk.key("Tab", true) and not hk.key("Digit8", true), "hub off: the number-row keys and Tab are no key of any keyboard layout")
