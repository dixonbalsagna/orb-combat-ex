extends SceneTree
## Headless checks for the D-pad (switches.dpadTaunts and switches.partnerView, both off; Orb, 2026-12-19): Left, Right and Down are the three taunts (the record's
## special 4, 5, 6), Up is the partner view (a tap and a short hold, reported by the hub, never in the record), and no pad or key button is Escape (rulings section 8.1).
##   bash tools/godot-run.sh --path . --script res://sim/input/test/dpad_test.gd

var checks: int = 0
var fails: int = 0

const PAD: Dictionary = {"pad:dpad_left": "taunt_1", "pad:dpad_right": "taunt_2", "pad:dpad_down": "taunt_3", "pad:dpad_up": "partner_view"}
const KEYS: Dictionary = {   # taunt 1, 2, 3, the view
	"kb-solo": ["kb:Digit1", "kb:Digit2", "kb:Digit3", "kb:Digit4"],
	"kb-solo-swapped": ["kb:Digit8", "kb:Digit9", "kb:Digit0", "kb:Digit7"],
	"kb-shared-p1": ["kb:Digit5", "kb:Digit6", "kb:Backquote", "kb:KeyX"],
	"kb-shared-p2": ["kb:ArrowLeft", "kb:ArrowRight", "kb:ArrowDown", "kb:ArrowUp"],
}


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	_data()
	_no_escape()
	_sw(false, false, false)
	_off()
	_sw(true, true, true)
	_taunts()
	_view()
	_mirror()
	_swapped()
	_remap()
	_hub()
	_sw(false, true, true)
	_no_right_stick()
	_sw(true, false, false)
	print("dpad_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _sw(right: bool, taunts: bool, view: bool) -> void:
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = right
	sw["dpadTaunts"] = taunts
	sw["partnerView"] = view
	sw["targetClicks"] = false
	sw["targetActions"] = false
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()


func _layout(id: String) -> SimLayout:
	return SimLayout.new(SimInputData.preset(id))


## Build and step `n` times: every taunt's special, every view event, and every record's pack.
func _run(l: SimLayout, n: int) -> Dictionary:
	var specials: Array = []
	var views: Array = []
	var words: Array = []
	for k in range(n):
		var i: SimIntent = l.build()
		if i.taunt != 0:
			specials.append(i.taunt)
		views.append_array(l.take_view())
		words.append([SimIntent.pack(i), SimIntent.pack2(i)])
		l.consumed()
	return {"specials": specials, "views": views, "words": words}


func _data() -> void:
	SimInputData.ensure()
	var f := FileAccess.open("res://data/input/timing.json", FileAccess.READ)
	var tj = JSON.parse_string(f.get_as_text())
	for k in ["dpadTaunts", "partnerView"]:
		ok(tj["switches"].has(k) and not bool(tj["switches"][k]), "data: switches.%s is in timing.json and off" % k)
	for id in ["arena", "simple-pad"]:
		var p: Dictionary = SimInputData.presets[id]
		var seen: Dictionary = {}
		var chords: int = 0
		for key in ["tauntBindings", "viewBindings"]:
			for b in p.get(key, []):
				if b["controls"].size() == 1:
					seen[str(b["controls"][0])] = str(b["action"])
				else:
					chords += 1
					ok(str(b["controls"][0]) == "pad:back" and PAD.get(str(b["controls"][1]), "") == str(b["action"]), "data: %s's chord %s" % [id, str(b["controls"])])
		ok(seen == PAD, "data: %s: Left, Right, Down are the taunts and Up the view: %s" % [id, str(seen)])
		ok(chords == (4 if id == "arena" else 0), "data: %s has %d Back chords (a pad that strikes on the D-pad)" % [id, chords])
	for id in KEYS:
		var p2: Dictionary = SimInputData.presets[id]
		var got: Array = []
		for key in ["tauntBindings", "viewBindings"]:
			for b in p2.get(key, []):
				got.append(str(b["controls"][0]))
		ok(got == KEYS[id], "data: %s's keys: %s" % [id, str(got)])
		var used: Dictionary = {}
		var clash: Array = []
		for k in ["bindings", "strikeBindings", "targetBindings", "clickBindings", "tauntBindings", "viewBindings"]:
			for b in p2.get(k, []):
				if b.get("layer", null) != null or b["controls"].size() != 1:
					continue
				var c: String = str(b["controls"][0])
				if used.has(c):
					clash.append(c)
				used[c] = true
		ok(clash.is_empty(), "data: %s: no key does two jobs: %s" % [id, str(clash)])
	var shared: Array = []
	for c in KEYS["kb-shared-p1"]:
		if KEYS["kb-shared-p2"].has(c):
			shared.append(c)
	ok(shared.is_empty(), "data: the two shared-keyboard players have their own")
	for id in ["touch-simple", "touch-full"]:
		ok(not SimInputData.presets[id].has("tauntBindings") and not SimInputData.presets[id].has("viewBindings"), "data: %s has none (touch is parked)" % id)


## No shipped pad or key preset binds Escape, a saved binding of it is not brought back, and the screen lists no row for it.
func _no_escape() -> void:
	for right in [false, true]:
		_sw(right, false, false)
		for id in ["arena", "arena-swapped", "simple-pad", "simple-pad-swapped", "kb-solo", "kb-solo-swapped", "kb-shared-p1", "kb-shared-p2"]:
			var p: Dictionary = SimInputData.preset(id)
			var found: Array = []
			for b in p.get("bindings", []):
				if str(b["action"]) == "escape":
					found.append(b["controls"])
			ok(found.is_empty(), "escape: %s binds it nowhere (right stick %s): %s" % [id, str(right), str(found)])
			var rows: int = 0
			for r in SimInputRemap.listing(p):
				if str(r["action"]) == "escape":
					rows += 1
			ok(rows == 0, "escape: %s's Remap list has no row for it" % id)
		var saved: Dictionary = SimInputRemap.apply_overrides(SimInputData.preset("arena"), [{"controls": ["pad:r3"], "action": "escape"}])
		var back: bool = false
		for b in saved.get("bindings", []):
			back = back or str(b["action"]) == "escape"
		ok(not back, "escape: a saved binding of it is not brought back")


func _off() -> void:
	for id in ["arena", "simple-pad", "kb-solo", "kb-shared-p1", "kb-shared-p2"]:
		var p: Dictionary = SimInputData.preset(id)
		var any: bool = false
		for b in p.get("bindings", []):
			any = any or str(b["action"]).begins_with("taunt_") or str(b["action"]) == "partner_view"
		ok(not any, "off: %s carries none" % id)
	for c in PAD:
		var l: SimLayout = _layout("arena")
		var rest: Array = _run(_layout("arena"), 16)["words"]
		l.press(c)
		var r: Dictionary = _run(l, 16)
		ok(r["specials"].is_empty() and r["views"].is_empty() and r["words"] == rest, "off: %s is nothing, and the record is what it was" % c)


func _taunts() -> void:
	var n: int = 0
	for c in ["pad:dpad_left", "pad:dpad_right", "pad:dpad_down"]:
		var l: SimLayout = _layout("arena")
		ok(l.press(c), "taunt: %s is taken" % c)
		var i: SimIntent = l.build()
		ok(i.taunt == n + 1 and i.special == 0 and not i.light and not i.heavy and not i.sig and i.targetCmd == 0, "taunt: %s is taunt %d and nothing else: %d %d" % [c, n + 1, i.taunt, i.special])
		var u: SimIntent = SimIntent.unpack(SimIntent.pack(i))
		ok(u != null and u.taunt == i.taunt and u.special == 0, "taunt: it packs and comes back")
		l.consumed()
		ok(l.build().taunt == 0, "taunt: once, on the press (held, it does not repeat)")
		n += 1
	var keys: int = 0
	for id in KEYS:
		for k in range(3):
			var l2: SimLayout = _layout(id)
			l2.press(KEYS[id][k])
			if l2.build().taunt == k + 1:
				keys += 1
	ok(keys == 12, "taunt: the three keys of each keyboard preset (%d)" % keys)
	# A taunt leaves an armed stance armed (it is no attack), and a press paused away is dropped.
	var a: SimLayout = _layout("arena")
	a.set_stance_oneshot(true)
	a.press("pad:lb")
	a.build()
	a.consumed()
	a.release("pad:lb")
	a.build()
	a.consumed()
	var armed: int = a.armed_bits()
	a.press("pad:dpad_left")
	var ai: SimIntent = a.build()
	ok(armed != 0 and ai.taunt == 1 and a.armed_bits() == armed, "taunt: an armed stance stays armed: %d %d" % [armed, a.armed_bits()])
	var d: SimLayout = _layout("arena")
	d.press("pad:dpad_left")
	d.drop_edges()
	ok(_run(d, 4)["specials"].is_empty(), "taunt: a press during a pause is dropped")


func _view() -> void:
	var h: int = SimInputData.ti(["tapHold", "holdStart"], 12)
	var t: SimLayout = _layout("arena")
	var rest: Array = _run(_layout("arena"), 1)["words"][0]
	t.press("pad:dpad_up")
	var r: Dictionary = _run(t, 3)
	ok(r["views"].is_empty(), "view: nothing while it could still be either")
	t.release("pad:dpad_up")
	r = _run(t, 4)
	ok(r["views"] == ["tap"], "view: let go short of the line, a tap: %s" % str(r["views"]))
	var q: SimLayout = _layout("arena")
	q.press("pad:dpad_up")
	var seen: Array = []
	var at: int = -1
	var same: bool = true
	for k in range(h + 20):
		var i: SimIntent = q.build()
		var v: Array = q.take_view()
		if not v.is_empty() and at < 0:
			at = k + 1
		seen.append_array(v)
		same = same and [SimIntent.pack(i), SimIntent.pack2(i)] == rest
		q.consumed()
	ok(seen == ["hold"] and at == h, "view: held to the line (%d ticks), one hold, at %d: %s" % [h, at, str(seen)])
	ok(same, "view: and no tick of it is in the record")
	q.release("pad:dpad_up")
	ok(_run(q, 4)["views"].is_empty(), "view: the hold's release is nothing")
	q.press("pad:dpad_up")
	q.release("pad:dpad_up")
	ok(_run(q, 3)["views"] == ["tap"], "view: the next press is its own (the camera cancels its lock on it)")
	var d: SimLayout = _layout("arena")
	d.press("pad:dpad_up")
	d.drop_edges()
	ok(_run(d, h + 4)["views"].is_empty(), "view: a press during a pause is dropped, and no hold comes of it")
	for id in KEYS:
		var k2: SimLayout = _layout(id)
		k2.press(KEYS[id][3])
		k2.release(KEYS[id][3])
		ok(_run(k2, 3)["views"] == ["tap"], "view: %s's key taps" % id)


## A pad that strikes on the D-pad: Back held and a direction, and the strike does not fire under it.
func _mirror() -> void:
	for pair in [["pad:dpad_left", 1], ["pad:dpad_right", 2], ["pad:dpad_down", 3]]:
		var l: SimLayout = _layout("arena")
		l.set_mirror_dpad(true)
		l.press("pad:back")
		l.press(pair[0])
		var struck: bool = false
		var specials: Array = []
		for k in range(8):
			var i: SimIntent = l.build()
			struck = struck or i.rsStart or i.rsHeld
			if i.taunt != 0:
				specials.append(i.taunt)
			l.consumed()
		ok(specials == [pair[1]] and not struck and l.target_mod_used, "mirror: Back and %s is that taunt and no strike: %s" % [pair[0], str(specials)])
		var m: SimLayout = _layout("arena")
		m.set_mirror_dpad(true)
		m.press(pair[0])
		var r: Dictionary = _run(m, 8)
		ok(r["specials"].is_empty(), "mirror: without Back %s is the strike's" % pair[0])
	var v: SimLayout = _layout("arena")
	v.set_mirror_dpad(true)
	v.press("pad:back")
	v.press("pad:dpad_up")
	v.release("pad:dpad_up")
	ok(_run(v, 3)["views"] == ["tap"], "mirror: Back and up is the view")


func _swapped() -> void:
	var want: Dictionary = {"pad:west": 1, "pad:east": 2, "pad:south": 3}
	for c in want:
		var l: SimLayout = _layout("arena-swapped")
		l.press(c)
		ok(l.build().taunt == want[c], "swap: %s is that taunt" % c)
	var v: SimLayout = _layout("arena-swapped")
	v.press("pad:north")
	v.release("pad:north")
	ok(_run(v, 3)["views"] == ["tap"], "swap: north is the view")
	var d: SimLayout = _layout("arena-swapped")
	d.press("pad:dpad_left")
	var i: SimIntent = d.build()
	ok(i.light and i.taunt == 0, "swap: and the D-pad's left is the light attack")


func _remap() -> void:
	var p: Dictionary = SimInputData.preset("arena")
	var by: Dictionary = {}
	for r in SimInputRemap.listing(p):
		var a: String = str(r["action"])
		if (a.begins_with("taunt_") or a == "partner_view") and not bool(r["fixed"]):
			by[a] = r["controls"]
	ok(by.size() == 4 and by.get("taunt_1", []) == ["pad:dpad_left"] and by.get("partner_view", []) == ["pad:dpad_up"], "remap: the four are rows a player can move: %s" % str(by))
	var bad: Array = []
	for pr in SimInputRemap.check_bindings(p):
		var a2: String = str(pr.get("action", ""))
		if a2.begins_with("taunt_") or a2 == "partner_view":
			bad.append(pr)
	ok(bad.is_empty(), "remap: the layout's own checks find nothing wrong: %s" % str(bad))


func _hub() -> void:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(5, "south", true)
	hub.pad_button(5, "south", false)
	hub.intent(0)
	hub.consumed()
	hub.take_view_events()
	hub.pad_button(5, "dpad_up", true)
	hub.pad_button(5, "dpad_up", false)
	hub.intent(0)
	hub.consumed()
	var e: Array = hub.take_view_events()
	ok(e == [{"slot": 0, "kind": "tap"}], "hub: the view's tap is the slot's: %s" % str(e))
	ok(hub.take_view_events().is_empty(), "hub: taken once")
	hub.pad_button(5, "dpad_right", true)
	var i: SimIntent = hub.intent(0)
	ok(i.taunt == 2, "hub: taunt 2 is on the record: %d" % i.taunt)


func _no_right_stick() -> void:
	var l: SimLayout = _layout("arena")
	l.press("pad:dpad_left")
	var i: SimIntent = l.build()
	ok(i.taunt == 1 and SimIntent.pack2(i) == 0, "no right stick: a taunt is in the first word, so it still works")
