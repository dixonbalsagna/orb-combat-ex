extends SceneTree
## A press of X, Y or B while a hit's freeze is on: the sim takes no intent on a frozen tick, so the press waits, and the record that carries it must still hold the left
## stick as it was at the press (the finisher goes where it pointed), not as it is when the freeze ends. A newer press takes the newer direction, and once the press is
## taken the stick reads live again. Real pad events through the hub into a real match, with the freeze set by hand (S.dirS.stop), as SimHost drives it: hub.intent every
## tick, hub.consumed only when the step is taken. From the repo root:
##   godot --headless --path . --script res://sim/input/test/press_stick_freeze_test.gd
## Exit 0 if every check passes.

const PAD: int = 3
const UP := Vector2(0.0, 1.0)
const LEFT := Vector2(-1.0, 0.0)
const REST := Vector2.ZERO

var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print("ok    " if c else "FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.clear_overrides()
	for row in [["X", "west"], ["Y", "north"], ["B", "east"]]:
		var n: String = row[0]
		var b: String = row[1]
		# tick: [stick, button down or ""]. The freeze is ticks 40 to 51.
		var live: Dictionary = _play(false, {10: UP, 30: b, 31: "-" + b})
		_want(live, 0, UP, "%s on a live tick, stick up: up" % n)
		var let_go: Dictionary = _play(true, {10: UP, 42: b, 43: "-" + b, 45: REST})
		_want(let_go, 0, UP, "%s in a freeze, stick up, let go before it ends: up" % n)
		ok(let_go["after"] == REST, "%s: once the press is taken the stick reads live again, at rest (%s)" % [n, str(let_go["after"])])
		var swung: Dictionary = _play(true, {10: UP, 42: b, 43: "-" + b, 45: LEFT})
		_want(swung, 0, UP, "%s in a freeze, stick up, swung left before it ends: up" % n)
		ok(swung["after"].x < -0.9, "%s: and the next record follows the stick, left (%s)" % [n, str(swung["after"])])
		var none: Dictionary = _play(true, {42: b, 43: "-" + b, 45: LEFT})
		_want(none, 0, REST, "%s in a freeze with the stick at rest, pushed after: at rest" % n)
		var again: Dictionary = _play(true, {10: UP, 42: b, 43: "-" + b, 45: LEFT, 47: b, 48: "-" + b, 49: REST})
		_want(again, 0, LEFT, "%s twice in a freeze: the newer press's direction, left" % n)
	var other: Dictionary = _play(true, {10: UP, 42: "west", 43: "-west", 45: LEFT, 47: "north", 48: "-north", 49: REST})
	_want(other, 0, LEFT, "X then Y in a freeze: the newer press's direction, left")
	var walk: Dictionary = _play(true, {10: UP, 45: LEFT})
	ok(walk["frozen_stick"].x < -0.9, "no press: a frozen tick's record reads the live stick (%s)" % str(walk["frozen_stick"]))
	var next: Dictionary = _play(true, {10: UP, 42: "west", 43: "-west", 45: REST, 70: LEFT, 80: "west", 81: "-west"})
	_want(next, 1, LEFT, "a press after the freeze has its own direction")
	print("press_stick_freeze_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _want(res: Dictionary, which: int, dir: Vector2, what: String) -> void:
	var got: Array = res["presses"]
	var v: Vector2 = got[which] if got.size() > which else Vector2(9.0, 9.0)
	ok(v.distance_to(dir) < 0.05, "%s (got %s)" % [what, str(v)])


## Plays the script (tick: a stick vector, a button's name to press it, or "-name" to let it go) through the hub into a match; with `freeze`, 12 ticks of
## hit-stop are set on tick 40. Returns the stick of each taken record that carried a press, the stick of the record after the first of them, and the stick of
## the record built on the last frozen tick.
func _play(freeze: bool, script: Dictionary) -> Dictionary:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 31, {"p1": false, "p2": false}, {"v2": [true, true], "intro": false, "horde": false})
	hub.pad_button(PAD, "south", true)   # claims the pad for player one
	hub.pad_button(PAD, "south", false)
	var res: Dictionary = {"presses": [], "after": Vector2(9.0, 9.0), "frozen_stick": Vector2(9.0, 9.0)}
	var after_next: bool = false
	for t in range(110):
		if t == 40 and freeze:
			S.dirS.stop = 12.0 * SimConst.DT
		if script.has(t):
			var e = script[t]
			if e is Vector2:
				hub.pad_stick(PAD, e.x, e.y)
			elif String(e).begins_with("-"):
				hub.pad_button(PAD, String(e).substr(1), false)
			else:
				hub.pad_button(PAD, String(e), true)
		var i0: SimIntent = hub.intent(0)
		var i1: SimIntent = hub.intent(1)
		var v: Vector2 = Vector2(i0.mx, i0.my)
		var press: bool = i0.light or i0.heavy or i0.sig
		var taken: bool = SimCore.step(S, [i0, i1])
		if taken:
			hub.consumed()
			if after_next:
				res["after"] = v
				after_next = false
			if press:
				res["presses"].append(v)
				after_next = res["presses"].size() == 1
		else:
			res["frozen_stick"] = v
		S.out.fx.clear()
	SimCore.dispose(S)
	return res
