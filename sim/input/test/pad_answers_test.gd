extends SceneTree
## press.padAnswers: no context press of a player's is silent. LB with A with nothing to reverse or deflect is a plain A,
## and a mine is laid at any distance unless another mine's blast could catch the one laying it before it arms.
##   godot --headless --path . --script res://sim/input/test/pad_answers_test.gd
## Both seats are players on a pad. A "row" runs one match, presses, and reads what changed against the same match with
## no press.

const P1: int = 3
const P2: int = 4
const WARM: int = 150

var fails: int = 0
var rows: int = 0
var latch: bool = false      # the first seat's Latched charge
var style: String = ""       # ... and its strike style, "" for the preset's
var pile: bool = false       # a Pile-On: `gap` places the pack body the first seat faces


func _init() -> void:
	SimInputData.load_and_apply()
	_plainA()
	_deflect()
	_mines()
	_far()
	_pileMines()
	_toggleStick()
	_back()
	_unpaid()
	DirBlast.setPadForce(-1)
	SimInputData.padAnswersForce = -1
	DirInterrupt.setGrabChargeForce(-1)
	print("pad_answers_test: %d/%d passed" % [rows - fails, rows])
	quit(1 if fails > 0 else 0)


func ok(cond: bool, what: String, got = null) -> void:
	rows += 1
	if not cond:
		fails += 1
		print("FAIL ", what, "" if got == null else "  got " + str(got))


# ---------------------------------------------------------------- LB with A

func _plainA() -> void:
	for sit in [["close", 0.45], ["far", 25.0]]:
		var gap: float = sit[1]
		var quiet: Dictionary = _run(1, gap, [])
		var held: Dictionary = _run(1, gap, [["lb", 0, 60]])
		var plain: Dictionary = _diff(_run(1, gap, [["south", 8, 3]]), quiet)
		var both: Dictionary = _diff(_run(1, gap, [["lb", 0, 60], ["south", 8, 3]]), held)
		var was: Dictionary = _diff(_run(0, gap, [["lb", 0, 60], ["south", 8, 3]]), _run(0, gap, [["lb", 0, 60]]))
		ok(not plain.is_empty(), sit[0] + ": a plain A does something", plain)
		ok(was.is_empty(), sit[0] + ": switch off, LB+A with nothing to act on does nothing, as before", was)
		ok(_same(both, plain), sit[0] + ": switch on, LB+A does what A does", [both, plain])
		ok(_same(_diff(_run(0, gap, [["south", 8, 3]]), _run(0, gap, [])), plain), sit[0] + ": a plain A is the same either way", plain)
	# inside a brawl: X first, then A while the two are locked
	var x: Array = ["west", 0, 3]
	var base: Dictionary = _run(1, 0.45, [x])
	ok(base.locked_at_40, "a brawl is running when A is pressed")
	var a_in: Dictionary = _diff(_run(1, 0.45, [x, ["south", 40, 3]]), base)
	var lb_base: Dictionary = _run(1, 0.45, [x, ["lb", 30, 40]])
	var lb_in: Dictionary = _diff(_run(1, 0.45, [x, ["lb", 30, 40], ["south", 40, 3]]), lb_base)
	ok(not a_in.is_empty(), "in a brawl a plain A does something", a_in)
	ok(_same(lb_in, a_in), "in a brawl LB+A does what A does", [lb_in, a_in])


func _deflect() -> void:
	# the rival's blast is in the air: LB+A turns it aside, and is not also an A
	var shot: Array = [["p2:rb", 0, 30], ["p2:west", 8, 3]]
	for force in [0, 1]:
		var base: Dictionary = _run(force, 14.0, shot + [["lb", 4, 60]])
		var r: Dictionary = _diff(_run(force, 14.0, shot + [["lb", 4, 60], ["south", 14, 3]]), base)
		var label: String = "switch " + ("on" if force == 1 else "off")
		ok(_has(r, "context_deflect_set"), label + ": LB+A with a blast coming sets the deflect", r)
		ok(not _has(r, "taunt_start"), label + ": and is not a plain A as well", r)


# ---------------------------------------------------------------- the mine

func _mines() -> void:
	var lay: Array = [["rb", 0, 30], ["south", 8, 3]]
	var off: Dictionary = _run(0, 0.45, lay)
	ok(off.mines == 0 and not _has(_diff(off, _run(0, 0.45, [["rb", 0, 30]])), "press_refused"), "switch off: a mine beside the rival is the silent nothing it was", off.mines)
	var on: Dictionary = _run(1, 0.45, lay)
	ok(on.mines == 1 and _has(on.cues, "mine_lay"), "switch on: a mine is laid beside the rival", [on.mines, on.cues])
	ok(on.hp[8] == on.hp[37], "the one laying it is not hurt before it arms, 0.45 bh from the rival", [on.hp[8], on.hp[37]])
	print("note: the rival 0.45 bh off sets it off once armed; the one laying it goes ", on.hp[8], " to ", on.hp[on.hp.size() - 1])
	ok(_run(1, 25.0, lay).mines == 1 and _run(0, 25.0, lay).mines == 1, "from far a mine is laid either way")
	# a second mine: the first's blast reaches 225, mines may be 150 apart
	var two: Array = lay + [["rb", 60, 30], ["south", 68, 3]]
	var near: Dictionary = _run(1, 25.0, two, 190.0)
	ok(near.mines == 1 and _has(near.cues, "press_refused:close"), "190 from his mine: knock and Too close, no second mine", [near.mines, near.cues])
	ok(absf(near.ki - _run(1, 25.0, lay + [["rb", 60, 30]], 190.0).ki) < 0.01, "and no ki is spent on it", near.ki)
	var clear: Dictionary = _run(1, 25.0, two, 300.0)
	ok(clear.mines == 2, "300 from his mine: a second mine is laid", [clear.mines, clear.cues])
	var old: Dictionary = _run(0, 25.0, two, 190.0)
	ok(old.mines == 2, "switch off: 190 apart lays both, as before", old.mines)
	# closer than 2 body heights of a mine the core has always refused it, and nothing read its word
	var tight: Dictionary = _run(1, 25.0, two, 60.0)
	ok(tight.mines == 1 and _has(tight.cues, "press_refused:close") and not _has(tight.cues, "mine_refused"), "60 from his mine: knock and Too close too", [tight.mines, tight.cues])
	var mute: Dictionary = _run(0, 25.0, two, 60.0)
	ok(mute.mines == 1 and _has(mute.cues, "mine_refused") and not _has(mute.cues, "press_refused"), "switch off: 60 apart is the silent mine_refused", [mute.mines, mute.cues])
	# locked with the rival
	var brawl: Array = [["west", 0, 3], ["rb", 30, 30], ["south", 40, 3]]
	var locked: Dictionary = _run(1, 0.45, brawl)
	ok(locked.locked_at_40 and locked.mines == 0 and _has(locked.cues, "press_refused:close"), "in a brawl: no mine, and the press says why", [locked.locked_at_40, locked.mines])


# ---------------------------------------------------------------- from far

func _far() -> void:
	const GAP: float = 25.0
	DirInterrupt.setGrabChargeForce(1)
	# taps, and X and Y held: as before
	for c in [["X tap", ["west", 0, 3]], ["Y tap", ["north", 0, 3]], ["B tap", ["east", 0, 3]], ["X held", ["west", 0, 60]], ["Y held", ["north", 0, 60]]]:
		var off: Dictionary = _run(0, GAP, [c[1]], 0.0, 200)
		var on: Dictionary = _run(1, GAP, [c[1]], 0.0, 200)
		ok(_same(off.cues, on.cues) and off.hurt == on.hurt, "far " + c[0] + ": the same with the switch on", [off.cues, on.cues])
	ok(_has(_run(1, GAP, [["east", 0, 3]]).cues, "taunt_start"), "far B tap: still the taunt")
	# B held
	var was: Dictionary = _run(0, GAP, [["east", 0, 40]], 0.0, 200)
	ok(_has(was.cues, "taunt_start") and was.hurt == 0.0, "switch off: a held B from far only taunts", [was.cues, was.hurt])
	for hold in [40, 120]:
		var b: Dictionary = _run(1, GAP, [["east", 0, hold]], 0.0, 260)
		ok(_has(b.cues, "charge_plant") and b.hurt > 0.0, "far B held %d: he charges where he stands, then flies in and lands" % hold, [b.cues, b.hurt])
	# the right stick
	var wflick: Dictionary = _run(0, GAP, [["rs", 0, 4]], 0.0, 200)
	ok(_has(wflick.cues, "taunt_start") and _has(wflick.cues, "stick_refused:late"), "switch off: a far flick taunts and says late", wflick.cues)
	for hold in [4, 40, 120]:
		var r: Dictionary = _run(1, GAP, [["rs", 0, hold]], 0.0, 260)
		var name: String = "far stick %d ticks" % hold
		ok(not _has(r.cues, "taunt_start"), name + ": no taunt", r.cues)
		ok(not _has(r.cues, "stick_refused:late"), name + ": no late", r.cues)
		ok(r.hurt > 0.0, name + ": it flies in and lands", [r.cues, r.hurt])
		ok(_has(r.cues, "charge_plant") == (hold > 20), name + ": plants only when held", r.cues)
	# what it lands for: as much as from the middle band (lost on the way, it would land as a tap)
	for c in [["B", ["east", 0, 40]], ["stick", ["rs", 0, 40]]]:
		var mid: float = _run(1, 8.0, [c[1]], 0.0, 260).hurt
		var far: float = _run(1, GAP, [c[1]], 0.0, 260).hurt
		ok(mid > 0.0 and absf(far - mid) < 0.15 * mid, "a held " + c[0] + " lands for the same from far as from the middle band", [far, mid])
	# after his own tap's taunt
	var mix: Dictionary = _run(1, GAP, [["west", 0, 3], ["rs", 10, 4]], 0.0, 200)
	ok(not _has(mix.cues, "stick_refused:late") and mix.hurt > 0.0, "a flick while his tap's taunt plays: it flies in", [mix.cues, mix.hurt])
	# the grab-and-charges switch off: nothing charges in place, both fly in as X and Y do
	DirInterrupt.setGrabChargeForce(0)
	for c in [["B", ["east", 0, 60]], ["stick", ["rs", 0, 60]], ["flick", ["rs", 0, 4]]]:
		var r: Dictionary = _run(1, GAP, [c[1]], 0.0, 260)
		ok(r.hurt > 0.0 and not _has(r.cues, "stick_refused:late") and not _has(r.cues, "charge_plant"), "grab-and-charges off, far " + c[0] + " held: it flies in and lands", [r.cues, r.hurt])
	DirInterrupt.setGrabChargeForce(1)
	# accessibility: one press does it
	latch = true
	var lx: Dictionary = _run(1, GAP, [["west", 0, 3]], 0.0, 200)
	ok(_has(lx.cues, "taunt_start") and lx.hurt == 0.0, "Latched charge: X from far is still the taunt", lx.cues)
	var ly: Dictionary = _run(1, GAP, [["north", 0, 3]], 0.0, 200)
	ok(ly.hurt > 0.0, "Latched charge: one Y press from far flies in and lands", [ly.cues, ly.hurt])
	var lb: Dictionary = _run(1, GAP, [["east", 0, 3]], 0.0, 260)
	ok(_has(lb.cues, "charge_plant") and lb.hurt > 0.0, "Latched charge: one B press from far charges, flies in and lands", [lb.cues, lb.hurt])
	latch = false
	style = "toggle"
	var ts: Dictionary = _run(1, GAP, [["rs", 0, 20]], 0.0, 260)
	ok(_has(ts.cues, "charge_plant") and _has(ts.cues, "brawl_start") and not _has(ts.cues, "taunt_start") and not _has(ts.cues, "stick_refused:late"), "toggled stick: a kept push from far charges and flies in", ts.cues)
	var tt: Dictionary = _run(1, GAP, [["rs", 0, 20], ["rs", 180, 4]], 0.0, 260)
	ok(tt.hurt > 0.0, "toggled stick: and the next push throws it, as up close", [tt.cues, tt.hurt])
	style = ""


# ---------------------------------------------------------------- Pile-On: the mine up close, as in a fight

func _pileMines() -> void:
	pile = true
	var lay: Array = [["rb", 0, 30], ["south", 8, 3]]
	var off: Dictionary = _run(0, 0.45, lay)
	var on: Dictionary = _run(1, 0.45, lay)
	ok(off.mines == 0, "Pile-On, switch off: no mine beside a body", [off.mines, off.cues])
	ok(on.mines == 1 and _has(on.cues, "mine_lay"), "Pile-On, switch on: the mine is laid beside a body", [on.mines, on.cues])
	var again: Dictionary = _run(1, 25.0, [["rb", 0, 40], ["south", 8, 3], ["south", 24, 3]])   # at once: the pack sets mines off
	ok(again.mines == 1 and _has(again.cues, "press_refused:close") and not _has(again.cues, "mine_refused"), "Pile-On: a second mine on the same spot says Too close", [again.mines, again.cues])
	pile = false


# ---------------------------------------------------------------- the push-twice stick

func _toggleStick() -> void:
	DirInterrupt.setGrabChargeForce(1)
	var flick: Array = [["rs", 0, 4]]
	var hold: float = _run(1, 0.45, flick, 0.0, 50).hurt
	style = "toggle"
	var was: Dictionary = _run(0, 0.45, flick, 0.0, 50)
	ok(was.hurt == 0.0, "toggled stick, switch off: one quick push only starts a charge", [was.hurt, was.cues])
	var on: Dictionary = _run(1, 0.45, flick, 0.0, 50)
	ok(hold > 0.0 and absf(on.hurt - hold) < 0.01, "toggled stick: a quick push and back is the plain strike", [on.hurt, hold, on.cues])
	var kept: Dictionary = _run(1, 0.45, [["rs", 0, 20]], 0.0, 40)
	ok(kept.hurt == 0.0, "toggled stick: a push kept out past the flick's time stays charged", [kept.hurt, kept.cues])
	var thrown: Dictionary = _run(1, 0.45, [["rs", 0, 20], ["rs", 30, 4]], 0.0, 100)
	ok(thrown.hurt > hold, "toggled stick: and the next push throws the charged strike", [thrown.hurt, hold, thrown.cues])
	var two: Dictionary = _run(1, 0.45, [["rs", 0, 4], ["rs", 30, 4]], 0.0, 100)
	ok(two.hurt > hold, "toggled stick: two quick pushes are two strikes", [two.hurt, hold, two.cues])
	var far: Dictionary = _run(1, 25.0, flick, 0.0, 200)
	ok(far.hurt > 0.0 and not _has(far.cues, "charge_plant"), "toggled stick, from far: a quick push flies in and strikes", [far.hurt, far.cues])
	# the quick blast on the stick, the same
	var beam: Array = [["rb", 0, 60], ["rs", 8, 4]]
	style = ""
	var held: Dictionary = _diff(_run(1, 14.0, beam, 0.0, 60), _run(1, 14.0, [["rb", 0, 60]], 0.0, 60))
	style = "toggle"
	var tog: Dictionary = _diff(_run(1, 14.0, beam, 0.0, 60), _run(1, 14.0, [["rb", 0, 60]], 0.0, 60))
	ok(not held.is_empty() and _same(tog, held), "toggled stick: a quick push with RB is the same quick blast", [tog, held])
	style = ""


# ---------------------------------------------------------------- Back: the button page

func _back() -> void:
	SimInputData.padAnswersForce = 1
	var hub := SimInputHub.new()
	hub.pad_button(P1, "dpad_up", true)
	hub.pad_button(P1, "dpad_up", false)
	ok(_page(hub, P1, [["back", true], ["back", false]]) == 1, "Back on its own asks for the button page, once, on its release")
	SimInputData.padAnswersForce = 0
	ok(_page(hub, P1, [["back", true], ["back", false]]) == 0, "switch off: Back asks for nothing, as before")
	SimInputData.padAnswersForce = 1
	ok(_page(hub, P1, [["back", true], ["dpad_left", true], ["dpad_left", false], ["back", false]]) == 0, "Back with a direction is that chord's, not the page's")
	ok(_page(hub, P1, [["back", true], ["rb", true], ["rb", false], ["back", false]]) == 0, "Back then RB is the report, not the page")
	ok(_page(hub, P1, [["rb", true], ["back", true], ["back", false], ["rb", false]]) == 0, "RB then Back is the report too")
	ok(_page(hub, P1, [["back", true], ["back", false]]) == 1, "and the next Back on its own asks again")
	hub.set_humans(true, false)
	ok(_page(hub, P2, [["back", true], ["back", false]]) == 0, "the Back that brings player two in only joins")
	hub.pad_button(P2, "dpad_up", true)
	hub.pad_button(P2, "dpad_up", false)
	ok(_page(hub, P2, [["back", true], ["back", false]]) == 1, "player two's Back asks once their pad plays")
	# the host's line, a menu open: it must be harmless with or without UI's call
	var main = load("res://render/core/main.gd").new()
	main.ui_hud = UiHud.new()
	main.ui_hud._pm_open = true
	main.host = SimHost.new()
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = P1
		e.button_index = JOY_BUTTON_BACK
		e.pressed = down
		main._pad_event(e)
	main.ui_hud.free()
	main.free()


## How many of these presses asked for the page.
func _page(hub, dev: int, presses: Array) -> int:
	var n: int = 0
	for p in presses:
		if hub.page_press(dev, p[0], p[1]):
			n += 1
	return n


# ---------------------------------------------------------------- the harness

## One match: the two set `gap` body heights apart at tick WARM, then the presses of `keys` ([name, at, for], "p2:" for the
## second pad) for 100 ticks. shift: at rel 50 the first fighter is put that many units on (between two mines).
var ki_at: float = -1.0   # >= 0: the first fighter's energy from the chord's start, and the reversal in its wait


# ---------------------------------------------------------------- LB with A, unpaid

## LB+A that does nothing says why, and is never a grab (the EP, 2026-12-27; control-rules.md section 2).
func _unpaid() -> void:
	var keys: Array = [["p2:rb", 0, 30], ["p2:west", 8, 3], ["lb", 4, 60], ["south", 14, 3]]
	# a shot coming: the deflect's own 10 energy is all it asks, whatever the reversal would
	ki_at = 0.0
	var r: Dictionary = _run(1, 14.0, keys)
	ok(_has(r.cues, "press_refused:no_energy") and not _has(r.cues, "context_deflect_set") and not _has(r.cues, "taunt_start"), "a blast coming and no energy: LB+A says No energy, and nothing else", r.cues)
	ki_at = 15.0
	r = _run(1, 14.0, keys)
	ki_at = -1.0
	ok(_has(r.cues, "context_deflect_set") and not _has(r.cues, "press_refused:no_energy") and not _has(r.cues, "press_refused:cooling"), "a blast coming, 15 energy, the reversal in its wait: the deflect goes", r.cues)
	# [the word, energy, ticks of the reversal's wait, a shot coming with no block just made]
	for c in [["no_energy", 0.0, 0, false], ["cooling", 100.0, 600, false], ["locked", 100.0, 0, true]]:
		DirBlast.setPadForce(1)
		var S := SimCore.createSim()
		SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"v2": [true, true], "intro": false, "horde": false, "world": "arena"})
		for _k in range(5):
			SimCore.step(S, [null, null])
		var a = S.fighters[0]
		var b = S.fighters[1]
		b.x = SimWrap.wrap(a.x + DirBands.BH * 0.45)
		b.y = a.y
		var ex = DirExchange.newEx(b, a, "heavy")
		ex.tpl = DirBrawl.TPL
		S.dirS.ex = ex
		a.state = "locked"
		b.state = "locked"
		DirInterrupt.si(a, DirInterrupt.BLOCKED, S.tick - (1000 if c[3] else 0))
		DirInterrupt.si(a, DirInterrupt.REV_READY, S.tick + int(c[2]))
		if c[3]:
			var sh := SimState.Shot.new()
			sh.owner = 1
			sh.mode = SimShots.SEEK
			sh.tgt = 0
			sh.left = 60
			S.shots.append(sh)
		a.ki = float(c[1])
		a.input = SimIntent.new()
		a.input.context = true
		a.input.guard = true
		S.out.fx.clear()
		DirInterrupt.tick(S)
		var said: Array = []
		for e in S.out.fx:
			if String(e.type) == "cue" and int(e.actor) == 0 and String(e.kind) == "press_refused":
				said.append(String(e.source))
		ok(said == [c[0]] and not DirInterrupt.bareNow(S, a), "LB+A in a brawl, " + String(c[0]) + ": it says why and is no grab", said)
		SimCore.dispose(S)


func _run(force: int, gap: float, keys: Array, shift: float = 0.0, dur: int = 100) -> Dictionary:
	DirBlast.setPadForce(force)
	SimInputData.padAnswersForce = force
	var hub := SimInputHub.new()
	hub.set_latch_charge(latch, 0)
	if style != "":
		hub.set_strike_style(style, 0)
	var S := SimCore.createSim()
	var su: Dictionary = hub.setup()
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3} if pile else {"horde": false, "intro": false, "world": "arena"}, true)
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var cues: Dictionary = {}
	var locked: bool = false
	var most: int = 0
	var hp: Array = []   # the first fighter's, tick by tick from the chord's start
	var at: int = WARM + 2
	var theirs: Array = []   # the rival's health, tick by tick
	for t in range(at + dur):
		if t == 2 or t == 4:
			hub.pad_button(P1, "dpad_up", t == 2)
			hub.pad_button(P2, "dpad_up", t == 2)
		var a = S.fighters[0]
		var b = S.fighters[1]
		if t == WARM:
			if pile:
				b = SimRoster.opp(S, a)
			b.x = SimWrap.wrap(a.x + DirBands.BH * gap)
			b.y = a.y
			b.vx = 0.0
			b.vy = 0.0
		var rel: int = t - at
		if ki_at >= 0.0 and rel >= 0:
			a.ki = ki_at
			if rel == 0:
				DirInterrupt.si(a, DirInterrupt.REV_READY, S.tick + 600)
		if rel == 50 and shift != 0.0:
			a.x = SimWrap.wrap(a.x - shift)
		if rel >= 0:
			for e in keys:
				if rel == int(e[1]):
					_key(hub, String(e[0]), true)
				if rel == int(e[1]) + int(e[2]):
					_key(hub, String(e[0]), false)
		hub.set_humans(true, true)
		var inputs: Array = [null, null]
		for k in range(2):
			hub.set_struggle(k, SimDir.inStruggle(S, S.fighters[k]), DirBeam.pushModeOf(S, S.fighters[k]) == "stick")
			hub.set_sent(k, S.fighters[k].state == "launched")
			inputs[k] = hub.intent(k)
		if rel == 40:
			var ex = S.dirS.ex
			locked = ex != null and (ex.A == a or ex.D == a)
		if SimCore.step(S, inputs):
			hub.consumed()
		if rel >= 0:
			var live: int = 0
			for sh in S.shots:
				if not sh.dead and sh.owner == 0 and sh.mode == SimShots.MINE:
					live += 1
			most = maxi(most, live)
			hp.append(a.hp)
			theirs.append(b.hp)
			for ev in S.out.fx:
				var actor = ev.get("actor")
				if actor == null or int(actor) != 0 or str(ev.type) != "cue":
					continue
				var key: String = str(ev.get("kind"))
				if key == "press_refused" or key == "stick_refused":
					key += ":" + str(ev.get("source"))
				cues[key] = int(cues.get(key, 0)) + 1
	var res: Dictionary = {"cues": cues, "mines": most, "hp": hp, "hurt": theirs[0] - theirs[theirs.size() - 1], "ki": S.fighters[0].ki, "locked_at_40": locked}
	SimCore.dispose(S)
	return res


func _key(hub, name: String, down: bool) -> void:
	var id: int = P1
	if name.begins_with("p2:"):
		id = P2
		name = name.substr(3)
	if name == "lt" or name == "rt":
		hub.pad_trigger(id, name, 1.0 if down else 0.0)
	elif name == "rs":
		hub.pad_stick_right(id, 1.0 if down else 0.0, 0.0)   # toward the rival, who is set to the right
	else:
		hub.pad_button(id, name, down)


## The cues a run has more of than its baseline.
func _diff(r: Dictionary, base: Dictionary) -> Dictionary:
	var rc: Dictionary = r.get("cues", r)
	var bc: Dictionary = base.get("cues", base)
	var out: Dictionary = {}
	for k in rc.keys():
		var d: int = int(rc[k]) - int(bc.get(k, 0))
		if d > 0:
			out[k] = d
	return out


func _has(cues: Dictionary, key: String) -> bool:
	return int(cues.get(key, 0)) > 0


func _same(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for k in a.keys():
		if not b.has(k):
			return false
	return true
