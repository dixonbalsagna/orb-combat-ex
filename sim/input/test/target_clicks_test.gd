extends SceneTree
## Headless checks for the stick clicks (switches.targetClicks, off; Orb's layout 1 of 2026-12-19; docs/controls/target-actions.md): L3 the next target, R3 the
## nearest, both clicks auto-target on or off, keys for the last two, no stick click Escape, and what stays as it was with the switch off.
##   bash tools/godot-run.sh --path . --script res://sim/input/test/target_clicks_test.gd

var checks: int = 0
var fails: int = 0

const CLICKS: Array = ["target_nearest", "target_auto", "target_next", "target_prev", "target_partner", "target_call"]
const KEYS: Dictionary = {   # preset -> [nearest, auto]
	"kb-solo": ["kb:KeyZ", "kb:KeyB"],
	"kb-solo-swapped": ["kb:KeyH", "kb:KeyN"],
	"kb-shared-p1": ["kb:Digit3", "kb:Digit4"],
	"kb-shared-p2": ["kb:Minus", "kb:Equal"],
}


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	_data()
	_sw(true, false)
	_off()
	_sw(true, true)
	_singles()
	_chord()
	_flick()
	_brace()
	_swapped()
	_keys()
	_remap()
	_hub()
	_sw(false, true)
	_no_right_stick()
	_sw(true, false)
	print("target_clicks_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _sw(right: bool, clicks: bool) -> void:
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = right
	sw["targetClicks"] = clicks
	sw["targetActions"] = false
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()


func _layout(id: String) -> SimLayout:
	return SimLayout.new(SimInputData.preset(id))


func _bound(p: Dictionary, action: String) -> Array:
	var out: Array = []
	for b in p.get("bindings", []):
		if str(b["action"]) == action:
			out.append(b["controls"])
	return out


## Build and step `n` times; returns every target edge and every command seen, and whether any tick braced or escaped.
func _run(l: SimLayout, n: int) -> Dictionary:
	var edges: Array = []
	var cmds: Array = []
	var brace: bool = false
	for k in range(n):
		var i: SimIntent = l.build()
		edges.append_array(l.target_edges)
		if i.targetCmd != 0:
			cmds.append(i.targetCmd)
		brace = brace or i.brace
		l.consumed()
	return {"edges": edges, "cmds": cmds, "brace": brace}


func _data() -> void:
	SimInputData.ensure()
	var f := FileAccess.open("res://data/input/timing.json", FileAccess.READ)
	var tj = JSON.parse_string(f.get_as_text())
	ok(tj["switches"].has("targetClicks") and not bool(tj["switches"]["targetClicks"]), "data: switches.targetClicks is in timing.json and off")
	for id in ["arena", "simple-pad"]:
		var p: Dictionary = SimInputData.presets[id]
		var cb: Array = p.get("clickBindings", [])
		ok(cb.size() == 3 and cb[0]["controls"] == ["pad:l3"] and cb[0]["action"] == "target_next" and cb[1]["controls"] == ["pad:r3"] and cb[1]["action"] == "target_nearest" and cb[2]["controls"] == ["pad:l3", "pad:r3"] and cb[2]["action"] == "target_auto", "data: %s: L3 next, R3 nearest, both auto" % id)
		ok(not p.has("targetBindings"), "data: %s puts no target action on a button (the D-pad is the taunts')" % id)
	for id in KEYS:
		var p2: Dictionary = SimInputData.presets[id]
		var cb2: Array = p2.get("clickBindings", [])
		ok(cb2.size() == 2 and cb2[0]["controls"] == [KEYS[id][0]] and cb2[1]["controls"] == [KEYS[id][1]], "data: %s: a key for nearest and one for auto" % id)
		var used: Dictionary = {}
		var clash: Array = []
		for k in ["bindings", "strikeBindings", "targetBindings", "clickBindings"]:
			for b in p2.get(k, []):
				if b.get("layer", null) != null or b["controls"].size() != 1:
					continue
				var c: String = str(b["controls"][0])
				if used.has(c):
					clash.append(c)
				used[c] = true
		ok(clash.is_empty(), "data: %s: no key does two jobs: %s" % [id, str(clash)])
	ok(SimInputData.presets["arena-swapped"]["clickBindings"][0]["controls"] == ["pad:r3"] and SimInputData.presets["arena-swapped"]["clickBindings"][1]["controls"] == ["pad:l3"], "data: the left-handed swap carries the clicks with the sticks")
	for id in ["touch-simple", "touch-full"]:
		ok(not SimInputData.presets[id].has("clickBindings"), "data: %s has none (touch is parked)" % id)


## Off: nothing of it is joined, and the two clicks are what they were.
func _off() -> void:
	for id in ["arena", "simple-pad", "kb-solo", "kb-shared-p1", "kb-shared-p2", "arena-swapped"]:
		var p: Dictionary = SimInputData.preset(id)
		var any: int = 0
		for a in CLICKS:
			any += _bound(p, a).size()
		ok(any == 0 and not p.has("braceClick"), "off: %s carries no target action" % id)
	ok(_bound(SimInputData.preset("arena"), "brace_key") == [["pad:l3"]], "off: Arena's L3 is the brace button, as it was")
	ok(_bound(SimInputData.preset("simple-pad"), "escape").is_empty(), "off: and the Simple pad's R3 is free (Escape is no button)")
	var l: SimLayout = _layout("arena")
	l.press("pad:l3")
	l.press("pad:r3")
	var r: Dictionary = _run(l, 12)
	ok(r["edges"].is_empty() and r["cmds"].is_empty(), "off: both clicks send no target action and no command")


func _singles() -> void:
	ok(_bound(SimInputData.preset("arena"), "brace_key").is_empty() and str(SimInputData.preset("arena").get("braceClick", "")) == "pad:l3", "on: Arena's L3 gives up the brace button, kept aside")
	ok(_bound(SimInputData.preset("simple-pad"), "escape").is_empty() and _bound(SimInputData.preset("arena"), "escape").is_empty(), "on: no stick click is Escape")
	var w: int = SimInputData.ti(["tapHold", "chordWindow"], 6)
	for pair in [["pad:l3", "target_next", SimIntent.TARGET_NEXT], ["pad:r3", "target_nearest", SimIntent.TARGET_NEAREST]]:
		# A quick click: sent on its release, at once.
		var q: SimLayout = _layout("arena")
		ok(q.has_control(pair[0]) and q.press(pair[0]), "on: %s is taken" % pair[0])
		q.release(pair[0])
		var i: SimIntent = q.build()
		ok(q.target_edges == [pair[1]] and i.targetCmd == pair[2], "on: a quick %s is %s, command %d: %s %d" % [pair[0], pair[1], pair[2], str(q.target_edges), i.targetCmd])
		ok(not i.brace and i.special == 0 and i.taunt == 0, "on: and nothing else")
		# A held click: sent once, after the wait for the other click.
		var h: SimLayout = _layout("arena")
		h.press(pair[0])
		var at: int = -1
		var n: int = 0
		for k in range(w + 8):
			h.build()
			if h.target_edges == [pair[1]]:
				n += 1
				if at < 0:
					at = k + 1
			h.consumed()
		ok(n == 1 and at == w + 1, "on: a held %s sends once, %d ticks after it (the wait for the other click): at %d, %d times" % [pair[0], w + 1, at, n])
		h.release(pair[0])
		ok(_run(h, 4)["edges"].is_empty(), "on: and its release sends nothing more")
	# The move stick is not held over by a click (the thumb is on it).
	var m: SimLayout = _layout("arena")
	m.axis("pad:ls", 1.0, 0.0)
	m.build()
	m.consumed()
	m.press("pad:l3")
	m.axis("pad:ls", 0.0, 0.0)
	ok(m.build().mx == 0.0, "on: a click keeps no push (nothing to keep: the thumb is on the stick)")
	# A pause drops a waiting click.
	var d: SimLayout = _layout("arena")
	d.press("pad:l3")
	d.drop_edges()
	ok(_run(d, w + 4)["edges"].is_empty(), "on: a click waiting when a pause came is dropped")


func _chord() -> void:
	var w: int = SimInputData.ti(["tapHold", "chordWindow"], 6)
	for order in [["pad:l3", "pad:r3"], ["pad:r3", "pad:l3"]]:
		for gap in [0, 3, w]:
			var l: SimLayout = _layout("arena")
			l.press(order[0])
			var before: Array = _run(l, gap)["edges"]
			l.press(order[1])
			var r: Dictionary = _run(l, w + 6)
			ok(before.is_empty() and r["edges"] == ["target_auto"] and r["cmds"].is_empty(), "chord: %s then %s %d apart is auto alone, no command: %s %s" % [order[0], order[1], gap, str(before), str(r["edges"])])
			l.release(order[0])
			l.release(order[1])
			ok(_run(l, 4)["edges"].is_empty(), "chord: and letting go sends nothing")
	# Too far apart: two clicks, two actions.
	var f: SimLayout = _layout("arena")
	f.press("pad:l3")
	var a: Array = _run(f, w + 3)["edges"]
	f.press("pad:r3")
	a.append_array(_run(f, w + 3)["edges"])
	ok(a == ["target_next", "target_nearest"], "chord: %d apart is next, then nearest: %s" % [w + 3, str(a)])
	# One click tapped and let go before the other: two actions, not the chord.
	var t: SimLayout = _layout("arena")
	t.press("pad:l3")
	t.release("pad:l3")
	var b: Array = _run(t, 2)["edges"]
	t.press("pad:r3")
	t.release("pad:r3")
	b.append_array(_run(t, 3)["edges"])
	ok(b == ["target_next", "target_nearest"], "chord: two quick taps in turn are two actions: %s" % str(b))


## The attack stick's own click is nothing while that stick is out: a hard flick clicks it.
func _flick() -> void:
	var far: float = 0.9
	var l: SimLayout = _layout("arena")
	l.axis("pad:rs", far, 0.0)
	l.press("pad:r3")
	l.release("pad:r3")
	ok(_run(l, 10)["edges"].is_empty(), "flick: R3 with the attack stick pushed out is no nearest")
	var s: SimLayout = _layout("arena")
	s.axis("pad:rs", 0.2, 0.0)
	s.press("pad:r3")
	s.release("pad:r3")
	ok(_run(s, 3)["edges"] == ["target_nearest"], "flick: a stick barely off centre is a click")
	var m: SimLayout = _layout("arena")
	m.axis("pad:ls", far, 0.0)
	m.press("pad:l3")
	m.release("pad:l3")
	ok(_run(m, 3)["edges"] == ["target_next"], "flick: L3 while steering is the next target, as meant")
	var c: SimLayout = _layout("arena")
	c.press("pad:l3")
	c.axis("pad:rs", far, 0.0)
	c.press("pad:r3")
	var rc: Array = _run(c, 12)["edges"]
	ok(rc == ["target_next"], "flick: a flick's click beside a held L3 is no chord, and L3 does its own: %s" % str(rc))
	var sw: SimLayout = _layout("arena-swapped")
	sw.axis("pad:ls", far, 0.0)
	sw.press("pad:l3")
	sw.release("pad:l3")
	ok(_run(sw, 10)["edges"].is_empty(), "flick: swapped, the attack stick is the left one and its click is guarded")


## A player whose brace style is the button (no flick read) keeps the button on L3.
func _brace() -> void:
	var l: SimLayout = _layout("arena")
	l.set_brace_flick(false)
	l.press("pad:lb")
	l.press("pad:l3")
	var r: Dictionary = _run(l, 14)
	ok(r["brace"] and r["edges"].is_empty(), "brace: with the flick read off, L3 is the brace button and no target action: %s %s" % [str(r["brace"]), str(r["edges"])])
	var o: SimLayout = _layout("arena")
	o.set_brace_flick(false)
	o.press("pad:r3")
	o.release("pad:r3")
	ok(_run(o, 3)["edges"] == ["target_nearest"], "brace: R3 is still the nearest")
	var f: SimLayout = _layout("arena")
	f.press("pad:lb")
	f.press("pad:l3")
	var rf: Dictionary = _run(f, 14)
	ok(not rf["brace"] and rf["edges"] == ["target_next"], "brace: with the flick read on (as shipped), L3 is the next target")


func _swapped() -> void:
	for pair in [["pad:r3", "target_next"], ["pad:l3", "target_nearest"]]:
		var l: SimLayout = _layout("arena-swapped")
		l.press(pair[0])
		l.release(pair[0])
		ok(_run(l, 3)["edges"] == [pair[1]], "swap: %s is %s" % [pair[0], pair[1]])
	var c: SimLayout = _layout("arena-swapped")
	c.press("pad:l3")
	c.press("pad:r3")
	ok(_run(c, 10)["edges"] == ["target_auto"], "swap: both are auto still")


func _keys() -> void:
	for id in KEYS:
		var n: SimLayout = _layout(id)
		n.press(KEYS[id][0])
		var i: SimIntent = n.build()
		ok(n.target_edges == ["target_nearest"] and i.targetCmd == SimIntent.TARGET_NEAREST, "keys: %s: %s is nearest at once" % [id, KEYS[id][0]])
		var a: SimLayout = _layout(id)
		a.press(KEYS[id][1])
		var j: SimIntent = a.build()
		ok(a.target_edges == ["target_auto"] and j.targetCmd == 0, "keys: %s: %s is auto, no command" % [id, KEYS[id][1]])


func _remap() -> void:
	var p: Dictionary = SimInputData.preset("arena")
	var by: Dictionary = {}
	for r in SimInputRemap.listing(p):
		if CLICKS.has(str(r["action"])):
			by[str(r["action"])] = r
	ok(by.size() == 5 and not by.has("target_partner"), "remap: Arena lists five, and no Head for partner (%s)" % str(by.keys()))
	ok(by.has("target_next") and by["target_next"]["controls"] == ["pad:l3"] and not by["target_next"]["fixed"], "remap: next is a row on L3 a player can move")
	ok(by.has("target_nearest") and by["target_nearest"]["controls"] == ["pad:r3"], "remap: nearest is a row on R3")
	ok(by.has("target_auto") and by["target_auto"]["fixed"], "remap: both clicks is a fixed row")
	for a in ["target_prev", "target_call"]:
		ok(by.has(a) and (by[a]["controls"] as Array).is_empty(), "remap: %s is a row with no control, to be filled" % a)
	var res: Dictionary = SimInputRemap.rebind(p, "target_prev", null, 0, ["pad:dpad_left"])
	ok(bool(res["ok"]) or str(res.get("conflict", {}).get("action", "")) == "strike_mirror", "remap: previous can be given a button: %s" % str(res.get("error", "")))
	if bool(res["ok"]):
		var l := SimLayout.new(res["preset"])
		l.press("pad:dpad_left")
		ok(_run(l, 3)["edges"] == ["target_prev"], "remap: and it sends it")
	var bad: Array = []
	for pr in SimInputRemap.check_bindings(p):
		if CLICKS.has(str(pr.get("action", ""))):
			bad.append(pr)
	ok(bad.is_empty(), "remap: the layout's own checks find nothing wrong with them: %s" % str(bad))


func _click(hub: SimInputHub, name: String, down: bool) -> void:
	hub.pad_button(5, name, down)


## One tick of the hub for slot 0: the record, and the rumble it asked for.
func _tick(hub: SimInputHub) -> Dictionary:
	var i: SimIntent = hub.intent(0)
	var kinds: Array = []
	for h in hub.take_haptics():
		if str(h["kind"]).begins_with("target_auto"):
			kinds.append(str(h["kind"]))
	hub.consumed()
	return {"i": i, "kinds": kinds}


func _both(hub: SimInputHub) -> Array:
	_click(hub, "l3", true)
	_click(hub, "r3", true)
	var kinds: Array = _tick(hub)["kinds"]
	_click(hub, "l3", false)
	_click(hub, "r3", false)
	kinds.append_array(_tick(hub)["kinds"])
	return kinds


func _hub() -> void:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	_click(hub, "south", true)
	_click(hub, "south", false)
	_tick(hub)
	ok(hub.auto_target_of(0) and not _tick(hub)["i"].targetManual, "hub: auto-target is on to start, and the record's bit is down")
	var k: Array = _both(hub)
	var t: Dictionary = _tick(hub)
	ok(not hub.auto_target_of(0) and t["i"].targetManual and k == ["target_auto_off"], "hub: both clicks turn it off: the bit is on every tick after, with the one slow tap: %s" % str(k))
	var w2: int = SimIntent.pack2(t["i"])
	var back := SimIntent.new()
	ok(((w2 >> 30) & 1) == 1 and SimIntent.unpack2(w2, back) and back.targetManual, "hub: the bit is bit 30 of the second word and comes back")
	ok(_tick(hub)["i"].targetManual, "hub: it is a level: still on two ticks later")
	k = _both(hub)
	ok(hub.auto_target_of(0) and not _tick(hub)["i"].targetManual and k == ["target_auto_on"], "hub: both again turn it on, with the two quick taps: %s" % str(k))
	ok(SimHaptics.steps("target_auto_on", "pad").size() == 2 and SimHaptics.steps("target_auto_off", "pad").size() == 1, "hub: two steps for on, one for off")
	hub.set_tap_level("off", 0)
	k = _both(hub)
	ok(not hub.auto_target_of(0) and k.is_empty(), "hub: with Target tap off it still flips, with no rumble")
	hub.set_tap_level("medium", 0)
	hub.set_auto_target(true, 0)
	ok(hub.auto_target_of(0) and not _tick(hub)["i"].targetManual, "hub: the settings row sets it")
	hub.set_target_clicks_live(false)
	k = _both(hub)
	ok(hub.auto_target_of(0) and k.is_empty(), "hub: in a one-on-one (the host says) both clicks flip nothing and say nothing")
	hub.set_target_clicks_live(true)
	ok(hub.auto_target_of(1), "hub: the other player's is their own")


## With the right stick off there is no second word: nothing is written.
func _no_right_stick() -> void:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	_click(hub, "south", true)
	_click(hub, "south", false)
	_tick(hub)
	hub.set_auto_target(false, 0)
	_click(hub, "l3", true)
	_click(hub, "l3", false)
	var i: SimIntent = _tick(hub)["i"]
	ok(not i.targetManual and i.targetCmd == 0 and SimIntent.pack2(i) == 0, "no right stick: the record is what it was")
