extends SceneTree
## A sent body sliding on the bed under water is slowed by it (docs/design/the-plunge.md §3; data/biomes/contact.json water.bed): from 1 body height deep, until
## the water is under half of one, 225 units a second off its speed for every body height it travels, and that part of the wear at half price.
##   godot --headless --path . --script res://sim/core/tools/bed_slide_check.gd [-- --negative-control]
## One tick of one slide, with the switch off and on, on spots of planet 7: deep, shallow, between the two marks, and dry land. Then ground dug under sea level by the
## match, a body out of the water, and a whole slide.
## --negative-control leaves the switch off in every row: the six rows that need the water must fail, and it then exits 0.

const SPEED: float = 1500.0
const TV: float = 1.5   # a flat launch's travel is stretched; the water goes by the speed, as the design's sums

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("ok    " if c else "FAIL  ", what)
	if not c:
		bad += 1


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	SimInputData.load_and_apply()
	WorldContact.data()   # read contact.json now, so the switch set below holds
	var S: SimState = _mk()
	var bh: float = SimDepth.BH
	var deep: float = _flat(S, 2.0 * bh, 1.0e9)
	var mid: float = _flat(S, 0.55 * bh, 0.95 * bh)
	var shallow: float = _spot(S, 1.0, 0.45 * bh)
	var land: float = _spot(S, 0.0, 0.0)
	ok(deep >= 0.0 and mid >= 0.0 and shallow >= 0.0 and land >= 0.0, "spots found: deep %.0f, between %.0f, shallow %.0f, dry %.0f" % [deep, mid, shallow, land])
	if bad == 0:
		var share: float = 225.0 * SPEED * SimConst.DT / bh   # what the water takes in this tick
		var a: Dictionary = _tick(deep, false, false)
		var b: Dictionary = _tick(deep, true, false)
		ok(not a.left and not b.left, "the deep spot's tick stays on the bed")
		ok(absf((a.vN - b.vN) - share) < 0.01, "2 bh or more deep: %.1f units a second more lost in the tick (the water's share is %.1f)" % [a.vN - b.vN, share])
		ok(absf((b.lost - a.lost) - 0.5 * share) < 0.01, "and the wear is up by half of it (%.1f of %.1f)" % [b.lost - a.lost, 0.5 * share])
		ok(b.marked, "the body is marked as in deep water")
		_same(shallow, false, "under half a body height deep")
		_same(land, false, "on dry land")
		_same(mid, false, "between half and one body height, not yet slowed")
		var c: Dictionary = _tick(mid, false, true)
		var d: Dictionary = _tick(mid, true, true)
		ok(absf((c.vN - d.vN) - share) < 0.01 and d.marked, "between the two, already slowed: still slowed (%.1f)" % (c.vN - d.vN))
		var e: Dictionary = _tick(shallow, true, true)
		ok(not e.marked and absf(e.vN - _tick(shallow, false, false).vN) < 0.01, "under half a body height, already slowed: let go")
		_dug()
		var g = _mk()
		WorldContact.BED_ON = not control
		var f = _slide(g, deep, true)
		f.y += 2000.0
		f.slide = 0.0   # in the air, well over the sea
		WorldContact.stepFighter(g, f, SimConst.DT)
		WorldContact.BED_ON = false
		ok(not f.splashed.has(WorldBrunt.MARK_DEEP), "out of the water, the mark is dropped")
		var far_off: float = _whole(deep, false)
		var far_on: float = _whole(deep, true)
		ok(far_on < 0.75 * far_off, "a whole slide from the deep spot goes %.0f units in the water's grip against %.0f without" % [far_on, far_off])
	if control:   # the six rows that need the water's grip must all fail with the switch off
		print("BED SLIDE CHECK, negative control: %d row(s) failed with the switch off (6 must)" % bad)
		quit(0 if bad == 6 else 1)
		return
	print("BED SLIDE CHECK: %d check(s) failed" % bad)
	quit(1 if bad > 0 else 0)


func _mk() -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "planetGen": 3, "planetSize": "medium"})
	return S


## Ground the match has dug under sea level is water to the older readings, and not to this rule.
func _dug() -> void:
	var S: SimState = _mk()
	var x: float = -1.0
	for i in range(8, SimConst.NC - 8):
		var at: float = float(i) * SimConst.COL + 0.5 * SimConst.COL
		var g: float = WorldTerrain.groundY(S, at)
		if g > 1.0 and g < 20.0:
			x = at
			break
	if x >= 0.0:
		WorldCrater.dig(S, x, 100.0, S.fighters[0], "impact", 0.0, 1.0, true)
	var made: float = WorldWater.floorDepth(S, x) if x >= 0.0 else 0.0
	ok(made >= SimDepth.BH and WorldContact.bedDepth(S, x) == 0.0, "a hole dug under sea level holds %.0f of water, and none that counts" % made)
	WorldContact.BED_ON = not control
	var f = _slide(S, x, false)
	var b = WorldContact.toBody(S, f)
	WorldContact.stepContact(S, b, SimConst.DT, [])
	WorldContact.BED_ON = false
	ok(not b.deep, "a body sliding in it is not slowed by it")


## A place whose water over the built ground is between lo and hi units (0, 0: dry land above the sea), or -1.
func _spot(S: SimState, lo: float, hi: float) -> float:
	for i in range(8, SimConst.NC - 8):
		var x: float = float(i) * SimConst.COL + 0.5 * SimConst.COL
		var d: float = WorldContact.bedDepth(S, x)
		if d >= lo and d <= hi and (hi > 0.0 or WorldTerrain.groundY(S, x) > 1.0):
			return x
	return -1.0


## The same, nearly level for 4 columns either side, so a tick stays on the bed.
func _flat(S: SimState, lo: float, hi: float) -> float:
	var col: float = SimConst.COL
	for i in range(8, SimConst.NC - 8):
		var x: float = float(i) * col + 0.5 * col
		var g: float = WorldTerrain.groundY(S, x)
		var level: bool = true
		for k in range(-4, 5):
			var at: float = SimWrap.wrap(x + float(k) * col)
			if absf(WorldTerrain.groundY(S, at) - g) > 2.0 * absf(float(k)) + 0.5:
				level = false
				break
			var d: float = WorldContact.bedDepth(S, at)
			if d < lo or d > hi:
				level = false
				break
		if level:
			return x
	return -1.0


## The second fighter already skidding at x, eastward.
func _slide(S: SimState, x: float, marked: bool):
	var f = S.fighters[1]
	S.powerOn = true
	f.launchBy = S.fighters[0]
	f.launchT = TV
	f.launchTier = 3.0
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.x = x
	f.z = 0.0
	f.y = WorldTerrain.groundY(S, x)
	f.vx = SPEED * TV
	f.vy = 0.0
	f.slide = SPEED
	f.slideX0 = x
	f.tumbleT = -1
	f.bounces = 0.0
	f.jContacts = 1
	f.jT = 1
	f.jV0 = SPEED
	f.jLips = 0
	f.hopped = false
	f.stateT = 0.0
	f.splashed = PackedInt32Array()
	if marked:
		f.splashed.append(WorldBrunt.MARK_DEEP)
	return f


## One tick on the ground from x: {vN, lost, left (left the ground), marked}.
func _tick(x: float, on: bool, marked: bool) -> Dictionary:
	var S: SimState = _mk()
	WorldContact.BED_ON = on and not control
	var f = _slide(S, x, marked)
	var b = WorldContact.toBody(S, f)
	WorldContact.stepContact(S, b, SimConst.DT, [])
	WorldContact.fromBody(f, b)
	WorldContact.BED_ON = false
	return {"vN": b.vN, "lost": b.vLost, "left": b.mode == WorldContact.AIR, "marked": f.splashed.has(WorldBrunt.MARK_DEEP)}


func _same(x: float, marked: bool, where: String) -> void:
	var a: Dictionary = _tick(x, false, marked)
	var b: Dictionary = _tick(x, true, marked)
	ok(a.vN == b.vN and a.lost == b.lost and not b.marked, "%s: the same tick with the switch on as off (%.2f, %.2f)" % [where, b.vN, a.vN])


## How far the slide from x gets before it ends or 10 s pass, through the game's own fighter step.
func _whole(x: float, on: bool) -> float:
	var S: SimState = _mk()
	WorldContact.BED_ON = on and not control
	var f = _slide(S, x, false)
	for _t in range(600):
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		if f.state != "launched":
			break
	WorldContact.BED_ON = false
	return absf(SimWrap.sdx(x, f.x))
