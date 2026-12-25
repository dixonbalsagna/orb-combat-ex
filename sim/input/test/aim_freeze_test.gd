extends SceneTree
## A right stick let go while a hit's freeze is on (docs/controls/beam-aim-feel.md): the sim does not take a frozen tick's intent, so the throw waits, and it must still carry
## the aim it was thrown with (rsAim), not the zero of the stick at rest, which reads as right. Real pad events through the hub into a real match, with the freeze set by
## hand (S.dirS.stop), as SimHost drives it: hub.intent every tick, hub.consumed only when the step is taken. From the repo root:
##   godot --headless --path . --script res://sim/input/test/aim_freeze_test.gd
## Exit 0 if every check passes.

const PAD: int = 3
const WAYS: Array = [["up", 0.0, 1.0, 8], ["right", 1.0, 0.0, 0], ["left", -1.0, 0.0, 16], ["down and left", -0.72, -0.72, 20]]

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
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = true
	sw["beamAim"] = true
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	for beam in [false, true]:
		var layer: String = "beam" if beam else "strike"
		for w in WAYS:
			var live: Dictionary = _play(beam, Vector2(w[1], w[2]), Vector2(w[1], w[2]), 0)
			ok(live["aim"] == w[3], "%s, %s, let go on a live tick: rsAim %d (want %d)" % [layer, w[0], live["aim"], w[3]])
			var held: Dictionary = _play(beam, Vector2(w[1], w[2]), Vector2(w[1], w[2]), 12)
			ok(held["frozen"] and held["aim"] == w[3], "%s, %s, let go in a freeze: the taken throw carries rsAim %d (want %d), rsDir %d" % [layer, w[0], held["aim"], w[3], held["dir"]])
			ok(held["layer"] == beam, "%s, %s: thrown on the %s layer" % [layer, w[0], layer])
		var again: Dictionary = _play(beam, Vector2(0.0, 1.0), Vector2(-1.0, 0.0), 12)
		ok(again["frozen"] and again["aim"] == 16, "%s, up, swung to the left during the freeze, then let go: rsAim %d (want 16)" % [layer, again["aim"]])
		var next: Dictionary = _play(beam, Vector2(-1.0, 0.0), Vector2(-1.0, 0.0), 12, Vector2(0.0, -1.0))
		ok(next["second"] == 24, "%s: the next push after a frozen throw has its own aim (%d, want 24)" % [layer, next["second"]])
	print("aim_freeze_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## Push `first` and hold it 30 ticks; with `freeze` ticks of hit-stop set, swing to `then` and let go inside it. `after`, if given, is pushed and let go later.
## Returns the first taken throw's rsAim, rsDir and layer, whether the let-go fell on a frozen tick, and the second throw's rsAim.
func _play(beam: bool, first: Vector2, then: Vector2, freeze: int, after: Vector2 = Vector2.ZERO) -> Dictionary:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 31, {"p1": false, "p2": false}, {"v2": [true, true], "intro": false, "horde": false})
	hub.pad_button(PAD, "south", true)   # claims the pad for player one
	hub.pad_button(PAD, "south", false)
	var res: Dictionary = {"aim": -1, "dir": -1, "layer": false, "frozen": false, "second": -1}
	var throws: int = 0
	for t in range(130):
		if t == 8 and beam:
			hub.pad_button(PAD, "rb", true)
		if t == 10:
			hub.pad_stick_right(PAD, first.x, first.y)
		if t == 40 and freeze > 0:
			S.dirS.stop = float(freeze) * SimConst.DT
		if t == 42 and then != first:
			hub.pad_stick_right(PAD, then.x, then.y)
		if t == 46:
			hub.pad_stick_right(PAD, 0.0, 0.0)
		if after != Vector2.ZERO and t == 80:
			hub.pad_stick_right(PAD, after.x, after.y)
		if after != Vector2.ZERO and t == 100:
			hub.pad_stick_right(PAD, 0.0, 0.0)
		var i0: SimIntent = hub.intent(0)
		var i1: SimIntent = hub.intent(1)
		var release: bool = i0.rsRelease
		var aim: int = i0.rsAim
		var dir: int = i0.rsDir
		var mask: int = i0.rsMask
		var taken: bool = SimCore.step(S, [i0, i1])
		if t == 46:
			res["frozen"] = not taken
		if taken:
			hub.consumed()
			if release:
				throws += 1
				if throws == 1:
					res["aim"] = aim
					res["dir"] = dir
					res["layer"] = SimStrikeRead.is_beam_layer(mask)
				elif throws == 2:
					res["second"] = aim
		S.out.fx.clear()
	SimCore.dispose(S)
	return res
