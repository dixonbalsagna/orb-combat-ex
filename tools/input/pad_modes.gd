extends SceneTree
## Presses every button and chord on a scripted pad in every fight mode, close and far, and says what each did, in words
## (tools/pad-modes.json holds the presses and what each is declared to do). One match is warmed up per group, saved at the
## moment of the press (net/snapshot.gd, the rollback's), and every press is played from it. tools/pad-modes-check.mjs runs
## the groups and judges; this only presses and reports. Grew from Controls' probe (docs/controls/pending/pad-probe).
##   godot --headless --script res://tools/input/pad_modes.gd -- --groups=one_on_one:near,... --out=<file.json>
## The control (pad-modes.json "control"): in its group one press is played again with its button never reaching the
## pad, and reported as "_control".

const P1: int = 3
const P2: int = 4
const DATA: String = "res://tools/pad-modes.json"
const HOST: String = "res://render/core/main.gd"

var _hits: int = 0
var _spec: Dictionary = {}
var _swallow: String = ""
var _answers: Array = []   # the cues the host tells the hub a press was answered by, read from the host


func _init() -> void:
	SimInputData.load_and_apply()
	_spec = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var groups: PackedStringArray = []
	var out: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--groups="):
			groups = a.substr(9).split(",", false)
		elif a.begins_with("--out="):
			out = a.substr(6)
	if groups.is_empty() or out == "":
		push_error("pad_modes: needs --groups=<mode:near|far,...> and --out=<file>")
		quit(2)
		return
	_answers = _host_answers()
	if _answers.is_empty():
		push_error("pad_modes: cannot read in %s which cues it answers a press with (note_press_answered)" % HOST)
		quit(3)
		return
	var result: Dictionary = {}
	for g in groups:
		var got: Dictionary = _group(g.get_slice(":", 0), g.get_slice(":", 1))
		if got.is_empty():
			push_error("pad_modes: %s never reached its moment to press" % g)
			quit(3)
			return
		result[g] = got
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result))
	f.close()
	quit(0)


## The host's own rule, not a copy of it: the quoted names in the condition above each note_press_answered call.
func _host_answers() -> Array:
	var names: Array = []
	var lines: PackedStringArray = FileAccess.get_file_as_string(HOST).split("\n")
	var quoted := RegEx.create_from_string('"([a-z_]+)"')
	for i in range(1, lines.size()):
		if lines[i].contains(".note_press_answered("):
			for m in quoted.search_all(lines[i - 1]):
				names.append(m.get_string(1))
	return names


func _hub(two: bool) -> SimInputHub:
	var hub := SimInputHub.new()
	for dev in ([P1, P2] if two else [P1]):   # each pad's first press takes the next free seat
		hub.pad_button(dev, "dpad_up", true)
		hub.pad_button(dev, "dpad_up", false)
	hub.set_humans(true, two)
	hub.intent(0)
	if two:
		hub.intent(1)
	hub.consumed()
	hub.take_view_events()
	hub.take_refusals()
	return hub


func _inputs(hub: SimInputHub, S: SimState) -> Array:
	var inputs: Array = [null, null]
	for k in range(2):
		if S.fighters[k].ai == null:
			hub.set_struggle(k, SimDir.inStruggle(S, S.fighters[k]), DirBeam.pushModeOf(S, S.fighters[k]) == "stick")
			hub.set_sent(k, S.fighters[k].state == "launched")
			inputs[k] = hub.intent(k)
	return inputs


## Warm a match up to the moment of the press and place or wait for the other body, then play every row from there.
func _group(mode: String, sit: String) -> Dictionary:
	var t0: int = Time.get_ticks_msec()
	var pile: bool = mode.begins_with("pile_on")
	var two: bool = mode != "pile_on"   # a pad in each of two seats
	var seat: int = 1 if mode == "two_players" or mode == "pile_on_p2" else 0
	var hub := _hub(two)
	var S := SimCore.createSim()
	var su: Dictionary = hub.setup()
	su.merge({"horde": pile, "intro": false, "world": "arena"}, true)
	if pile:
		su.erase("world")
		su.merge({"planet": int(_spec.pile.planet), "touch": int(_spec.pile.touch), "planetGen": 3}, true)
	SimCore.newMatch(S, int(_spec.seed), {"p1": false, "p2": not two}, su)
	# warm the match up, then put the two the wanted distance apart, by hand (waiting never leaves a Pile-On's player
	# far, and never brings a partner close): one on one moves the other fighter beside the presser; Pile-On moves the
	# presser beside the body he is on, or lifts him straight up out of the crowd
	for t in range(int(_spec.warm)):
		_step(hub, S)
	var a = S.fighters[seat]
	a.vx = 0.0
	a.vy = 0.0
	if not pile:
		var b = S.fighters[1 - seat]
		b.x = SimWrap.wrap(a.x + DirBands.BH * float(_spec.oneOnOne[sit]))
		b.y = a.y
		b.vx = 0.0
		b.vy = 0.0
	else:
		var o = SimRoster.opp(S, a)
		if o == null:
			SimCore.dispose(S)
			return {}
		if sit == "near":   # both on ground the finder gives, the same for either seat
			var at: Dictionary = load("res://sim/world/tools/find_ground.gd").run(S, o.x, 1.0)
			print("pad_modes: ", mode, " stage ", at)
			if at.ok:
				o.x = SimWrap.wrap(at.x + DirBands.BH * float(_spec.pile.near))
				o.y = WorldTerrain.groundY(S, o.x)
		a.x = SimWrap.wrap(o.x - (DirBands.BH * float(_spec.pile.near) if sit == "near" else 0.0))
		a.y = WorldTerrain.groundY(S, a.x) if sit == "near" else o.y + DirBands.BH * float(_spec.pile.far)
	for i in range(int(_spec.settle)):
		_step(hub, S)
	var warmed: int = Time.get_ticks_msec() - t0
	var me = S.fighters[seat]
	var opp = SimRoster.opp(S, me)
	var gap: float = DirBands.dist(me, opp) / DirBands.BH if opp != null else -1.0
	var snap = NetSnapshot.take(S)
	var idle: Dictionary = _run(S, snap, two, seat, [], int(_spec.after))
	var words: Dictionary = {}
	for row in _spec.rows:
		_hits = 0
		var got: Dictionary = _run(S, snap, two, seat, row["keys"], int(row.get("after", _spec.after)))
		var w: Array = []
		var under: Dictionary = words.get(String(row.get("over", "")), {})
		for k in got.keys():
			if not idle.has(k) and not under.has(k) and (k != "moved" or row.get("moves", false)):
				w.append(k)
		w.sort()
		words[row["press"]] = got
		row["_got"] = w
	var res: Dictionary = {}
	for row in _spec.rows:
		res[row["press"]] = row["_got"]
	if String(_spec.control.group) == "%s:%s" % [mode, sit]:
		for row in _spec.rows:
			if row["press"] != _spec.control.press:
				continue
			_swallow = String(_spec.control.swallow)
			var got: Dictionary = _run(S, snap, two, seat, row["keys"], int(row.get("after", _spec.after)))
			_swallow = ""
			var w: Array = []
			for k in got.keys():
				if not idle.has(k) and k != "moved":
					w.append(k)
			w.sort()
			res["_control"] = w
	SimCore.dispose(S)
	print("pad_modes: %s:%s gap %.1f bh, warm %d ms, presses %d ms" % [mode, sit, gap, warmed, Time.get_ticks_msec() - t0 - warmed])
	return res


## One press from the saved moment: the set of words for everything the presser then did.
func _run(S: SimState, snap, two: bool, seat: int, keys: Array, after: int) -> Dictionary:
	NetSnapshot.restore(S, snap)
	var hub := _hub(two)
	var dev: int = P2 if seat == 1 else P1
	var last: int = 0
	for k in keys:
		last = maxi(last, int(k[1]) + int(k[2]))
	var words: Dictionary = {}
	var me = S.fighters[seat]
	var dodged: int = me.act.dodgeTick
	var x0: float = me.x
	var moved: float = 0.0
	for t in range(last + after):
		for k in keys:
			if t == int(k[1]):
				_key(hub, dev, String(k[0]), true)
			if t == int(k[1]) + int(k[2]):
				_key(hub, dev, String(k[0]), false)
		for w in _step(hub, S, seat):
			words[w] = true
		me = S.fighters[seat]
		if me.act.guardSince >= 0:
			words["guard"] = true
		if me.act.dodgeTick != dodged:
			words["dodge"] = true
		if me.act.mode == 1:
			words["energy"] = true
		if String(me.state) == "charging":
			words["power"] = true
		moved += absf(SimWrap.sdx(x0, me.x))
		x0 = me.x
		for r in hub.take_refusals():
			if int(r["slot"]) == seat:
				words["refused:%s" % str(r["code"])] = true
		for v in hub.take_view_events():
			if int(v["slot"]) == seat:
				words["partner_view"] = true
	if moved > float(_spec.movedOver):
		words["moved"] = true
	return words


## One tick, the host's way: intents, the step, and the director's answer told back to the hub (render/core/main.gd), so a
## press it answered is not also called unanswered. The words of the seat's events.
func _step(hub: SimInputHub, S: SimState, seat: int = -1) -> Array:
	if SimCore.step(S, _inputs(hub, S)):
		hub.consumed()
	var words: Array = []
	for ev in S.out.fx:
		var actor = ev.get("actor")
		var name: String = str(ev.get("kind")) if str(ev.type) == "cue" else str(ev.type)
		if actor != null and _answered(name, ev):
			hub.note_press_answered(int(actor))
		var w: String = _word(ev, seat, S)
		if w != "":
			words.append(w)
	S.out.fx.clear()
	return words


## Whether this cue is one the host takes as a press's answer. A Pile-On cue counts only as SimHaptics.horde_answers
## says: a blow's later news (it landed, it was let go) is not an answer to the press that is waiting.
func _answered(name: String, ev) -> bool:
	if not name in _answers:
		return false
	if name != "horde_charge" and name != "horde_blow":
		return true
	return SimHaptics.horde_answers(name, str(ev.get("text")), str(ev.get("source")))


## One event of the seat's fighter in a player's words. What a press asks for is read, not whether it lands: a crowd
## decides that, and it is not a difference between modes. Nor is flying in first: it says where the other stood.
func _word(ev, seat: int, S: SimState) -> String:
	var actor = ev.get("actor")
	if actor == null or int(actor) != seat:
		return ""
	var type: String = str(ev.type)
	var kind: String = str(ev.get("kind"))
	var text: String = str(ev.get("text"))
	var weights: Dictionary = {"light": "quick", "medium": "medium", "heavy": "big"}
	if type == "shot_fire":
		return kind if kind == "bolt" or kind == "mine" else "shot"
	if type.begins_with("taunt") or kind.begins_with("taunt"):
		return "taunt"
	if type.begins_with("zip_refused") or kind == "zip_refused":
		return "refused:%s" % str(ev.get("source") if ev.get("source") != null else "")
	if type != "cue":
		return ""
	if kind == "horde_charge" and (text == "shrug" or text == "spoiled"):
		_hits += 1
		if text == "spoiled":
			return "spoiled by %d hits" % _hits
	match kind:
		"blow":
			return str(weights.get(text, ""))
		"horde_blow":
			if text == "air":
				return "swing"
			return str({1: "quick", 2: "medium", 3: "big"}.get(int(S.fighters[seat].hd.w), "")) if text == "start" else ""
		"horde_charge":
			return "charge" if text == "release" and str(ev.get("source")) != "0" else ""
		"grapple_catch":
			return "catch"
		"windup":
			return "charge" if text == "charge" else ""
		"charge_full", "charge_stage", "stick_stage":
			return "charge"
		"burst":
			return "flurry" if text == "start" else ("burst" if text == "" or text == "<null>" else "")
		"driver_charge":
			return "driver"
		"beam_aim":
			return "beam"
		"press_refused", "stick_refused":
			var why: String = str(ev.get("source") if ev.get("source") != null else "")
			return "" if why == "taken" else "refused:%s" % why   # "taken": a hold broken by a blow, not a press refused
		"press_ack":
			return "refused:%s" % str(ev.get("source") if ev.get("source") != null else "") if text == "refused" else ""
	return ""


func _key(hub: SimInputHub, dev: int, name: String, down: bool) -> void:
	if name == _swallow:
		return
	if name == "lt" or name == "rt":
		hub.pad_trigger(dev, name, 1.0 if down else 0.0)
	elif name == "rs":
		hub.pad_stick_right(dev, 1.0 if down else 0.0, 0.0)
	elif name == "ls":
		hub.pad_stick(dev, -1.0 if down else 0.0, 0.0)   # away from whoever stands beside him
	else:
		hub.pad_button(dev, name, down)
