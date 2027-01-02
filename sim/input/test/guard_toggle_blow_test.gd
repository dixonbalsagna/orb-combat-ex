extends SceneTree
## A toggled guard pressed in the middle of the player's own blow (Pile-On's guard-and-blows; docs/design/swarm.md 8): the
## guard is down while the blow is on its way, and the press takes it back at once instead of switching the toggle off.
## Press, press again, press in mid-blow: on the layout alone, then in a real Pile-On through the hub.
##   godot --headless --path . --script res://sim/input/test/guard_toggle_blow_test.gd

var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print("%s  %s" % ["ok  " if c else "FAIL", what])


func _tap(lay: SimLayout) -> SimIntent:
	lay.press("pad:lb")
	var i: SimIntent = lay.build()
	lay.consumed()
	lay.release("pad:lb")
	lay.build()
	lay.consumed()
	return i


func _layout_rows() -> void:
	var lay := SimLayout.new(SimInputData.preset("arena"))
	lay.set_hold_style("guard", "toggle")
	var a: SimIntent = _tap(lay)
	ok(a.guardPress and a.guard and lay.build().guard, "toggle: a press puts the guard up and it stays")
	lay.consumed()
	var b: SimIntent = _tap(lay)
	ok(not b.guard, "toggle: a press again switches it off")
	_tap(lay)
	lay.guard_down = true
	var c: SimIntent = _tap(lay)
	ok(c.guardPress and c.guard and lay.build().guard, "mid-blow: the press is a fresh guard press and the toggle stays on")
	lay.consumed()
	lay.guard_down = false
	ok(not _tap(lay).guard, "after the blow: a press switches it off as before")
	var held := SimLayout.new(SimInputData.preset("arena"))
	held.guard_down = true
	var d: SimIntent = _tap(held)
	ok(d.guardPress and d.guard and not held.build().guard, "hold, not toggle: unchanged")


## The same through the game's own host, so the hub's read of DirHorde.guardDown is what is tested.
func _match_row() -> void:
	DirHorde.setSpoilsForce(1)
	var h := SimHost.new()
	h.new_match(7, {"p1": false, "p2": true}, {"world": "arena", "intro": false, "horde": true})
	h.hub.set_pad_preset("arena", 0)
	h.hub.set_hold_style("guard", "toggle", 0)
	var pad := func(name: String, down: bool) -> void:
		h.hub.pad_button(10, name, down)
	var run := func(n: int) -> void:
		for k in range(n):
			h.tick(1280.0, 720.0)
	run.call(30)
	pad.call("lb", true)
	run.call(2)
	pad.call("lb", false)
	run.call(30)
	ok(h.S.fighters[0].input.guard, "match: the toggled guard is up")
	pad.call("west", true)
	run.call(1)
	pad.call("west", false)
	var blowing: bool = false
	for k in range(40):
		run.call(1)
		blowing = DirHorde.guardDown(h.S, h.S.fighters[0])
		if blowing:
			break
	ok(blowing, "match: the player's own blow has the guard down (without this the next row proves nothing)")
	pad.call("lb", true)
	run.call(1)
	var i: SimIntent = h.S.fighters[0].input
	ok(i.guardPress and i.guard, "match: pressed in mid-blow, it goes out as a fresh guard press with the guard on (press %s, guard %s)" % [str(i.guardPress), str(i.guard)])
	pad.call("lb", false)
	run.call(90)
	ok(h.S.fighters[0].input.guard and not DirHorde.guardDown(h.S, h.S.fighters[0]), "match: and the toggle is still on after the blow")
	pad.call("lb", false)
	run.call(90)
	var A = h.S.fighters[0]
	h.S.jugOn = true    # the finish holds a juggled body, and its step runs only with juggling and its own switch on
	DirFinish.force = 1
	var M = null        # the finish holds a pack body: its step refuses a seat (SimJuggle.send, kind 0)
	for f in h.S.fighters:
		if f.hd != null and f.hd.kind != 0 and not f.out and f.hd.phase != 7:
			M = f
			break
	ok(M != null, "last hit: there is an enemy of the pack to hold (without this the next two rows prove nothing)")
	A.state = "free"    # a struck or busy striker lets its finish go on the next tick
	A.stunTicks = 0
	if M != null:
		DirFinish._hold(h.S, A, M, 60, 0, false, 0, 0)   # staged: the finish's hold, as a last hit leaves it
	run.call(1)
	ok(DirFinish.holding(A) and A.input.guard, "last hit: they stand in the finish's hold with the toggled guard on (without this the next row proves nothing)")
	pad.call("lb", true)
	run.call(1)
	ok(not DirFinish.holding(A) and A.input.guard, "last hit: a press of the toggled guard frees them on that tick, the guard up (held %s, guard %s)" % [str(DirFinish.holding(A)), str(A.input.guard)])
	pad.call("lb", false)
	DirFinish.force = -1
	DirHorde.setSpoilsForce(-1)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.clear_overrides()
	_layout_rows()
	_match_row()
	print("guard_toggle_blow_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
