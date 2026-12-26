extends SceneTree
## A skipped entrance is one cut to the fight's own framing: no split opens for a pair standing together, and nothing slides after it.
##   godot --headless --path . --script res://render/camera/tests/intro_skip_check.gd [-- --old]
## Real one on ones with the entrance on, a person's press skipping it at different moments (one still in the sky, one landed, both landed, the staredown), the
## real flash register wired as SplitView wires it, Reduce flashing on and off. The register often refuses the entrance's second cut; that is what these rows are about.
## --old: the rig's skip_cut off; the rows about the split and the cut must fail.
const VW: float = 1280.0
const VH: float = 720.0
const PRESS: Array = [30, 50, 84, 100, 150, 230]
const PLANETS: Array = [7, 12, 3]
const AFTER: int = 100         # ticks read after the skip
const STEP_MOST: float = 0.05  # widths: the most the picture may move in a tick once the cut is made
var old: bool = false
var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _run(planet: int, press: int, reduced: bool, apart: float = 0.0) -> Dictionary:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 12345, {"p1": false, "p2": false}, {"planet": planet, "touch": 1, "planetGen": 3, "intro": true, "horde": false})
	S.dt = SplitRig.DT
	var rig := SplitRig.new()
	for k in ["swing_view", "peak_launch", "launch_director", "close_brawl", "readable", "follow_through", "flight_reveal"]:
		rig.set(k, true)   # as main.gd sets the rig with tiles
	rig.flat_mode = "wide"
	rig.split_share = 0.7
	rig.flash_reduced = reduced
	rig.skip_cut = not old
	var reg := VfxFlashRegistry.new()
	rig.set("flash_ask", func(src: String, area: float, step: float = -1.0) -> bool: return reg.ask(src, Color(0.3, 0.3, 0.35), int(S.tick), area * 1024.0 * 768.0, step))
	rig.set("flash_note", func(src: String, area: float) -> void: reg.note(src, int(S.tick), area * 1024.0 * 768.0))
	if reg.has_method("ask_cut"):
		rig.set("flash_cut", func(why: String, area: float, step: float = -1.0) -> Dictionary: return reg.call("ask_cut", why, area, step, int(S.tick)))
	rig.reset(S, VW, VH)
	var r: Dictionary = {"clock": -1, "refused": false, "split": 0, "sep0": -1.0, "cuts": 0, "first_cut": false, "out": 0, "step": 0.0, "log": 0}
	var prev: SplitFrame = null
	for t in range(press + AFTER + 1):
		reg.begin_tick(reduced)
		var i := SimIntent.new()
		i.light = t == press
		SimCore.step(S, [i, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		var clock: bool = false
		for e in ev:
			if String(e.type) == "clock_start":
				clock = true
		if clock and apart > 0.0:
			S.fighters[1].x = SimWrap.wrap(S.fighters[0].x + apart)
			S.fighters[1].y = WorldTerrain.groundY(S, S.fighters[1].x)
		var n0: int = rig.cut_refused
		rig.step(S, VW, VH, ev)
		var f: SplitFrame = rig.current()
		if clock and int(r.clock) < 0:
			r.clock = t
			r.first_cut = f.cut
			r.sep0 = f.sep
			r.refused = rig.cut_refused > n0
		if int(r.clock) >= 0:
			r.split += 1 if f.sep > 0.0 else 0
			r.cuts += 1 if f.cut else 0
			for k in range(2):
				var pane: int = k if f.sep > 0.5 else 0
				var q: Vector2 = DrawnPlace.at(f, pane, S.fighters[k].x, S.fighters[k].y, float(S.fighters[k].z), CamParams.CHEST)
				if q.x < 0.0 or q.x > VW or q.y < 0.0 or q.y > VH:
					r.out += 1
			if prev != null and t > int(r.clock) and f.sep <= 0.0 and prev.sep <= 0.0:
				r.step = maxf(r.step, absf(SimWrap.sdx(prev.cam_x[0], f.cam_x[0])) * f.cam_z[0] / VW)
		prev = f.duplicate()
	SimCore.dispose(S)
	return r


func _initialize() -> void:
	old = OS.get_cmdline_user_args().has("--old")
	var refused: int = 0
	for reduced in [true, false]:
		for planet in PLANETS:
			for press in PRESS:
				var r: Dictionary = _run(planet, press, reduced)
				refused += 1 if r.refused else 0
				var at: String = "planet %d, Reduce flashing %s, skipped at tick %d%s" % [planet, "on" if reduced else "off", press, ", the register refusing" if r.refused else ""]
				ok(int(r.clock) >= 0 and bool(r.first_cut) and int(r.cuts) == 1, "%s: one cut, on the tick the fight starts (%d)" % [at, r.cuts])
				ok(int(r.split) == 0, "%s: one view all the way (a split on %d of %d ticks)" % [at, r.split, AFTER])
				ok(int(r.out) == 0 and float(r.step) <= STEP_MOST, "%s: both in the picture, which moves %.3f widths a tick at most (%d ticks out; at most %.3f)" % [at, r.step, r.out, STEP_MOST])
	ok(refused >= 6, "the register refused the cut in %d of the %d (at least 6, or these rows prove little)" % [refused, 2 * PLANETS.size() * PRESS.size()])
	for reduced in [true, false]:
		var a: Dictionary = _run(7, 100, reduced, 9000.0)
		ok(bool(a.first_cut) and float(a.sep0) >= 1.0, "a pair 9,000 units apart, Reduce flashing %s: the split is there from the first picture (%.2f open)" % ["on" if reduced else "off", a.sep0])
	print("intro_skip_check: %s" % ("%d checks passed" % checks if fails == 0 else "%d of %d FAILED" % [fails, checks]))
	quit(1 if fails > 0 else 0)
