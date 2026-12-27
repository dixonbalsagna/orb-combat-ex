extends SceneTree
## Headless checks for the agency pass's input side (docs/controls/agency-input.md): the intent's three new fields (the
## attack levels and the Escape edge) and their packing, the Escape control on every layout (R3, a key, a swipe up on Guard),
## and lightHeld and heavyHeld on pads, keyboards and touch. From the repo root:
##   godot --headless --path . --script res://sim/input/test/agency_input_test.gd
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
	SimInputData.pin_switches_off()   # the data ships the page's switches on; this check is of the behaviour with them off
	SimInputData.clear_overrides()
	_pack()
	_escape_controls()
	_levels()
	_touch(2.75)
	_waited()
	print("agency_input_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _mk(id: String) -> SimLayout:
	return SimLayout.new(SimInputData.preset(id))


func _run(l: SimLayout, n: int) -> SimIntent:
	var i: SimIntent = null
	for k in range(n):
		i = l.build()
		l.consumed()
	return i


func _pack() -> void:
	ok(SimIntent.BITS == 54 and SimIntent.VERSION == 5, "pack: the record is 54 bits, intent version 5 (no escape; taunt as special 4 to 6)")
	for f in ["lightHeld", "heavyHeld"]:
		var i := SimIntent.new()
		i.set(f, true)
		var u: SimIntent = SimIntent.unpack(SimIntent.pack(i))
		ok(u != null and u.get(f) == true, "pack: %s round-trips" % f)
		var others: bool = false
		for g in ["lightHeld", "heavyHeld", "light", "heavy", "guard"]:
			if g != f and u.get(g):
				others = true
		ok(not others, "pack: %s sets no other field" % f)
	var all := SimIntent.new()
	all.lightHeld = true
	all.heavyHeld = true
	all.mx = 1.0
	all.mode = 1
	var ua: SimIntent = SimIntent.canon(all)
	ok(ua.lightHeld and ua.heavyHeld and ua.mx == 1.0 and ua.mode == 1, "pack: canon keeps the new fields with the old")
	# An older packed intent (bits 0 to 39) is still valid and has the new fields off.
	var old := SimIntent.new()
	old.light = true
	old.guard = true
	var packed: int = SimIntent.pack(old)
	ok(packed < (1 << 40), "pack: an intent without the new fields uses no new bit, so older replays unpack as they were")
	var uo: SimIntent = SimIntent.unpack(packed)
	ok(uo != null and not uo.lightHeld and not uo.heavyHeld and uo.light and uo.guard, "pack: an old packed intent unpacks with the new fields off")
	ok(SimIntent.unpack(1 << 54) == null and SimIntent.unpack(-1) == null, "pack: bits above 53 and a negative are refused")
	# waited: bits 43 to 46, 0 to 15, clamped; an older packed intent has it 0.
	for w in range(16):
		var iw := SimIntent.new()
		iw.waited = w
		var uw: SimIntent = SimIntent.unpack(SimIntent.pack(iw))
		ok(uw != null and uw.waited == w and not uw.light, "pack: waited %d round-trips alone" % w)
	var big := SimIntent.new()
	big.waited = 40
	ok(SimIntent.unpack(SimIntent.pack(big)).waited == 15, "pack: waited clamps to 15")
	ok(SimIntent.unpack(SimIntent.pack(old)).waited == 0, "pack: an intent without waited unpacks with 0")
	var wa := SimIntent.new()
	wa.waited = 6
	var wb := SimIntent.new()
	SimIntent.applyIntent(wb, wa)
	ok(wb.waited == 6, "pack: applyIntent copies waited")
	SimIntent.clearIntent(wb)
	ok(wb.waited == 0, "pack: clearIntent clears waited")
	# bit 42 is the finger's own let-go (the skid's get-up): one bit, and nothing else.
	var was: SimIntent = SimIntent.unpack(SimIntent.pack(old) | (1 << 42))
	ok(was != null and was.brakeLetGo and SimIntent.pack(was) == (SimIntent.pack(old) | (1 << 42)), "pack: bit 42 is brakeLetGo, and it travels")
	var lc := SimIntent.new()
	SimIntent.applyIntent(lc, was)
	ok(lc.brakeLetGo, "pack: applyIntent copies brakeLetGo")
	SimIntent.clearIntent(lc)
	ok(not lc.brakeLetGo and not old.brakeLetGo, "pack: clearIntent clears brakeLetGo")
	# bit 53 is the finger on the brake control, whatever else is held (the skid's dig).
	var held := SimIntent.new()
	held.brakeHeld = true
	var back: SimIntent = SimIntent.unpack(SimIntent.pack(held))
	var copy := SimIntent.new()
	SimIntent.applyIntent(copy, held)
	ok(back != null and back.brakeHeld and copy.brakeHeld and SimIntent.pack(held) == (SimIntent.pack(SimIntent.new()) | (1 << 53)), "pack: bit 53 is brakeHeld, and it travels")
	SimIntent.clearIntent(copy)
	ok(not copy.brakeHeld, "pack: clearIntent clears brakeHeld")
	# taunt: the field travels as special 4 to 6, and a reader of special never sees it.
	for n in range(1, 4):
		var it := SimIntent.new()
		it.taunt = n
		var w: int = SimIntent.pack(it)
		var ut: SimIntent = SimIntent.unpack(w)
		ok(((w >> 20) & 7) == 3 + n and ut != null and ut.taunt == n and ut.special == 0, "pack: taunt %d is special %d on the record and taunt %d off it" % [n, 3 + n, n])
	var both := SimIntent.new()
	both.special = 2
	both.taunt = 1
	var ub: SimIntent = SimIntent.canon(both)
	ok(ub.special == 2 and ub.taunt == 0, "pack: a power special on the same tick wins over the taunt")
	var tx := SimIntent.new()
	tx.taunt = 3
	var ty := SimIntent.new()
	SimIntent.applyIntent(ty, tx)
	ok(ty.taunt == 3, "pack: applyIntent copies the taunt")
	SimIntent.clearIntent(ty)
	ok(ty.taunt == 0, "pack: clearIntent clears it")
	# clear and apply cover the new fields.
	var dst := SimIntent.new()
	SimIntent.applyIntent(dst, all)
	ok(dst.lightHeld and dst.heavyHeld, "pack: applyIntent copies them")
	SimIntent.clearIntent(dst)
	ok(not dst.lightHeld and not dst.heavyHeld, "pack: clearIntent clears them")


## Escape is no button (Orb, 2026-12-19; rulings section 8.1): the controls that sent it send nothing, and no layout binds it.
func _escape_controls() -> void:
	for c in [["arena", "pad:r3"], ["simple-pad", "pad:r3"], ["kb-solo", "kb:KeyC"], ["kb-shared-p1", "kb:KeyX"], ["kb-shared-p2", "kb:Quote"]]:
		var l: SimLayout = _mk(c[0])
		l.press(c[1])
		var i: SimIntent = l.build()
		ok(not i.transform and not i.light and not i.heavy and not i.dodge and not i.guardPress and i.special == 0 and i.taunt == 0, "%s: %s does nothing (it was Escape)" % [c[0], c[1]])
		l.consumed()
		l.release(c[1])
	for id in ["arena", "simple-pad", "kb-solo", "kb-shared-p1", "kb-shared-p2"]:
		var used: Dictionary = SimInputRemap.controls_used(SimInputData.preset(id))
		var n: int = 0
		for k in used:
			if used[k] == "escape":
				n += 1
		ok(n == 0, "%s: Escape is bound nowhere" % id)
		ok(SimInputRemap.missing_required(SimInputData.preset(id)).is_empty() and SimInputData.check_bindings(SimInputData.preset(id)).is_empty(), "%s: the layout is complete and checks clean" % id)


func _levels() -> void:
	# Arena: X light, Y heavy.
	var l: SimLayout = _mk("arena")
	ok(not _run(l, 2).lightHeld, "levels: none at rest")
	l.press("pad:west")
	var i: SimIntent = l.build()
	ok(i.light and i.lightHeld and not i.heavyHeld, "levels: X is the light edge and the light level on its tick")
	l.consumed()
	i = _run(l, 20)
	ok(i.lightHeld and not i.light, "levels: still down 20 ticks later, the level and no new edge")
	l.release("pad:west")
	ok(not _run(l, 1).lightHeld, "levels: released, the level ends")
	l.press("pad:north")
	i = _run(l, 5)
	ok(i.heavyHeld and not i.lightHeld, "levels: Y is the heavy level")
	l.release("pad:north")
	_run(l, 1)
	# A press shorter than a tick still has its level for the tick.
	l.press("pad:west")
	l.release("pad:west")
	i = l.build()
	ok(i.light and i.lightHeld, "levels: a sub-tick tap has its level for its tick")
	l.consumed()
	ok(not _run(l, 1).lightHeld, "levels: and not after")
	# The power layer is not an attack hold.
	l.analog("pad:rt", 0.9)
	l.press("pad:west")
	i = _run(l, 3)
	ok(not i.lightHeld and not i.heavyHeld, "levels: a special on X (the power layer) is not a held light")
	l.release("pad:west")
	l.analog("pad:rt", 0.0)
	_run(l, 2)
	# Keyboards.
	var k: SimLayout = _mk("kb-solo")
	k.press("kb:KeyJ")
	ok(_run(k, 3).lightHeld, "levels: J holds the light")
	k.release("kb:KeyJ")
	k.press("kb:KeyK")
	ok(_run(k, 3).heavyHeld, "levels: K holds the heavy")
	# Simple pad: X is light until holdStart, then heavy (the upgrade).
	var s: SimLayout = _mk("simple-pad")
	s.press("pad:west")
	i = _run(s, 5)
	ok(i.lightHeld and not i.heavyHeld, "levels: Simple X reads as light before 12 ticks")
	i = _run(s, 8)
	ok(i.heavyHeld and not i.lightHeld, "levels: and as heavy after")
	s.release("pad:west")
	i = s.build()
	ok(i.heavy and not i.heavyHeld and not i.lightHeld, "levels: released at 13 live ticks, the medium's edge has its level off (already wound)")
	s.consumed()
	i = s.build()
	ok(not i.heavyHeld and not i.lightHeld, "levels: and the next build, neither")
	# The bounce keeps the level: a worn contact opens for a tick and nothing lets go.
	var d: SimLayout = _mk("arena")
	d.press("pad:west")
	_run(d, 4)
	d.release("pad:west")
	d.press("pad:west")
	var di: SimIntent = d.build()
	ok(di.lightHeld and not di.light, "levels: a bounce keeps the level and makes no new press")


func _touch(dp: float) -> void:
	# Simple touch: Attack is a light level, then a heavy one.
	var t := SimTouch.new()
	t.dp = dp
	t.touch_down(1, 700.0, 300.0, "attack")
	var i: SimIntent = null
	for n in range(5):
		i = t.build()
		t.consumed()
	ok(i.lightHeld and not i.heavyHeld, "touch: Attack is the light level at first")
	for n in range(10):
		i = t.build()
		t.consumed()
	ok(i.heavyHeld and not i.lightHeld, "touch: and the medium's level after 12 live ticks (the hold is the wind-up)")
	t.touch_up(1)
	i = t.build()
	ok(i.heavy and not i.light, "touch: the release carries the medium's edge")
	t.consumed()
	ok(not t.build().heavyHeld, "touch: lifted, no level")
	# A swipe up on Guard sends nothing now (it was Escape): Guard stays down.
	var g := SimTouch.new()
	g.dp = dp
	g.touch_down(1, 400.0, 300.0, "guard")
	for n in range(3):
		g.build()
	g.touch_move(1, 400.0, 300.0 - 60.0 * dp)
	i = g.build()
	ok(i.guard and not i.dodge and not i.transform, "touch: a swipe up on Guard is only the guard")
	g.touch_up(1)

func _waited() -> void:
	# A live press: pressed, built, taken: waited 0, whatever the tick.
	var l: SimLayout = _mk("arena")
	_run(l, 5)
	l.press("pad:west")
	var i: SimIntent = l.build()
	ok(i.light and i.waited == 0, "waited: a press taken by the next build waited 0")
	l.consumed()
	l.release("pad:west")
	_run(l, 4)
	# A freeze: the sim does not take the intent for 4 ticks (hit-stop). The press made before the freeze is 0 on its own build.
	l.press("pad:west")
	var seen: Array = []
	for n in range(5):
		i = l.build()   # not consumed: frozen
		seen.append(i.waited)
	ok(seen == [0, 1, 2, 3, 4], "waited: a press waits one more tick for each build the freeze holds it (%s)" % str(seen))
	l.consumed()
	l.release("pad:west")
	_run(l, 3)
	# A press made INSIDE a freeze: two frozen builds, then the press, then three more builds before the sim takes it.
	l.build()
	l.build()
	l.press("pad:west")
	var inside: Array = []
	for n in range(4):
		inside.append(l.build().waited)
	ok(inside == [0, 1, 2, 3], "waited: a press made in a freeze counts from its own tick, not from the freeze's start (%s)" % str(inside))
	l.consumed()
	l.release("pad:west")
	_run(l, 3)
	# After consumption it resets, and an idle tick has nothing pending.
	ok(l.build().waited == 0, "waited: nothing pending is 0")
	# The oldest edge is the one reported (two presses in one freeze).
	l.press("pad:west")
	l.build()
	l.build()
	l.press("pad:north")
	var two: SimIntent = l.build()
	ok(two.light and two.heavy and two.waited == 2, "waited: two edges in one freeze report the oldest's wait")
	l.consumed()
	l.release("pad:west")
	l.release("pad:north")
	_run(l, 3)
	# A special and a guard press carry it too.
	l.press("pad:lb")
	l.build()
	l.build()
	ok(l.build().guardPress and l.build().waited >= 0, "waited: a guard press is an edge too")
	l.consumed()
	l.release("pad:lb")
	_run(l, 3)
	# The Simple attack's blow is made on the release (the hold is the wind-up): an edge made on that build waits 0.
	var s: SimLayout = _mk("simple-pad")
	s.press("pad:west")
	_run(s, 14)
	s.release("pad:west")
	var held: SimIntent = s.build()
	ok(held.heavy and held.waited == 0, "waited: the Simple release's edge, made on its own build, waited 0")
	# Through the hub, canonical: a freeze of three ticks.
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.key("KeyJ", true)
	hub.intent(0)
	hub.consumed()
	hub.key("KeyJ", false)
	for n in range(3):
		hub.intent(0)
	hub.key("KeyJ", true)
	var hi: SimIntent = null
	for n in range(3):
		hi = hub.intent(0)
	ok(hi.light and hi.waited == 2, "waited: the hub carries it through the canonical packing (%d)" % hi.waited)
	hub.consumed()
	# Touch Simple: a tap is a request until taken; a freeze ages it.
	var t1 := SimTouch.new()
	t1.dp = 2.75
	t1.touch_down(1, 700.0, 300.0, "attack")
	for n in range(3):
		t1.build()
	t1.touch_up(1)
	var tw: Array = []
	for n in range(4):
		tw.append(t1.build().waited)
	ok(tw == [0, 1, 2, 3], "waited: a touch tap waits the same way (%s)" % str(tw))
	t1.consumed()
	ok(t1.build().waited == 0, "waited: and resets once taken")
	# Full touch: a widget's press ages the same way.
	var t2 := SimTouch.new()
	t2.dp = 2.75
	t2.set_preset("touch-full")
	t2.touch_down(1, 100.0, 500.0, "light")
	var fw: Array = []
	for n in range(3):
		fw.append(t2.build().waited)
	ok(fw[0] == 0 and fw[2] == 2, "waited: a Full touch press ages too (%s)" % str(fw))
	# The director: a human press is logged at its own tick, S.tick - waited; the AI keeps the old rule.
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"v2": [true, true]})
	var f = S.fighters[0]
	S.tick = 600
	f.input.waited = 0
	DirAlchemy.log(S, f, SimAct.LIGHT, 0)
	var lg: Array = DirAlchemy.logOf(f)
	ok(lg.size() == 1 and int(lg[0]["down"]) == 600, "director: a live press is logged at S.tick")
	S.tick = 640
	f.input.waited = 3
	DirAlchemy.log(S, f, SimAct.LIGHT, 0)
	lg = DirAlchemy.logOf(f)
	ok(lg.size() == 2 and int(lg[1]["down"]) == 637, "director: a press that waited 3 is logged at S.tick - 3, its own tick")
	S.tick = 680
	f.input.waited = 15
	DirAlchemy.log(S, f, SimAct.HEAVY, 0)
	lg = DirAlchemy.logOf(f)
	ok(int(lg[2]["down"]) == 665, "director: and one that waited 15 at S.tick - 15")
	SimCore.dispose(S)
